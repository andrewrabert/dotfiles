"""Launch krita without its splash screen."""

import pathlib

from bertbox import process

from dotfiles import errors, xdg

WMCLASS = "org.kde.krita"


def desktop_files(directory):
    """Krita's desktop files in a directory."""
    main = directory / f"{WMCLASS}.desktop"
    variants = list(directory.glob(f"{WMCLASS}.*.desktop"))
    return [main, *variants] if main.is_file() else variants


def inject_nosplash(content):
    lines = []
    modified = False
    for line in content.splitlines():
        if line.startswith("Exec=") and "--nosplash" not in line:
            before, found, after = line.partition(f"{WMCLASS} ")
            if not found:
                raise RuntimeError("fail to add --nosplash")
            modified = True
            line = f"{before}{WMCLASS} --nosplash {after}"
        lines.append(line)
    if not modified:
        raise RuntimeError("could not find Exec line")
    return "\n".join(lines)


def new(repo, args):
    sources = []
    if process.find("flatpak"):
        for exports in (
            xdg.data_home() / "flatpak/exports/share/applications",
            pathlib.Path("/var/lib/flatpak/exports/share/applications"),
        ):
            # Without its main desktop file, krita is not installed there.
            if (exports / f"{WMCLASS}.desktop").is_file():
                sources.extend(desktop_files(exports))

    applications = xdg.data_home() / "applications"
    names = {source.name for source in sources}
    stale = [
        installed
        for installed in desktop_files(applications)
        if installed.name not in names
    ]
    if not sources and not stale:
        return errors.UnsupportedUpdate()

    async def run():
        applications.mkdir(parents=True, exist_ok=True)
        changed = 0
        for source in sources:
            content = inject_nosplash(source.read_text())
            target = applications / source.name
            if target.is_file() and target.read_text() == content:
                continue
            target.write_text(content)
            changed += 1
        for installed in stale:
            installed.unlink()
            changed += 1
        if changed:
            print(f"updated {changed} krita desktop files")
            await xdg.update_desktop_database()

    return run
