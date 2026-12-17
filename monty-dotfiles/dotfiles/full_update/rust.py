"""Update the Rust toolchains."""

import os
import pathlib

from bertbox import cli, directory, env, files, process, user

from dotfiles import errors, fs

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


async def install_rustup_sh():
    cargo_home = user.home() / ".cargo"
    env.set("CARGO_HOME", str(cargo_home))
    print(f"Installing rustup from {RUSTUP_URL}")
    scratch = directory.temporary()
    try:
        installer = scratch / "rustup.sh"
        await process.run("curl", "-o", installer, RUSTUP_URL)
        files.set_mode(installer, 0o755)
        await process.run(
            installer,
            "-y",
            "--no-modify-path",
            env={"RUSTUP_INIT_SKIP_PATH_CHECK": "yes"},
        )
    finally:
        directory.delete(scratch)
    print("Successfully installed rustup")
    env.set("PATH", f"{cargo_home}/bin:{os.environ.get('PATH', '')}")


async def has_installed(*arguments, prefix):
    """Whether rustup lists something that starts so."""
    listed = await process.run(
        "rustup", *arguments, check=False, stdout=process.CAPTURE
    )
    return any(line.startswith(prefix) for line in listed.stdout.splitlines())


def new(repo, args):
    given = cli.parse(COMMAND, args)
    if not given.force and not process.find("rustup"):
        return errors.UnsupportedUpdate()

    async def run():
        if not process.find("rustup"):
            if not given.rustup_sh and process.find("pacman"):
                print("Installing rustup via pacman")
                await process.run(
                    "sudo", "pacman", "-S", "--needed", "--noconfirm", "rustup"
                )
            else:
                await install_rustup_sh()

        if not await has_installed("toolchain", "list", prefix="stable-"):
            print("Installing toolchain: stable")
            await process.run("rustup", "toolchain", "install", "stable")
        if not await has_installed(
            "component", "list", "--installed", prefix="rust-analyzer-"
        ):
            print("Installing component: rust-analyzer")
            await process.run("rustup", "component", "add", "rust-analyzer")
        await process.run("rustup", "update")

        cargo_home = pathlib.Path(
            os.environ.get("CARGO_HOME") or user.home() / ".cargo"
        )
        target = cargo_home / "config.toml"
        source = repo / "cargo/config.toml"
        if target.resolve() != source:
            print("Linking cargo config ...")
            fs.link(target, source)

    return run
