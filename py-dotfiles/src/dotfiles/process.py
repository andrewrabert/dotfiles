import asyncio
import contextvars
import dataclasses
import shlex

from dotfiles import errors

PIPE = asyncio.subprocess.PIPE
DEVNULL = asyncio.subprocess.DEVNULL
BEFORE_RUN = contextvars.ContextVar("before_process_run", default=None)


@dataclasses.dataclass
class Result:
    returncode: int | None
    stdout: bytes | None


async def run(
    *command,
    check=True,
    cwd=None,
    env=None,
    stdin=None,
    stdout=None,
    stderr=None,
):
    before_run = BEFORE_RUN.get()
    if before_run is not None:
        before_run()
    proc = await asyncio.create_subprocess_exec(
        *command,
        cwd=cwd,
        env=env,
        stdin=None if stdin is None else PIPE,
        stdout=stdout,
        stderr=stderr,
    )
    out, _ = await proc.communicate(stdin)
    if check and proc.returncode:
        raise errors.ProcessError(
            proc, shlex.join(str(part) for part in command)
        )
    return Result(returncode=proc.returncode, stdout=out)
