"""Link the neovim configuration, and sync its plugins."""

from bertbox import process, user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/nvim"
    if not process.find("nvim"):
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
