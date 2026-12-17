"""Update the Rust toolchains."""

import os
import pathlib
import shutil
import tempfile

from bertbox import cli, files, user

from dotfiles import errors, fs, process, sudo

COMMAND = cli.command(
    "30-rust",
    "Update the Rust toolchains",
    parameters=[
        cli.flag("force", "Force installation", short="f"),
        cli.flag(
            "rustup_sh",
            "Install rustup via sh.rustup.rs even if pacman is present",
        ),
    ],
)
RUSTUP_URL = "https://sh.rustup.rs"


async def install_rustup_sh(env):
    cargo_home = user.home() / ".cargo"
    env["CARGO_HOME"] = str(cargo_home)
    print(f"Installing rustup from {RUSTUP_URL}")
    scratch = pathlib.Path(tempfile.mkdtemp())
    try:
        installer = scratch / "rustup.sh"
        await process.run("curl", "-o", installer, RUSTUP_URL, env=env)
        files.set_mode(installer, 0o755)
        await process.run(
            installer,
            "-y",
            "--no-modify-path",
            env={**env, "RUSTUP_INIT_SKIP_PATH_CHECK": "yes"},
        )
    finally:
        shutil.rmtree(scratch)
    print("Successfully installed rustup")
    env["PATH"] = f"{cargo_home}/bin:{env.get('PATH', '')}"


async def has_installed(*arguments, prefix, env):
    """Whether rustup lists something that starts so."""
    result = await process.run(
        "rustup", *arguments, check=False, env=env, stdout=process.PIPE
    )
    return any(
        line.startswith(prefix) for line in result.stdout.decode().splitlines()
    )


def new(repo, args):
    args = cli.parse(COMMAND, args)
    if not args.force and not shutil.which("rustup"):
        return errors.UnsupportedUpdate()

    async def run():
        env = {**os.environ}
        if not shutil.which("rustup"):
            if not args.rustup_sh and shutil.which("pacman"):
                print("Installing rustup via pacman")
                await sudo.run(
                    "pacman", "-S", "--needed", "--noconfirm", "rustup"
                )
            else:
                await install_rustup_sh(env)

        if not await has_installed(
            "toolchain", "list", prefix="stable-", env=env
        ):
            print("Installing toolchain: stable")
            await process.run(
                "rustup", "toolchain", "install", "stable", env=env
            )
        if not await has_installed(
            "component",
            "list",
            "--installed",
            prefix="rust-analyzer-",
            env=env,
        ):
            print("Installing component: rust-analyzer")
            await process.run(
                "rustup", "component", "add", "rust-analyzer", env=env
            )
        await process.run("rustup", "update", env=env)

        cargo_home = pathlib.Path(
            env.get("CARGO_HOME") or user.home() / ".cargo"
        )
        target = cargo_home / "config.toml"
        source = repo / "cargo/config.toml"
        if target.resolve() != source:
            print("Linking cargo config ...")
            fs.link(target, source)

    return run
