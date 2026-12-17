"""Link the podman registries."""

from bertbox import process, user

from dotfiles import errors, fs


def new(repo, args):
    if not process.find("podman"):
        return errors.UnsupportedUpdate()

    async def run():
        target = user.home() / ".config/containers/registries.conf"
        source = repo / "podman/registries.conf"
        if target.resolve() != source:
            fs.link(target, source)

    return run
