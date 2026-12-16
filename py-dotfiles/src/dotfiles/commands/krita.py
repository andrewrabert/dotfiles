import pathlib
import shutil

from dotfiles import errors, xdg

FLATPAK_EXPORTS = [
    xdg.data_home() / "flatpak/exports/share/applications",
    pathlib.Path("/var/lib/flatpak/exports/share/applications"),
]
USER_APPS = xdg.data_home() / "applications"
WMCLASS = "org.kde.krita"


def inject_nosplash(content):
    lines = []
    modified = False
    for line in content.splitlines():
        if line.startswith("Exec=") and "--nosplash" not in line:
            newline = line.replace(f"{WMCLASS} ", f"{WMCLASS} --nosplash ", 1)
            if newline == line:
                raise RuntimeError("fail to add --nosplash")
            else:
                modified = True
                line = newline
        lines.append(line)
    if not modified:
        raise RuntimeError("could not find Exec line")
    return "\n".join(lines)


async def main(repo, args):
    sources = []
    if shutil.which("flatpak"):
        for exports in FLATPAK_EXPORTS:
            main_desktop = exports / f"{WMCLASS}.desktop"
            if not main_desktop.is_file():
                continue
            sources.extend(
                [main_desktop, *exports.glob(f"{WMCLASS}.*.desktop")]
            )

    changed = 0

    if sources:
        USER_APPS.mkdir(parents=True, exist_ok=True)
        for src in sources:
            new_content = inject_nosplash(src.read_text())
            dst = USER_APPS / src.name
            try:
                if dst.read_text() == new_content:
                    continue
            except FileNotFoundError:
                pass
            dst.write_text(new_content)
            changed += 1

    if USER_APPS.is_dir():
        source_names = {src.name for src in sources}
        for dst in [
            USER_APPS / f"{WMCLASS}.desktop",
            *USER_APPS.glob(f"{WMCLASS}.*.desktop"),
        ]:
            if dst.name not in source_names:
                try:
                    dst.unlink()
                    changed += 1
                except FileNotFoundError:
                    pass

    if not sources and not changed:
        raise errors.UnsupportedUpdate()

    if changed:
        print(f"updated {changed} krita desktop files")
        await xdg.update_desktop_database()
