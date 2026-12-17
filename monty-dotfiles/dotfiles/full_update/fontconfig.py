"""Link the fontconfig configuration."""

import shutil

from bertbox import user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/fontconfig"
    if not shutil.which("fc-list"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "fontconfig"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
