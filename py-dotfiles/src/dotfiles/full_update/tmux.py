import os
import pathlib
import shutil

from dotfiles import errors, fs


async def main(repo, args):
    target = pathlib.Path.home() / ".tmux.conf"
    if not shutil.which("tmux"):
        fs.delete(target)
        raise errors.UnsupportedUpdate()
    else:
        source = repo / "tmux/.tmux.conf"
        if os.path.realpath(target) != str(source):
            print("Linking configuration ...")
            fs.delete(target)
            target.symlink_to(source)
