"""Pacman's packages."""

import pathlib

from dotfiles import process, sudo

# What "pacman -T" exits with if some dependencies are not satisfied.
UNSATISFIED = 127


async def installed():
    result = await process.run("pacman", "-Qq", stdout=process.PIPE)
    return set(result.stdout.decode().split())


async def explicitly_installed():
    result = await process.run("pacman", "-Qqe", stdout=process.PIPE)
    return set(result.stdout.decode().split())


async def unsatisfied(dependencies):
    """The dependencies that no installed package provides."""
    result = await process.run(
        "pacman",
        "-T",
        "--",
        *dependencies,
        check=False,
        stdout=process.PIPE,
    )
    if result.returncode not in (0, UNSATISFIED):
        raise SystemExit(f"error: pacman -T exited with {result.returncode}")
    return set(result.stdout.decode().split())


async def install(packages, asdeps=False):
    options = ["--asdeps"] if asdeps else []
    await sudo.run(
        "pacman",
        "-S",
        "--needed",
        "--overwrite",
        "*",
        *options,
        "--",
        *packages,
    )


async def mark_explicit(packages):
    """Mark packages as installed for themselves, not as dependencies."""
    await sudo.run("pacman", "-D", "--asexplicit", "--", *packages)


def print_leftovers():
    """Name the files in /etc that pacman left for a person to merge."""
    for path in pathlib.Path("/etc").rglob("*"):
        if path.name.endswith((".pacnew", ".pacsave")):
            print(path)
