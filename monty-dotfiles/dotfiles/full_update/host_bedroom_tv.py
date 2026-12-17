"""Install what only bedroom-tv has."""

from bertbox import process

from dotfiles import errors, host
from dotfiles.full_update import uv


def new(repo, args):
    if host.name() != "bedroom-tv":
        return errors.UnsupportedUpdate()

    async def run():
        if not process.find("uv"):
            install_uv = uv.new(repo, ["--force"])
            await install_uv()
        await process.run("bertbox", "install", "--flatpak", "jellium-desktop")

    return run
