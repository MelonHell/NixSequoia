"""Read JSON commands while the helper's D-Bus connection is available."""

import asyncio
import json
import sys


async def run_commands(bus, handle_commands):
    loop = asyncio.get_running_loop()
    stdin_closed_early = loop.create_future()
    started_reading = False

    def mark_closed():
        if not started_reading and not stdin_closed_early.done():
            stdin_closed_early.set_result(None)

    class CommandProtocol(asyncio.StreamReaderProtocol):
        def eof_received(self):
            keep_open = super().eof_received()
            # The handler may still be waiting for its initial D-Bus requests.
            mark_closed()
            return keep_open

        def connection_lost(self, exc):
            super().connection_lost(exc)
            mark_closed()

    async def iter_requests(reader):
        nonlocal started_reading
        started_reading = True
        async for line in reader:
            try:
                payload = json.loads(line)
            except (json.JSONDecodeError, UnicodeDecodeError) as error:
                print(f"bus_commands: ignoring malformed JSON: {error}", file=sys.stderr, flush=True)
                continue
            if isinstance(payload, dict):
                yield payload

    async def read_commands():
        reader = asyncio.StreamReader(limit=1024 * 1024)
        transport, _ = await loop.connect_read_pipe(lambda: CommandProtocol(reader), sys.stdin)
        try:
            await handle_commands(iter_requests(reader))
        finally:
            transport.close()

    commands = asyncio.create_task(read_commands())
    disconnected = asyncio.create_task(bus.wait_for_disconnect())
    try:
        completed, _ = await asyncio.wait(
            (commands, disconnected, stdin_closed_early), return_when=asyncio.FIRST_COMPLETED)
        for task in completed:
            task.result()
    finally:
        commands.cancel()
        if bus.connected:
            bus.disconnect()
        await asyncio.gather(commands, disconnected, return_exceptions=True)
