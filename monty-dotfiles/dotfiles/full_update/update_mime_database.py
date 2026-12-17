"""Link the MIME types, and update their database."""

import shutil

from bertbox import user

from dotfiles import errors, fs, process


def new(repo, args):
    mimeapps = user.home() / ".config/mimeapps.list"
    mime_dir = user.home() / ".local/share/mime"
    if not shutil.which("update-mime-database"):
        fs.delete(mimeapps)
        fs.delete(mime_dir)
        return errors.UnsupportedUpdate()

    async def run():
        fs.link(mimeapps, repo / "mimeapps/mimeapps.list")

        packages = mime_dir / "packages"
        source = repo / "shared-mime-info/packages"
        if packages.is_dir() and packages.resolve() != source:
            raise SystemExit(f"error: {packages} unexpectedly exists")
        fs.link(packages, source)
        await process.run("update-mime-database", mime_dir, check=False)

    return run
