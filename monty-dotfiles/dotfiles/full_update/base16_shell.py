"""Clone or update tinted-shell."""

import os
import pathlib

from bertbox import process, user

from dotfiles import fs

REPOS = ["tinted-shell"]


def new(repo, args):
    async def run():
        data_dir = pathlib.Path(
            os.environ.get("XDG_DATA_DIR") or user.home() / ".local/share"
        )
        base_dir = data_dir / "tinted-theming"
        base_dir.mkdir(parents=True, exist_ok=True)

        for name in REPOS:
            clone = base_dir / name
            if clone.is_dir():
                await process.run("git", "clean", "-xdff", cwd=clone)
                await process.run("git", "reset", "--hard", "-q", cwd=clone)
                await process.run("git", "pull", "-q", cwd=clone)
            else:
                await process.run(
                    "git",
                    "clone",
                    f"https://github.com/tinted-theming/{name}",
                    clone,
                    stdout=process.DISCARD,
                )

        target = data_dir / "base16-shell"
        source = base_dir / "tinted-shell"
        if target.resolve() != source:
            fs.link(target, source)

    return run
