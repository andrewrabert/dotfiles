import shutil

from dotfiles import errors, process


async def main(repo, args):
    # hostname is not set to anything useful
    if not shutil.which("termux-info"):
        raise errors.UnsupportedUpdate()
    if not shutil.which("ty"):
        await process.run("pkg", "install", "ty")
