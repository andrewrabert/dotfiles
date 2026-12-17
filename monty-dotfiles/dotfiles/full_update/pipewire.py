"""Link the pipewire configuration."""

from bertbox import process, user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/pipewire"
    if not process.find("pipewire"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "pipewire"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
