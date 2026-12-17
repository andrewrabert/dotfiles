"""KDE's configuration files."""

from dotfiles import process


async def kwriteconfig6(file, groups, key, value):
    """Set a key, and have the running programs read it."""
    arguments = ["--file", file]
    for group in groups:
        arguments.extend(["--group", group])
    arguments.extend(["--key", key, "--notify", value])
    await process.run("kwriteconfig6", *arguments)
