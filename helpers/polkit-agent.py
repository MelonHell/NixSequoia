"""Polkit Authentication Agent bridge for Quickshell (NixSequoia).

Registers as org.freedesktop.PolicyKit1.AuthenticationAgent on the system bus
and authenticates through Polkit 127+'s /run/polkit/agent-helper.socket (with
fallback to /run/wrappers/bin/polkit-agent-helper-1).
"""

import asyncio
import json
import os
import pwd
import sys
from pathlib import Path

from dbus_next import BusType, DBusError, Message, Variant
from dbus_next.aio import MessageBus
from dbus_next.service import ServiceInterface, method

AGENT_PATH = "/org/sequoia/PolkitAgent"
POLKIT_DEST = "org.freedesktop.PolicyKit1"
POLKIT_AUTH_PATH = "/org/freedesktop/PolicyKit1/Authority"
POLKIT_AUTH_IFACE = "org.freedesktop.PolicyKit1.Authority"
HELPER_SOCKET = "/run/polkit/agent-helper.socket"
HELPER_BINARIES = (
    "/run/wrappers/bin/polkit-agent-helper-1",
    "/run/current-system/sw/lib/polkit-1/polkit-agent-helper-1",
)


def emit(payload: dict) -> None:
    try:
        print(json.dumps(payload, ensure_ascii=False), flush=True)
    except BrokenPipeError:
        pass


def resolve_identities(raw_identities) -> list[dict]:
    users = []
    seen = set()
    for kind, props in raw_identities:
        if kind != "unix-user":
            continue
        uid_var = props.get("uid")
        if uid_var is None:
            continue
        uid = int(uid_var.value if isinstance(uid_var, Variant) else uid_var)
        try:
            entry = pwd.getpwuid(uid)
            name = entry.pw_name
            full = entry.pw_gecos.split(",")[0].strip() or name
        except KeyError:
            name = str(uid)
            full = name
        if name in seen:
            continue
        seen.add(name)
        users.append({"uid": uid, "name": name, "fullName": full})
    if not users:
        uid = os.getuid()
        try:
            entry = pwd.getpwuid(uid)
            users.append({
                "uid": uid,
                "name": entry.pw_name,
                "fullName": entry.pw_gecos.split(",")[0].strip() or entry.pw_name,
            })
        except KeyError:
            users.append({"uid": uid, "name": str(uid), "fullName": str(uid)})
    return users


async def find_session_id(bus: MessageBus) -> str:
    env_sid = os.environ.get("XDG_SESSION_ID", "").strip()
    if env_sid:
        return env_sid
    # For systemd --user services (running in user@UID.service outside a session scope),
    # logind exposes the user's primary graphical session via /org/freedesktop/login1/user/self.
    try:
        prop_reply = await bus.call(Message(
            destination="org.freedesktop.login1",
            path="/org/freedesktop/login1/user/self",
            interface="org.freedesktop.DBus.Properties",
            member="Get",
            signature="ss",
            body=["org.freedesktop.login1.User", "Display"],
        ))
        if prop_reply.body:
            val = prop_reply.body[0]
            display = val.value if isinstance(val, Variant) else val
            if isinstance(display, (list, tuple)) and display and str(display[0]):
                return str(display[0])
    except Exception as exc:
        print(f"polkit-agent: User.Display lookup failed: {exc}", file=sys.stderr, flush=True)
    try:
        reply = await bus.call(Message(
            destination="org.freedesktop.login1",
            path="/org/freedesktop/login1",
            interface="org.freedesktop.login1.Manager",
            member="GetSessionByPID",
            signature="u",
            body=[os.getpid()],
        ))
        if reply.body:
            session_path = str(reply.body[0])
            prop_reply = await bus.call(Message(
                destination="org.freedesktop.login1",
                path=session_path,
                interface="org.freedesktop.DBus.Properties",
                member="Get",
                signature="ss",
                body=["org.freedesktop.login1.Session", "Id"],
            ))
            if prop_reply.body:
                val = prop_reply.body[0]
                return str(val.value if isinstance(val, Variant) else val)
    except Exception as exc:
        print(f"polkit-agent: GetSessionByPID failed: {exc}", file=sys.stderr, flush=True)
    return "auto"


async def verify_once(username: str, cookie: str, password: str) -> tuple[bool, str]:
    """Run one Polkit PAM verification attempt via socket activation or suid helper."""
    reader = None
    writer = None
    proc = None
    try:
        if os.path.exists(HELPER_SOCKET):
            reader, writer = await asyncio.open_unix_connection(HELPER_SOCKET)
            writer.write(f"{username}\n{cookie}\n".encode("utf-8"))
            await writer.drain()
        else:
            helper = next((p for p in HELPER_BINARIES if os.path.exists(p)), None)
            if not helper:
                return False, "polkit-agent-helper-1 not found"
            proc = await asyncio.create_subprocess_exec(
                helper,
                username,
                stdin=asyncio.subprocess.PIPE,
                stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.PIPE,
            )
            reader = proc.stdout
            writer = proc.stdin
            assert writer is not None
            writer.write(f"{cookie}\n".encode("utf-8"))
            await writer.drain()

        assert reader is not None and writer is not None
        last_error = ""
        sent_password = False
        while True:
            raw = await asyncio.wait_for(reader.readline(), timeout=30)
            if not raw:
                return False, last_error or "Authentication helper closed"
            line = raw.decode("utf-8", errors="replace").rstrip("\r\n")
            if line.startswith("PAM_PROMPT_ECHO_OFF") or line.startswith("PAM_PROMPT_ECHO_ON"):
                if sent_password:
                    # Unexpected second prompt: send empty line so helper can finish cleanly.
                    writer.write(b"\n")
                else:
                    writer.write(f"{password}\n".encode("utf-8"))
                    sent_password = True
                await writer.drain()
            elif line.startswith("PAM_ERROR_MSG "):
                last_error = line[len("PAM_ERROR_MSG "):].strip()
            elif line.startswith("PAM_TEXT_INFO "):
                pass
            elif line == "SUCCESS":
                return True, ""
            elif line == "FAILURE":
                return False, last_error
    except Exception as exc:
        return False, str(exc)
    finally:
        if writer is not None:
            try:
                writer.close()
            except Exception:
                pass
        if proc is not None and proc.returncode is None:
            try:
                proc.terminate()
                await asyncio.wait_for(proc.wait(), timeout=2)
            except Exception:
                proc.kill()


