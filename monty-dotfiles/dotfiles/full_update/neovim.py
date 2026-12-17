"""Link the neovim configuration, and sync its plugins."""

import shutil

from bertbox import user

from dotfiles import errors, fs, process


def new(repo, args):
    target = user.home() / ".config/nvim"
    if not shutil.which("nvim"):
        fs.delete(target)
        fs.delete(user.home() / ".cache/nvim")
        fs.delete(user.home() / ".local/share/nvim")
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "nvim"
        if target.resolve() != source:
            fs.link(target, source)
        await process.run("nvim", "--headless", "-c", "PackSync", "+qa")

    return run
