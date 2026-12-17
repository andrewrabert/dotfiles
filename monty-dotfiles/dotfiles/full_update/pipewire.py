"""Link the pipewire configuration."""

import shutil

from bertbox import user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/pipewire"
    if not shutil.which("pipewire"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "pipewire"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
