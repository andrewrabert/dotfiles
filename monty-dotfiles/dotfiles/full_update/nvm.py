"""Update nvm, and node with it."""

import os
import pathlib

from bertbox import cli, process, user

from dotfiles import errors

COMMAND = cli.command(
    "30-nvm",
    "Update nvm, and node with it",
    parameters=[cli.flag("force", "Force installation", short="f")],
)

NVM_SCRIPT = """set -e
. ./nvm.sh
nvm install node --latest-npm
npm install -g npm@latest
NVM_SYMLINK_CURRENT=true nvm use node
"""


def new(repo, args):
    given = cli.parse(COMMAND, args)
    install_dir = (
        pathlib.Path(
            os.environ.get("XDG_DATA_DIR") or user.home() / ".local/share"
        )
        / "nvm"
    )
    if not given.force and not install_dir.is_dir():
        return errors.UnsupportedUpdate()

    async def run():
        if install_dir.is_dir():
            await process.run("git", "clean", "-fd", cwd=install_dir)
            await process.run("git", "pull", cwd=install_dir)
        else:
            install_dir.parent.mkdir(parents=True, exist_ok=True)
            await process.run(
                "git",
                "clone",
                "https://github.com/creationix/nvm",
                install_dir,
                stdout=process.DISCARD,
            )
        await process.run("sh", "-c", NVM_SCRIPT, cwd=install_dir)

    return run
