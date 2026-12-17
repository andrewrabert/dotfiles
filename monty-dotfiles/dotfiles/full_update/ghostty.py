"""Link the ghostty configuration."""

import pathlib
import platform
import shutil

from bertbox import user

from dotfiles import errors, fs

MACOS_APP = pathlib.Path("/Applications/Ghostty.app")


def new(repo, args):
    macos = platform.system() == "Darwin"
    if macos:
        target = (
            user.home() / "Library/Application Support/com.mitchellh.ghostty"
        )
        installed = MACOS_APP.is_dir()
    else:
        target = user.home() / ".config/ghostty"
        installed = shutil.which("ghostty") is not None

    if not installed:
        fs.delete(target)
        return errors.UnsupportedUpdate()

    async def run():
        source = repo / "ghostty"
        if target.resolve() != source:
            print("Linking configuration ...")
            fs.link(target, source)

        config_local = source / "config-local"
        if macos:
            config_local.write_text("config-file = config-macos\n")
        else:
            config_local.unlink(missing_ok=True)

    return run
