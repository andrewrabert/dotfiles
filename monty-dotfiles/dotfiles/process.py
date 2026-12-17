"""Programs."""

import dataclasses
import shlex

import asyncio_subprocess

from dotfiles import errors

PIPE = asyncio_subprocess.PIPE
DEVNULL = asyncio_subprocess.DEVNULL


@dataclasses.dataclass
class Result:
    returncode: int | None
    stdout: bytes | None
    stderr: bytes | None


async def run(
    *command,
    check=True,
    cwd=None,
    env=None,
    stdin=None,
    stdout=None,
    stderr=None,
):
    proc = await asyncio_subprocess.create_subprocess_exec(
        *command,
        cwd=cwd,
        env=env,
        stdin=None if stdin is None else PIPE,
        stdout=stdout,
        stderr=stderr,
    )
    out, err = await proc.communicate(stdin)
    if check and proc.returncode:
        raise errors.ProcessError(
            f"exit {proc.returncode} - "
            + shlex.join(str(part) for part in command)
        )
    return Result(returncode=proc.returncode, stdout=out, stderr=err)
