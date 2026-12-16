import shutil

from dotfiles import errors, host, process
from dotfiles.full_update import uv


async def main(repo, args):
    if host.name() != "bedroom-tv":
        raise errors.UnsupportedUpdate()

    if not shutil.which("uv"):
        await uv.main(repo, ["--force"])
    await process.run("bertbox", "install", "--flatpak", "jellium-desktop")
