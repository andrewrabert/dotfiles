"""Remove the broken symlinks from ~/.local/bin."""

from bertbox import user


def new(repo, args):
    async def run():
        for path in (user.home() / ".local/bin").glob("*"):
            if path.is_symlink() and not path.exists():
                path.unlink()

    return run
