"""Update uv's tools, and the dotfiles' uv scripts."""

import os

from bertbox import cli, directory, env, files, process, user

from dotfiles import errors

COMMAND = cli.command(
    "35-uv",
    "Update uv's tools",
    parameters=[
        cli.flag("force", "Force installation", short="f"),
        cli.flag(
            "uv_sh",
            "Install uv via astral.sh even if pacman or brew is present",
        ),
    ],
)
UV_URL = "https://astral.sh/uv/install.sh"


async def install_uv_sh():
    print(f"Installing uv from {UV_URL}")
    scratch = directory.temporary()
    try:
        installer = scratch / "install.sh"
        await process.run("curl", "-LsSf", "-o", installer, UV_URL)
        files.set_mode(installer, 0o755)
        await process.run(installer, env={"INSTALLER_NO_MODIFY_PATH": "1"})
    finally:
        directory.delete(scratch)
    print("Successfully installed uv")
    env.set("PATH", f"{user.home()}/.local/bin:{os.environ.get('PATH', '')}")


def new(repo, args):
    given = cli.parse(COMMAND, args)
    if not given.force and not process.find("uv"):
        return errors.UnsupportedUpdate()

    async def run():
        if not process.find("uv"):
            if not given.uv_sh and process.find("pacman"):
                print("Installing uv via pacman")
                await process.run(
                    "sudo", "pacman", "-S", "--needed", "--noconfirm", "uv"
                )
            elif not given.uv_sh and process.find("brew"):
                print("Installing uv via brew")
                await process.run("brew", "install", "--no-ask", "uv")
            else:
                await install_uv_sh()

        print("Upgrading all uv tool installs...")
        await process.run("uv", "tool", "upgrade", "--all")

        print("Updating uv PEP 723 scripts in dotfiles...")
        await process.run("uv-update-all", repo / ".local/bin", check=False)

    return run
