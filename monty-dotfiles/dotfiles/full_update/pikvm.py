"""Update PiKVM's packages."""

import os

from dotfiles import errors, process
from dotfiles.arch_linux import pacman

BLUE = "\033[0;34m"
RED = "\033[0;31m"
NC = "\033[0m"


def announce(message):
    print(f"{BLUE}==> {message}...{NC}")


async def installed():
    result = await process.run(
        "pacman", "-Qq", check=False, stdout=process.PIPE
    )
    return result.stdout.decode().split()


async def cache_packages():
    result = await process.run(
        "pacman",
        "-Sp",
        *await installed(),
        check=False,
        stdout=process.PIPE,
        stderr=process.DEVNULL,
    )
    if all(
        line.startswith("file://")
        for line in result.stdout.decode().splitlines()
    ):
        print("All packages cached")
        return
    print(f"{RED}Some packages not cached, downloading...{NC}")
    await process.run(
        "pacman", "-Sw", "--noconfirm", *await installed(), check=False
    )


def new(repo, args):
    if os.environ.get("HOST_DOTFILES") != "pikvm":
        return errors.UnsupportedUpdate()

    async def run():
        announce("Updating all installed packages")
        await process.run("pacman", "-Syu", "--noconfirm", check=False)
        print()

        announce("Checking for foreign packages (not in repos)")
        await process.run("pacman", "-Qm", check=False)
        print()

        announce("Checking for packages with missing dependencies")
        await process.run("pacman", "-Dk", check=False)
        print()

        announce("Checking if all installed packages are cached")
        await cache_packages()
        print()

        announce("Pruning pacman cache to only installed packages")
        await process.run("paccache", "--remove", "--keep", "1", check=False)
        print()

        announce("Checking for .pacnew and .pacsave files")
        pacman.print_leftovers()
        print()

    return run
