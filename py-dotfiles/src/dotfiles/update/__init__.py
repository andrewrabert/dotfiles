"""The updates `dotfiles update` runs: the public repo's in core, then each repo linked into $DOTFILES/.local/py-dotfiles/extras/."""

import importlib.util
import sys

from dotfiles import errors, fs
from dotfiles.update import core

_EXTRAS = fs.dotfiles_local() / "py-dotfiles/extras"


class Updates:
    """A repo's updates by name, each run as update(repo, args)."""

    def __init__(self, repo, updates):
        self.repo = repo
        self.updates = updates


def add_extra(name, package):
    """Link the py-dotfiles package into the extras as name."""
    package = package.expanduser().resolve()
    if not (package / "__init__.py").is_file():
        raise errors.UserError(f"{package}/__init__.py does not exist")
    fs.link(_EXTRAS / name, package)


def extras():
    """Each extra repo's root by name."""
    return {
        link.name: link.resolve().parent for link in sorted(_EXTRAS.glob("*"))
    }


def all():
    """Each repo's Updates by name: public first, then each extra repo by name."""
    repos = {"public": core.updates()}
    for init in sorted(_EXTRAS.glob("*/__init__.py")):
        name = init.parent.name
        spec = importlib.util.spec_from_file_location(
            name, init, submodule_search_locations=[str(init.parent)]
        )
        package = importlib.util.module_from_spec(spec)
        sys.modules[name] = package
        spec.loader.exec_module(package)
        repos[name] = package.updates()
    return repos
