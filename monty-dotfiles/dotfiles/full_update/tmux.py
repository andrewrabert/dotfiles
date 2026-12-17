"""Link the tmux configuration."""

from bertbox import process, user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".tmux.conf"
    if not process.find("tmux"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "tmux/.tmux.conf"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
