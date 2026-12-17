"""Link the tmux configuration."""

import shutil

from bertbox import user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".tmux.conf"
    if not shutil.which("tmux"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "tmux/.tmux.conf"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
