"""Install what only bedroom-tv has."""

import shutil

from dotfiles import errors, host, process
from dotfiles.full_update import uv


def new(repo, args):
    if host.name() != "bedroom-tv":
        return errors.UnsupportedUpdate()

    async def run():
        if not shutil.which("uv"):
            install_uv = uv.new(repo, ["--force"])
            await install_uv()
        await process.run("bertbox", "install", "--flatpak", "jellium-desktop")

    return run
