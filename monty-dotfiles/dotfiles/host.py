"""The machine's name in the dotfiles."""

import os
import socket


def name():
    return os.environ.get("HOST_DOTFILES") or socket.gethostname()
