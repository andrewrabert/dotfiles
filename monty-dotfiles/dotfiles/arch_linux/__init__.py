"""Update Arch Linux's packages."""

import os
import pathlib
import shutil
import tempfile

from bertbox import cli, user

from dotfiles import color, errors, fs, process, sudo
from dotfiles.arch_linux import pacman

COMMAND = cli.command(
    "10-arch-linux",
    "Update Arch Linux's packages",
    parameters=[
        cli.flag(
            "as_root", "Only list the .pac* files and delete the mirrorlist's"
        ),
        cli.flag("aur", "Also update the packages from the AUR"),
    ],
)
KEY_ID = "952DF315E396E06A"
PARU_URL = "https://aur.archlinux.org/cgit/aur.git/snapshot/paru.tar.gz"
MAKEPKG_ENV = {"PKGEXT": ".pkg.tar"}


def log(message):
    print(f"{color.MAGENTA}{message} ...{color.RESET}")


def warn(message):
    print(f"{color.YELLOW}{message}{color.RESET}")


async def install_paru():
    log("Syncing package databases")
    await sudo.run("pacman", "-Sy")

    result = await process.run(
        "pacman",
        "-Si",
        "paru",
        check=False,
        stdout=process.DEVNULL,
        stderr=process.DEVNULL,
    )
    if not result.returncode:
        log("Installing paru from repositories")
        await sudo.run("pacman", "-S", "--needed", "--noconfirm", "paru")
        return

    log("Building paru from AUR")
    build = pathlib.Path(tempfile.mkdtemp())
    try:
        result = await process.run("curl", PARU_URL, stdout=process.PIPE)
        await process.run("tar", "-zxv", cwd=build, stdin=result.stdout)
        await process.run(
            "makepkg",
            "-s",
            "--install",
            "--noconfirm",
            cwd=build / "paru",
            env={**os.environ, **MAKEPKG_ENV},
        )
    finally:
        shutil.rmtree(build)


async def update_aur(aur):
    log("Checking for AUR updates")
    result = await process.run(
        "paru",
        "-Qua",
        check=False,
        stdout=process.PIPE,
        stderr=process.DEVNULL,
    )
    outdated = sorted(
        line for line in result.stdout.decode().splitlines() if line
    )
    if not outdated:
        log("No AUR updates available")
    elif aur:
        log(f"Updating {len(outdated)} AUR packages")
        await process.run(
            "paru",
            "-Sua",
            "--noconfirm",
            "--devel",
            env={**os.environ, **MAKEPKG_ENV},
        )
    else:
        warn(f"⚠️  {len(outdated)} AUR package(s) have updates available:")
        print("\n".join(outdated))
        warn("Run with --aur flag to update them.")


async def ensure_key():
    result = await process.run(
        "pacman-key",
        "--list-keys",
        KEY_ID,
        check=False,
        stdout=process.DEVNULL,
        stderr=process.DEVNULL,
    )
    if result.returncode:
        log("Adding personal GPG key to pacman keyring")
        await sudo.run("pacman-key", "--add", "/etc/pacman.d/ar.asc")
        await sudo.run("pacman-key", "--lsign-key", KEY_ID)


def new(repo, args):
    args = cli.parse(COMMAND, args)
    if not shutil.which("pacman"):
        return errors.UnsupportedUpdate()

    async def run_as_root():
        pathlib.Path("/etc/pacman.d/mirrorlist.pacnew").unlink(missing_ok=True)
        pacman.print_leftovers()

    async def run():
        target = user.home() / ".config/pacman"
        source = repo / "pacman"
        if target.resolve() != source:
            fs.link(target, source)

        await ensure_key()
        if not shutil.which("paru"):
            await install_paru()

        log("Updating repository packages")
        await sudo.run("pacman", "-Syu", "--noconfirm")

        if shutil.which("paru"):
            await update_aur(args.aur)

        if shutil.which("pkgfile"):
            log("Updating file cache")
            await sudo.run("pkgfile", "--update", stdout=process.DEVNULL)

        # TODO create prune script which keeps n-number of old versions of a
        # package
        if shutil.which("paccache"):
            log("Pruning package cache")
            await process.run(
                "paccache",
                "--remove",
                "--keep",
                "3",
                "--min-mtime",
                "30 days ago",
            )

        log("Locating .pac* files")
        await sudo.run_update("public/10-arch-linux", "--as-root")

    return run_as_root if args.as_root else run
