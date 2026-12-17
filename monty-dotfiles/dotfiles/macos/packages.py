"""The packages a Mac is expected to have."""

import platform
import shutil

from dotfiles import errors
from dotfiles.macos import homebrew

EXPECTED_PACKAGES = {
    "aria2",
    "ast-grep",
    "bat",
    "coreutils",
    "curl",
    "curlie",
    "diffutils",  # added mainly so zsh diff completion completes second path
    "exiftool",
    "exiv2",
    "fd",
    "font-hack",
    "font-hack-nerd-font",
    "fzf",
    "gifsicle",
    "git",
    "gnu-sed",
    "gnu-tar",
    "htop",
    "hyperfine",
    "imagemagick",
    "innoextract",
    "iperf3",
    "jpegoptim",
    "jq",
    "moreutils",
    "neovim",
    "node",
    "openssh",
    "oxipng",
    "prettier",
    "ripgrep",
    "rsync",
    "ruff",
    "sevenzip",  # aka _the_ 7zip
    "stylua",
    "tmux",
    "tree-sitter-cli",
    "ty",
    "unzip",
    "uv",
    "vips",
    "yazi",
    "zip",
    "zsh",
    "zstd",
}


def new(repo, args):
    if platform.system() != "Darwin":
        return errors.UnsupportedUpdate()

    async def run():
        expected = EXPECTED_PACKAGES.copy()
        if shutil.which("docker"):
            expected.add("docker-completion")
        missing = expected - await homebrew.installed()
        if missing:
            await homebrew.install(sorted(missing))

    return run
