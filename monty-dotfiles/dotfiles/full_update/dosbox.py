"""Link the dosbox configuration."""

from bertbox import process, user

from dotfiles import errors, fs


def new(repo, args):
    target = user.home() / ".config/dosbox"
    if not process.find("dosbox"):
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "dosbox"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

    return run
