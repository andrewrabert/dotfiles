"""The user's base directories."""

import os
import pathlib
import posix

from bertbox import user

from dotfiles import process


def config_home():
    value = os.environ.get("XDG_CONFIG_HOME")
    return pathlib.Path(value) if value else user.home() / ".config"


def data_home():
    value = os.environ.get("XDG_DATA_HOME")
    return pathlib.Path(value) if value else user.home() / ".local/share"


def runtime_dir():
    value = os.environ.get("XDG_RUNTIME_DIR")
    if value:
        return pathlib.Path(value)
    return pathlib.Path(f"/run/user/{posix.getuid()}")


async def update_desktop_database():
    await process.run("update-desktop-database")
