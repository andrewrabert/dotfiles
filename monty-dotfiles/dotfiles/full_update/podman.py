"""Link the podman registries."""

import shutil

from bertbox import user

from dotfiles import errors, fs


def new(repo, args):
    if not shutil.which("podman"):
        return errors.UnsupportedUpdate()

    async def run():
        target = user.home() / ".config/containers/registries.conf"
        source = repo / "podman/registries.conf"
        if target.resolve() != source:
            fs.link(target, source)

    return run