class AuthRequest:
    def __init__(self, cookie: str, future: asyncio.Future):
        self.cookie = cookie
        self.future = future
        self.task: asyncio.Task | None = None


class SequoiaPolkitAgent(ServiceInterface):
    def __init__(self):
        super().__init__("org.freedesktop.PolicyKit1.AuthenticationAgent")
        self.active: dict[str, AuthRequest] = {}

    @method()
    async def BeginAuthentication(
        self,
        action_id: "s",
        message: "s",
        icon_name: "s",
        details: "a{ss}",
        cookie: "s",
        identities: "a(sa{sv})",
    ) -> "":
        loop = asyncio.get_running_loop()
        future: asyncio.Future = loop.create_future()
        req = AuthRequest(cookie, future)
        self.active[cookie] = req

        resolved = resolve_identities(identities)
        emit({
            "type": "request",
            "cookie": cookie,
            "actionId": action_id,
            "message": message,
            "iconName": icon_name,
            "details": dict(details),
            "identities": resolved,
        })

        try:
            await future
        finally:
            self.active.pop(cookie, None)
            emit({"type": "done", "cookie": cookie})

    @method()
    def CancelAuthentication(self, cookie: "s") -> "":
        req = self.active.get(cookie)
        if req and not req.future.done():
            req.future.set_exception(
                DBusError("org.freedesktop.PolicyKit1.Error.Cancelled", "Authentication cancelled")
            )

    def handle_command(self, cmd: dict) -> None:
        kind = cmd.get("command")
        cookie = str(cmd.get("cookie", ""))
        req = self.active.get(cookie)
        if not req or req.future.done():
            return
        if kind == "cancel":
            if req.task and not req.task.done():
                req.task.cancel()
            req.future.set_exception(
                DBusError("org.freedesktop.PolicyKit1.Error.Cancelled", "Authentication cancelled")
            )
        elif kind == "respond":
            username = str(cmd.get("identity", ""))
            password = str(cmd.get("response", ""))
            if req.task and not req.task.done():
                return
            req.task = asyncio.create_task(self._run_attempt(req, username, password))

    async def _run_attempt(self, req: AuthRequest, username: str, password: str) -> None:
        ok, err = await verify_once(username, req.cookie, password)
        if req.future.done():
            return
        if ok:
            req.future.set_result(True)
        else:
            emit({
                "type": "error",
                "cookie": req.cookie,
                "message": err,
            })


async def read_stdin(agent: SequoiaPolkitAgent) -> None:
    loop = asyncio.get_running_loop()
    reader = asyncio.StreamReader()
    protocol = asyncio.StreamReaderProtocol(reader)
    await loop.connect_read_pipe(lambda: protocol, sys.stdin)
    while True:
        raw = await reader.readline()
        if not raw:
            break
        line = raw.decode("utf-8", errors="replace").strip()
        if not line:
            continue
        try:
            cmd = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(cmd, dict):
            agent.handle_command(cmd)


async def main() -> None:
    bus = await MessageBus(bus_type=BusType.SYSTEM).connect()
    agent = SequoiaPolkitAgent()
    bus.export(AGENT_PATH, agent)

    session_id = await find_session_id(bus)
    locale = os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "en_US.UTF-8"

    subject = ["unix-session", {"session-id": Variant("s", session_id)}]
    reply = await bus.call(Message(
        destination=POLKIT_DEST,
        path=POLKIT_AUTH_PATH,
        interface=POLKIT_AUTH_IFACE,
        member="RegisterAuthenticationAgent",
        signature="(sa{sv})ss",
        body=[subject, locale, AGENT_PATH],
    ))
    if reply.message_type.name == "ERROR":
        print(f"polkit-agent: registration failed: {reply.body}", file=sys.stderr, flush=True)
        return

    emit({"type": "ready", "sessionId": session_id})
    try:
        await read_stdin(agent)
    finally:
        try:
            await bus.call(Message(
                destination=POLKIT_DEST,
                path=POLKIT_AUTH_PATH,
                interface=POLKIT_AUTH_IFACE,
                member="UnregisterAuthenticationAgent",
                signature="(sa{sv})s",
                body=[subject, AGENT_PATH],
            ))
        except Exception:
            pass
        bus.disconnect()


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass
