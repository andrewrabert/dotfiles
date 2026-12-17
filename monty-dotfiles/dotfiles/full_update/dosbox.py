"""Link the dosbox configuration."""

import shutil

from bertbox import user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/dosbox"
    if not shutil.which("dosbox"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "dosbox"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
