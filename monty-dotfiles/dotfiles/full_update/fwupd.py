"""Say which firmware has updates."""

import shutil

from dotfiles import errors, process, sudo


def new(repo, args):
    if not shutil.which("fwupdmgr"):
        return errors.UnsupportedUpdate()

    async def run():
        await sudo.run("fwupdmgr", "refresh", "--force", check=False)
        # Captured, as fwupdmgr asks whether to upload a report otherwise.
        result = await sudo.run(
            "fwupdmgr",
            "get-updates",
            check=False,
            stdout=process.PIPE,
        )
        print(result.stdout.decode(), end="")

    return run
