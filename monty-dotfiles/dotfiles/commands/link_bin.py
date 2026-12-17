"""Link the scripts this machine uses into the dotfiles bin."""

import os
import pathlib

from bertbox import files, symlink

from dotfiles import extras, fs, host

HOST_DIRS = {
    "aweber": ["scripts/mcp"],
    "mars": ["scripts/media"],
    "sol": ["scripts/media"],
    "phobos": ["scripts/mcp", "scripts/media"],
}


def installed_commands(dest):
    """What PATH has, leaving out the dotfiles bin."""
    return {
        path.name
        for entry in os.environ["PATH"].split(os.pathsep)
        if pathlib.Path(entry).is_dir()
        and pathlib.Path(entry).resolve() != dest
        for path in pathlib.Path(entry).iterdir()
        if path.is_file() and files.mode(path) & 0o111
    }


def collect_sources(primary, extra_roots, hostname, dest):
    """Where scripts come from: a later source overrides an earlier one."""
    sources = [primary / "scripts/hosts" / hostname]
    sources.extend(root / "scripts/hosts" / hostname for root in extra_roots)

    installed = installed_commands(dest)
    sources.extend(
        path
        for path in (primary / "scripts/commands").iterdir()
        if path.name in installed
    )

    sources.append(primary / "scripts/terminal")
    sources.extend(root / "scripts/terminal" for root in extra_roots)
    sources.extend(primary / path for path in HOST_DIRS.get(hostname, []))
    return sources


def link_target(script):
    """The script, or what it is a symlink to."""
    if script.is_symlink():
        return script.parent / symlink.target(script)
    return script


def collect_links(sources):
    """What each name in the bin links to."""
    links = {}
    for source in sources:
        if not source.exists():
            continue
        for script in [source] if source.is_file() else source.iterdir():
            links[script.name] = link_target(script)
    return links


def install(links, dest):
    for stale in dest.iterdir():
        if stale.name not in links:
            stale.unlink()
    for name, target in links.items():
        fs.link(dest / name, target)


def main():
    primary = fs.dotfiles()
    dest = primary / ".local/bin"
    dest.mkdir(parents=True, exist_ok=True)

    sources = collect_sources(
        primary,
        extra_roots=list(extras.roots().values()),
        hostname=host.name(),
        dest=dest,
    )
    install(collect_links(sources), dest)
    fs.link(primary / ".bin", dest)
