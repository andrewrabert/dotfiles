"""Update uv's tools, and the dotfiles' uv scripts."""

import os
import pathlib
import shutil
import tempfile

from bertbox import cli, files, user

from dotfiles import errors, process, sudo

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


async def install_uv_sh(env):
    print(f"Installing uv from {UV_URL}")
    scratch = pathlib.Path(tempfile.mkdtemp())
    try:
        installer = scratch / "install.sh"
        await process.run("curl", "-LsSf", "-o", installer, UV_URL)
        files.set_mode(installer, 0o755)
        await process.run(
            installer, env={**env, "INSTALLER_NO_MODIFY_PATH": "1"}
        )
    finally:
        shutil.rmtree(scratch)
    print("Successfully installed uv")
    env["PATH"] = f"{user.home()}/.local/bin:{env.get('PATH', '')}"


def new(repo, args):
    args = cli.parse(COMMAND, args)
    if not args.force and not shutil.which("uv"):
        return errors.UnsupportedUpdate()

    async def run():
        env = {**os.environ}
        if not shutil.which("uv"):
            if not args.uv_sh and shutil.which("pacman"):
                print("Installing uv via pacman")
                await sudo.run("pacman", "-S", "--needed", "--noconfirm", "uv")
            elif not args.uv_sh and shutil.which("brew"):
                print("Installing uv via brew")
                await process.run("brew", "install", "--no-ask", "uv")
            else:
                await install_uv_sh(env)

        print("Upgrading all uv tool installs...")
        await process.run("uv", "tool", "upgrade", "--all", env=env)

        print("Updating uv PEP 723 scripts in dotfiles...")
        await process.run(
            "uv-update-all", repo / ".local/bin", check=False, env=env
        )

    return run
