"""Build git-sync's cache."""

import shutil

from dotfiles import errors, process


def new(repo, args):
    if not shutil.which("git-sync"):
        return errors.UnsupportedUpdate()

    async def run():
        await process.run("git-sync", "--build-cache")

    return run
