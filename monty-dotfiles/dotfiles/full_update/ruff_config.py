"""Link the ruff configuration."""

from bertbox import process, user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/ruff"
    if not process.find("ruff"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "ruff"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
