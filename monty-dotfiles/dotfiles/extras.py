"""The other repos with updates, each linked as monty-dotfiles/extras/NAME.

An extra is a package whose updates(repo) gives its updates by name, as core
does. It can import from dotfiles, and its own modules from extras.NAME.
"""

import pathlib

from dotfiles import fs


def add(name, package):
    """Link the package into the extras as name."""
    if not name.isidentifier():
        raise SystemExit(f"error: {name} is not a Python package name")
    package = pathlib.Path(package).resolve()
    if not (package / "__init__.py").is_file():
        raise SystemExit(f"error: {package}/__init__.py does not exist")
    fs.link(fs.monty_dotfiles() / "extras" / name, package)


def roots():
    """Each extra repo's root by name."""
    return {
        link.name: link.resolve().parent
        for link in (fs.monty_dotfiles() / "extras").glob("*")
        if link.is_dir()
    }


def updates(name, root):
    """The extra repo's updates by name."""
    namespace = {}
    # Monty has no importlib.
    exec(f"from extras import {name} as extra", namespace)
    return namespace["extra"].updates(root)
