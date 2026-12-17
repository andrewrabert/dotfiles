"""Update macOS's packages."""

import platform

from bertbox import files, user

from dotfiles import errors, process


def new(repo, args):
    if platform.system() != "Darwin":
        return errors.UnsupportedUpdate()

    async def run():
        await process.run("brew", "update")
        await process.run("brew", "upgrade", "--no-ask")
        files.touch(user.home() / ".hushlogin")

    return run
