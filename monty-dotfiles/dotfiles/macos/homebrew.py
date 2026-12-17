"""Homebrew's packages."""

import json

from dotfiles import process


async def installed():
    result = await process.run(
        "brew", "info", "--json=v2", "--installed", stdout=process.PIPE
    )
    info = json.loads(result.stdout)
    names = [formula["full_name"] for formula in info["formulae"]]
    names.extend(cask["full_token"] for cask in info["casks"])
    return set(names)


async def install(packages):
    await process.run("brew", "install", "--no-ask", "--", *packages)
