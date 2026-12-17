"""Install the NetworkManager dispatcher scripts."""

import pathlib

from bertbox import cli, files, process

from dotfiles import errors, fs, sudo

COMMAND = cli.command(
    "60-networkmanager",
    "Install the NetworkManager dispatcher scripts",
    parameters=[cli.flag("as_root", "Only copy the scripts into /etc")],
)
TARGET_DIR = pathlib.Path("/etc/NetworkManager/dispatcher.d")


def outdated(source_dir):
    """The scripts that are not installed as they are, and root's."""
    return [
        source
        for source in source_dir.iterdir()
        if not fs.is_same(source, TARGET_DIR / source.name)
        or files.owner(TARGET_DIR / source.name) != "root"
        or files.group(TARGET_DIR / source.name) != "root"
    ]


def new(repo, args):
    given = cli.parse(COMMAND, args)
    if not process.find("nmcli"):
        return errors.UnsupportedUpdate()
    source_dir = repo / "networkmanager/dispatcher.d"

    async def run_as_root():
        for source in outdated(source_dir):
            target = TARGET_DIR / source.name
            # A new file is root's.
            target.unlink(missing_ok=True)
            fs.install(source, target)

    async def run():
        if outdated(source_dir):
            await sudo.run_update("public/60-networkmanager", "--as-root")

    return run_as_root if given.as_root else run
