import shutil

from dotfiles import errors, process


async def main(repo, args):
    if not shutil.which("git-sync"):
        raise errors.UnsupportedUpdate()

    await process.run("git-sync", "--build-cache")
