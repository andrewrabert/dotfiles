"""The dotfiles checkout; a non-editable wheel replaces this with the checkout it was built from."""

import pathlib

DOTFILES = pathlib.Path(__file__).resolve().parents[3]
