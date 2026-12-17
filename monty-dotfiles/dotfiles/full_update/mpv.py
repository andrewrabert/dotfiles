"""Link the mpv configuration."""

import shutil

from bertbox import user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/mpv"
    if not shutil.which("mpv"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "mpv"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
