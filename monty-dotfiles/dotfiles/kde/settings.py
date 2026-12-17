"""Configure KDE Plasma."""

import dataclasses
import shutil

from dotfiles import errors, fs, host, process, xdg
from dotfiles.kde import kconfig

SETTINGS = {
    "kwinrc": {
        "org.kde.kdecoration2": {
            "ButtonsOnLeft": "FS",
            "ShowToolTips": "false",
        },
        "Plugins": {
            "dialogparentEnabled": "false",
        },
    },
    "kdesurc": {
        "super-user-command": {
            "super-user-command": "sudo",
        }
    },
    "kuriikwsfilterrc": {
        "General": {
            "DefaultWebShortcut": "google",
            "EnableWebShortcuts": "true",
            "KeywordDelimiter": ":",
            "PreferredWebShortcuts": "google,youtube,wikit,yahoo,wikipedia",
            "UsePreferredWebShortcutsOnly": "false",
        }
    },
    "dolphinrc": {
        "KDE": {
            "AnimationDurationFactor": "0",
        },
        "MainWindow": {
            "MenuBar": "Disabled",
        },
        "General": {
            "OpenNewTabAfterLastTab": "true",
            "ShowFullPath": "true",
        },
    },
    "kglobalshortcutsrc": {
        "kwin": {
            "Window Above Other Windows": "Meta+A,,Keep Window Above Others",
            "Window Fullscreen": "Meta+Shift+F,,Make Window Fullscreen",
            "Window Maximize": "Meta+PgUp\tMeta+F,Meta+PgUp,Maximize Window",
            "Window Move Center": "Meta+C,,Move Window to the Center",
        },
        "plasmashell": {
            "activate application launcher": "Alt+F1,Meta\tAlt+F1,Activate Application Launcher",
        },
        "services/org.kde.krunner.desktop": {
            "_launch": "Search\tAlt+F2\tMeta+Space",
        },
    },
}


@dataclasses.dataclass
class GlobalShortcut:
    """A program that a key starts."""

    name: str
    exec: str
    shortcut: str

    def desktop_id(self):
        return self.exec.split()[0].split("/")[-1]

    def desktop_entry(self):
        return f"""[Desktop Entry]
Exec={self.exec}
Name={self.name}
NoDisplay=true
StartupNotify=false
Type=Application
X-KDE-GlobalAccel-CommandShortcut=true
"""


def global_shortcuts(hostname, dotfiles):
    match hostname:
        case "lounge-htpc":
            return [
                GlobalShortcut(
                    name="Lounge HTPC Brightness Max",
                    exec="lounge-htpc-brightness-max.sh",
                    shortcut="Back",
                ),
                GlobalShortcut(
                    name="Lounge HTPC Brightness Min",
                    exec="lounge-htpc-brightness-min.sh",
                    shortcut="Home Page",
                ),
                GlobalShortcut(
                    name="Lounge HTPC Power Toggle",
                    exec="lounge-htpc-power-toggle.sh",
                    shortcut="Menu",
                ),
                GlobalShortcut(
                    name="Lounge HTPC Volume Down",
                    exec="lounge-htpc-volume-down.sh",
                    shortcut="Volume Down",
                ),
                GlobalShortcut(
                    name="Lounge HTPC Volume Mute Toggle",
                    exec="lounge-htpc-volume-mute-toggle.sh",
                    shortcut="Volume Mute",
                ),
                GlobalShortcut(
                    name="Lounge HTPC Volume Up",
                    exec="lounge-htpc-volume-up.sh",
                    shortcut="Volume Up",
                ),
            ]
        case "mars" | "phobos":
            return [
                GlobalShortcut(
                    name="Center and scale the focused window",
                    exec=str(dotfiles / "kde" / "kde-center-scaled"),
                    shortcut="Meta+Shift+C",
                ),
                GlobalShortcut(
                    name="Toggle tmux-scratchpad",
                    exec=str(dotfiles / "kde" / "kde-toggle-tmux-scratchpad"),
                    shortcut="Meta+Return",
                ),
                GlobalShortcut(
                    name="Toggle Obsidian",
                    exec=str(dotfiles / "kde" / "kde-toggle-obsidian"),
                    shortcut="Meta+n",
                ),
            ]
        case _:
            return []


def desktop_files(shortcuts):
    """Each shortcut by the name of its desktop file: after its program, and numbered if others run the same."""
    ids = [shortcut.desktop_id() for shortcut in shortcuts]
    named = {}
    for index, shortcut in enumerate(shortcuts):
        desktop_id = ids[index]
        if ids.count(desktop_id) > 1:
            desktop_id = f"{desktop_id}-{ids[: index + 1].count(desktop_id)}"
        named[f"net.local.dotfiles.{desktop_id}.desktop"] = shortcut
    return named


async def warn_if_logout_needed():
    pid_file = xdg.runtime_dir() / "kde-shortcuts-kwin-pid"

    current_pid = ""
    if shutil.which("pgrep"):
        result = await process.run(
            "pgrep", "-x", "kwin_wayland", check=False, stdout=process.PIPE
        )
        current_pid = result.stdout.decode().strip()
    stored_pid = pid_file.read_text().strip() if pid_file.exists() else ""

    if not current_pid:
        return
    if current_pid != stored_pid:
        pid_file.write_text(current_pid)
    if not stored_pid or current_pid == stored_pid:
        print("WARNING: Logout required to load updated shortcuts.")


async def configure_shortcuts(shortcuts):
    applications = xdg.data_home() / "applications"
    applications.mkdir(parents=True, exist_ok=True)
    wanted = desktop_files(shortcuts)
    for name, shortcut in wanted.items():
        (applications / name).write_text(shortcut.desktop_entry())
    for name, shortcut in wanted.items():
        await kconfig.kwriteconfig6(
            file="kglobalshortcutsrc",
            groups=["services", name],
            key="_launch",
            value=shortcut.shortcut,
        )

    await warn_if_logout_needed()

    for installed in applications.glob("net.local.dotfiles.*.desktop"):
        if installed.name not in wanted:
            installed.unlink()


def new(repo, args):
    if not shutil.which("plasmashell"):
        return errors.UnsupportedUpdate()

    async def run():
        hostname = host.name()
        source = repo / "kde/applications_host" / hostname
        target = xdg.data_home() / "applications/dotfiles-localhost"
        if source.exists():
            fs.mirror(source, target)
        else:
            fs.delete(target)
        await xdg.update_desktop_database()

        for file, sections in SETTINGS.items():
            for section, keys in sections.items():
                for key, value in keys.items():
                    await kconfig.kwriteconfig6(
                        file=file,
                        groups=section.split("/"),
                        key=key,
                        value=value,
                    )
        await configure_shortcuts(global_shortcuts(hostname, repo))

    return run
