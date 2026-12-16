"""Plugins are the symlinks in the checkout's plugins directory, never a copy in an installed wheel."""

from dotfiles import fs

__path__ = [str(fs.dotfiles() / "py-dotfiles/src/dotfiles/plugins")]
