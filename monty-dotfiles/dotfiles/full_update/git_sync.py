"""Build git-sync's cache."""

from bertbox import process

from dotfiles import errors


def new(repo, args):
    if not process.find("git-sync"):
        return errors.UnsupportedUpdate()

    async def run():
        await process.run("git-sync", "--build-cache")

    return run
