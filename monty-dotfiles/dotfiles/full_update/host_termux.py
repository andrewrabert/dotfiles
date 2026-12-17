"""Install what only Termux has."""

import shutil

from dotfiles import errors, process


def new(repo, args):
    # hostname is not set to anything useful
    if not shutil.which("termux-info"):
        return errors.UnsupportedUpdate()

    async def run():
        if not shutil.which("ty"):
            await process.run("pkg", "install", "ty")

    return run
