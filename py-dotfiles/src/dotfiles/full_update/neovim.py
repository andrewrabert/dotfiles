import os
import pathlib
import shutil

from dotfiles import errors, fs, process


async def main(repo, args):
    home = pathlib.Path.home()
    target = home / ".config/nvim"
    if not shutil.which("nvim"):
        fs.delete(target)
        fs.delete(home / ".cache/nvim")
        fs.delete(home / ".local/share/nvim")
        raise errors.UnsupportedUpdate()

    source = repo / "nvim"
    if os.path.realpath(target) != str(source):
        fs.link(target, source)

    await process.run("nvim", "--headless", "-c", "PackSync", "+qa")
