"""Update Flatpak's apps."""

import shutil

from dotfiles import errors, process

FLATHUB_URL = "https://flathub.org/repo/flathub.flatpakrepo"


def new(repo, args):
    if not shutil.which("flatpak"):
        return errors.UnsupportedUpdate()

    async def run():
        for install_type in ("--user", "--system"):
            print(f"flatpak: {install_type}")
            await process.run(
                "flatpak",
                "remote-add",
                install_type,
                "--if-not-exists",
                "flathub",
                FLATHUB_URL,
                check=False,
            )
            await process.run(
                "flatpak", "update", install_type, "--assumeyes", check=False
            )
            await process.run(
                "flatpak",
                "uninstall",
                "--unused",
                install_type,
                "--assumeyes",
                check=False,
            )

    return run
