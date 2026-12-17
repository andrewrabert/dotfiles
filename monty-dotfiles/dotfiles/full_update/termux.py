"""Set up Termux."""

import pathlib
import shutil

from bertbox import files, user

from dotfiles import errors, fs, process

SSHD_CONFIG = pathlib.Path(
    "/data/data/com.termux/files/usr/etc/ssh/sshd_config"
)
SSHD_CONFIG_TEXT = """PrintMotd no
PasswordAuthentication no
Subsystem sftp /data/data/com.termux/files/usr/libexec/sftp-server
"""
# The answer to every question.
YES = b"y\n" * 1000
SHARED_STORAGE = pathlib.Path("/storage/emulated/0")


def new(repo, args):
    if not shutil.which("termux-info"):
        return errors.UnsupportedUpdate()

    async def run():
        home = user.home()
        for target, source in (
            (home / ".termux", repo / "termux"),
            (home / "bin", repo / "termux/bin"),
        ):
            if target.resolve() != source:
                print("Linking configuration ...")
                fs.link(target, source)

        await process.run("pkg", "install", "-y", "openssh", "termux-services")
        await process.run("sv-enable", "sshd")

        if SSHD_CONFIG.is_file():
            print("Linking sshd configuration ...")
            SSHD_CONFIG.write_text(SSHD_CONFIG_TEXT)

        # yes | termux-setup-storage
        fs.link(home / "notes", SHARED_STORAGE / "Syncthing/default/notes")
        fs.link(home / "syncthing", SHARED_STORAGE / "Syncthing")
        fs.link(home / "download", SHARED_STORAGE / "Download")

        # symlinking wont work
        fs.mirror(repo / "termux/shortcuts", home / ".shortcuts")

        await process.run("pkg", "upgrade", stdin=YES)
        await process.run("pkg", "clean", stdin=YES)

        files.touch(home / ".hushlogin")

    return run
