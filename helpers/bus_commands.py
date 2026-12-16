"""Read JSON commands while the helper's D-Bus connection is available."""

import asyncio
import json
import sys


async def run_commands(bus, handle_commands):
    loop = asyncio.get_running_loop()
    stdin_closed = loop.create_future()

    class CommandProtocol(asyncio.StreamReaderProtocol):
        def eof_received(self):
            keep_open = super().eof_received()
            # The handler may still be waiting for its initial D-Bus requests.
            if not stdin_closed.done():
                stdin_closed.set_result(None)
            return keep_open

    async def read_commands():
        reader = asyncio.StreamReader()
        transport, _ = await loop.connect_read_pipe(lambda: CommandProtocol(reader), sys.stdin)
        try:
            await handle_commands(json.loads(line) async for line in reader)
        finally:
            transport.close()

    commands = asyncio.create_task(read_commands())
    disconnected = asyncio.create_task(bus.wait_for_disconnect())
    try:
        completed, _ = await asyncio.wait(
            (commands, disconnected, stdin_closed), return_when=asyncio.FIRST_COMPLETED)
        for task in completed:
            task.result()
    finally:
        commands.cancel()
        if bus.connected:
            bus.disconnect()
        await asyncio.gather(commands, disconnected, return_exceptions=True)
