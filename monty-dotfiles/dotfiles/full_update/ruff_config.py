"""Link the ruff configuration."""

import shutil

from bertbox import user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/ruff"
    if not shutil.which("ruff"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "ruff"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
