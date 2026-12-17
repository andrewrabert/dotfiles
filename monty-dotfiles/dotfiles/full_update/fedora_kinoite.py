"""Update Fedora Kinoite."""

import pathlib
import re
import shutil
import sys

from bertbox import cli

from dotfiles import errors, process, sudo

COMMAND = cli.command(
    "10-fedora-kinoite",
    "Update Fedora Kinoite",
    parameters=[
        cli.flag("rebase", "Rebase to newest Fedora version if available")
    ],
)


def current_version():
    release = pathlib.Path("/etc/os-release").read_text()
    for line in release.splitlines():
        key, _, value = line.partition("=")
        if key == "VERSION_ID":
            return int(value.strip().strip("\"'"))
    raise RuntimeError("/etc/os-release has no VERSION_ID")


async def latest_version():
    result = await process.run(
        "ostree",
        "--repo=/ostree/repo",
        "remote",
        "refs",
        "fedora",
        stdout=process.PIPE,
    )
    versions = []
    for line in result.stdout.decode().splitlines():
        fields = re.split("[:/]", line)
        if (
            len(fields) >= 5
            and fields[4] == "kinoite"
            and re.fullmatch("[0-9]+", fields[2])
        ):
            versions.append(int(fields[2]))
    return max(versions)


def new(repo, args):
    args = cli.parse(COMMAND, args)
    if not shutil.which("rpm-ostree"):
        return errors.UnsupportedUpdate()

    async def run():
        current = current_version()
        latest = await latest_version()
        if current < latest and args.rebase:
            print(f"Rebasing from Fedora {current} to {latest}")
            await sudo.run(
                "rpm-ostree",
                "rebase",
                f"fedora:fedora/{latest}/x86_64/kinoite",
            )
            return
        if current < latest:
            print(
                f"WARNING: Fedora {latest} is available (currently on "
                f"{current}); pass --rebase to upgrade",
                file=sys.stderr,
            )
        await sudo.run("rpm-ostree", "upgrade")

    return run
