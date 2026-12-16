import shutil
import sys

from dotfiles import errors, process


async def main(repo, args):
    if not shutil.which("fwupdmgr"):
        raise errors.UnsupportedUpdate()

    await process.run("sudo", "fwupdmgr", "refresh", "--force", check=False)
    # tee to disable upload question
    result = await process.run(
        "sudo",
        "fwupdmgr",
        "get-updates",
        check=False,
        stdout=process.PIPE,
    )
    sys.stdout.buffer.write(result.stdout)
    sys.stdout.flush()
