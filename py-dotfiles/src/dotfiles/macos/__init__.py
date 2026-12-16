import pathlib
import platform

from dotfiles import errors, process


async def main(repo, args):
    if platform.system() != "Darwin":
        raise errors.UnsupportedUpdate()

    await process.run("brew", "update")
    await process.run("brew", "upgrade", "--no-ask")

    (pathlib.Path.home() / ".hushlogin").touch()
