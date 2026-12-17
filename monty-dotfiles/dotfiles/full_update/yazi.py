"""Link the yazi configuration."""

import shutil

from bertbox import user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/yazi"
    if not shutil.which("yazi"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "yazi"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
