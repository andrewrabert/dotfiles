"""The dotfiles checkout, and links into it."""

import pathlib

from bertbox import directory, files, symlink


def monty_dotfiles():
    return pathlib.Path(__file__).parent.parent


def dotfiles():
    return monty_dotfiles().parent


def delete(path):
    """Delete a file, a symlink, or a directory and all that is in it."""
    if path.is_dir() and not path.is_symlink():
        directory.delete(path)
    else:
        path.unlink(missing_ok=True)


def link(path, target):
    """Make the path a symlink to the target, in place of what is there."""
    if path.is_symlink() and symlink.target(path) == target:
        return
    delete(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    symlink.create(path, target)


def is_same(path, other):
    """Whether both are files with the same contents."""
    return (
        path.is_file()
        and other.is_file()
        and path.read_bytes() == other.read_bytes()
    )


def install(source, target):
    """Copy a file, executable as the source if the target is new."""
    print("Syncing", target)
    target.parent.mkdir(parents=True, exist_ok=True)
    is_new = not target.exists()
    files.copy(source, target)
    # Nothing else of a mode is in git, and a boot partition holds none.
    if is_new and files.mode(source) & 0o111:
        files.set_mode(target, 0o755)


def mirror(source, target):
    """Make the target a copy of the source directory, in place of what is there."""
    delete(target)
    target.mkdir(parents=True)
    for path in source.iterdir():
        copy = target / path.name
        if path.is_symlink():
            symlink.create(copy, symlink.target(path))
        elif path.is_dir():
            mirror(path, copy)
        else:
            files.copy(path, copy)
            files.set_mode(copy, files.mode(path))
