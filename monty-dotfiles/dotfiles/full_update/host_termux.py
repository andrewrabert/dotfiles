"""Install what only Termux has."""

from bertbox import process

from dotfiles import errors


def new(repo, args):
    # hostname is not set to anything useful
    if not process.find("termux-info"):
        return errors.UnsupportedUpdate()

    async def run():
        if not process.find("ty"):
            await process.run("pkg", "install", "ty")

    return run
