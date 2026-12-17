"""Pacman's packages."""

import pathlib

from bertbox import process

# What "pacman -T" exits with if some dependencies are not satisfied.
UNSATISFIED = 127


async def installed():
    listed = await process.run("pacman", "-Qq", stdout=process.CAPTURE)
    return set(listed.stdout.split())


async def explicitly_installed():
    listed = await process.run("pacman", "-Qqe", stdout=process.CAPTURE)
    return set(listed.stdout.split())


async def unsatisfied(dependencies):
    """The dependencies that no installed package provides."""
    tested = await process.run(
        "pacman",
        "-T",
        "--",
        *dependencies,
        check=False,
        stdout=process.CAPTURE,
    )
    if tested.exit_code not in (0, UNSATISFIED):
        raise SystemExit(f"error: pacman -T exited with {tested.exit_code}")
    return set(tested.stdout.split())


async def install(packages, asdeps=False):
    options = ["--asdeps"] if asdeps else []
    await process.run(
        "sudo",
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
    await process.run("sudo", "pacman", "-D", "--asexplicit", "--", *packages)


def print_leftovers():
    """Name the files in /etc that pacman left for a person to merge."""
    for path in pathlib.Path("/etc").rglob("*"):
        if path.name.endswith((".pacnew", ".pacsave")):
            print(path)
