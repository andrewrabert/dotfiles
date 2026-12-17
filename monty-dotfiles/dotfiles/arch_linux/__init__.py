"""Update Arch Linux's packages."""

import pathlib

from bertbox import cli, directory, process, user

from dotfiles import color, errors, fs, sudo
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
    await process.run("sudo", "pacman", "-Sy")

    known = await process.run(
        "pacman",
        "-Si",
        "paru",
        check=False,
        stdout=process.DISCARD,
        stderr=process.DISCARD,
    )
    if not known.exit_code:
        log("Installing paru from repositories")
        await process.run(
            "sudo", "pacman", "-S", "--needed", "--noconfirm", "paru"
        )
        return

    log("Building paru from AUR")
    build = directory.temporary()
    try:
        snapshot = await process.run(
            "curl", PARU_URL, stdout=process.CAPTURE_BYTES
        )
        await process.run("tar", "-zxv", cwd=build, stdin=snapshot.stdout)
        await process.run(
            "makepkg",
            "-s",
            "--install",
            "--noconfirm",
            cwd=build / "paru",
            env=MAKEPKG_ENV,
        )
    finally:
        directory.delete(build)


async def update_aur(aur):
    log("Checking for AUR updates")
    listed = await process.run(
        "paru",
        "-Qua",
        check=False,
        stdout=process.CAPTURE,
        stderr=process.DISCARD,
    )
    outdated = sorted(line for line in listed.stdout.splitlines() if line)
    if not outdated:
        log("No AUR updates available")
    elif aur:
        log(f"Updating {len(outdated)} AUR packages")
        await process.run(
            "paru", "-Sua", "--noconfirm", "--devel", env=MAKEPKG_ENV
        )
    else:
        warn(f"⚠️  {len(outdated)} AUR package(s) have updates available:")
        print("\n".join(outdated))
        warn("Run with --aur flag to update them.")


async def ensure_key():
    known = await process.run(
        "pacman-key",
        "--list-keys",
        KEY_ID,
        check=False,
        stdout=process.DISCARD,
        stderr=process.DISCARD,
    )
    if known.exit_code:
        log("Adding personal GPG key to pacman keyring")
        await process.run(
            "sudo", "pacman-key", "--add", "/etc/pacman.d/ar.asc"
        )
        await process.run("sudo", "pacman-key", "--lsign-key", KEY_ID)


def new(repo, args):
    given = cli.parse(COMMAND, args)
    if not process.find("pacman"):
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
        if not process.find("paru"):
            await install_paru()

        log("Updating repository packages")
        await process.run("sudo", "pacman", "-Syu", "--noconfirm")

        if process.find("paru"):
            await update_aur(given.aur)

        if process.find("pkgfile"):
            log("Updating file cache")
            await process.run(
                "sudo", "pkgfile", "--update", stdout=process.DISCARD
            )

        # TODO create prune script which keeps n-number of old versions of a
        # package
        if process.find("paccache"):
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

    return run_as_root if given.as_root else run
