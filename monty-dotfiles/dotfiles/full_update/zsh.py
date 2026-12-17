"""Link the zsh configuration."""

from bertbox import process, user

from dotfiles import errors, fs, host


def new(repo, args):
    home = user.home()
    if not process.find("zsh"):
        fs.delete(home / ".zshenv")
        fs.delete(home / ".zshrc")
        fs.delete(home / ".zlogin")
        return errors.UnsupportedUpdate()

    async def run():
        fs.link(home / ".zshenv", repo / "zsh/.zshenv")
        fs.link(home / ".zshrc", repo / "zsh/.zshrc")
        zlogin = repo / "zsh/hosts" / host.name() / ".zlogin"
        if zlogin.is_file():
            fs.link(home / ".zlogin", zlogin)
        (home / ".zcompdump").unlink(missing_ok=True)
        await process.run("zsh", "-ic", "echo -n")

    return run
