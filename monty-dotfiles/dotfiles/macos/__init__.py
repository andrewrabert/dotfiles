"""Update macOS's packages."""

from bertbox import files, host, process, user

from dotfiles import errors


def new(repo, args):
    if host.os() != "macos":
        return errors.UnsupportedUpdate()

    async def run():
        await process.run("brew", "update")
        await process.run("brew", "upgrade", "--no-ask")
        files.touch(user.home() / ".hushlogin")

    return run
