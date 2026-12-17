"""The machine's name in the dotfiles."""

import os

import bertbox


def name():
    return os.environ.get("HOST_DOTFILES") or bertbox.host.name()
