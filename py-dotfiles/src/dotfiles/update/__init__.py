"""The updates `dotfiles update` runs: the public repo's in core, then each repo linked into $DOTFILES/.local/py-dotfiles/extras/."""

import importlib.util
import sys

from dotfiles import fs
from dotfiles.update import core


class Updates:
    """A repo's updates by name, each run as update(repo, args)."""

    def __init__(self, repo, updates):
        self.repo = repo
        self.updates = updates


def all():
    """Each repo's Updates by name: public first, then each extra repo by name."""
    repos = {"public": core.updates()}
    for init in sorted(
        (fs.dotfiles_local() / "py-dotfiles/extras").glob("*/__init__.py")
    ):
        name = init.parent.name
        spec = importlib.util.spec_from_file_location(
            name, init, submodule_search_locations=[str(init.parent)]
        )
        package = importlib.util.module_from_spec(spec)
        sys.modules[name] = package
        spec.loader.exec_module(package)
        repos[name] = package.updates()
    return repos
