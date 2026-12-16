import os
import pathlib
import shutil

from dotfiles import errors, fs


async def main(repo, args):
    target = pathlib.Path.home() / ".config/fontconfig"
    if not shutil.which("fc-list"):
        fs.delete(target)
        raise errors.UnsupportedUpdate()
    else:
        source = repo / "fontconfig"
        if os.path.realpath(target) != str(source):
            print("Linking configuration ...")
            fs.link(target, source)
