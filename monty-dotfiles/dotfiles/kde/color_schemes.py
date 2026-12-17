"""Give the titlebars of some applications the colors of their windows.

Each gets a KDE color scheme per mode, and a KWin rule that applies the one for
the current mode.
"""

import dataclasses
import pathlib
import re

from bertbox import files, process

from dotfiles import errors, xdg
from dotfiles.kde import kconfig

# #fcfcfc, dimmed to 40%.
DARK_INACTIVE = "#646464"


@dataclasses.dataclass
class Window:
    description: str
    wmclass: str
    wmclasscomplete: bool = False


@dataclasses.dataclass
class Header:
    background: str
    foreground: str | None = None


@dataclasses.dataclass
class Scheme:
    active: Header
    inactive: Header


@dataclasses.dataclass
class Titlebar:
    """The windows of an application, and a scheme for each mode it changes."""

    name: str
    windows: list[Window]
    schemes: dict[str, Scheme]

    def scheme_name(self, mode):
        return f"Titlebar - {self.name} ({mode})"


WHITE = Scheme(active=Header("#ffffff"), inactive=Header("#ffffff"))
TERMINAL = {
    "Dark": Scheme(
        active=Header("#181818", "#7e7e7e"),
        inactive=Header("#181818", "#7e7e7e"),
    ),
    "Light": WHITE,
}

TITLEBARS = [
    Titlebar(
        name="Element",
        windows=[
            Window("Element", "element"),
            Window("Element", "im.riot.Riot"),
        ],
        schemes={
            "Dark": Scheme(
                active=Header("#181a1d"),
                inactive=Header("#181a1d", DARK_INACTIVE),
            ),
            "Light": WHITE,
        },
    ),
    Titlebar(
        name="Terminal",
        windows=[
            Window("ghostty", "ghostty"),
            Window("tmux-scratchpad", "dotfiles.andrewrabert.tmux-scratchpad"),
        ],
        schemes=TERMINAL,
    ),
    Titlebar(
        name="Ghostty",
        windows=[
            Window(
                "com.mitchellh.ghostty",
                "ghostty com.mitchellh.ghostty",
                wmclasscomplete=True,
            ),
        ],
        schemes=TERMINAL,
    ),
    Titlebar(
        name="Obsidian",
        windows=[Window("Obsidian", "obsidian")],
        schemes={
            "Dark": Scheme(
                active=Header("#393939"),
                inactive=Header("#2a2a2a", DARK_INACTIVE),
            ),
        },
    ),
    Titlebar(
        name="Signal",
        windows=[
            Window("Signal", "signal"),
            Window("Signal", "org.signal.Signal"),
        ],
        schemes={
            "Dark": Scheme(
                active=Header("#191919"),
                inactive=Header("#191919", DARK_INACTIVE),
            ),
        },
    ),
    Titlebar(
        name="Lemonade",
        windows=[Window("Lemonade App", "chrome-localhost__lemonade-Default")],
        schemes={
            "Dark": Scheme(
                active=Header("#000000"),
                inactive=Header("#000000", DARK_INACTIVE),
            ),
        },
    ),
    Titlebar(
        name="Firefox",
        windows=[Window("Mozilla Firefox", "firefox")],
        schemes={
            "Dark": Scheme(
                active=Header("#2e2e32"),
                inactive=Header("#222226", DARK_INACTIVE),
            ),
        },
    ),
]


def kde_color(color):
    """#181a1d as KDE writes it: 24,26,29."""
    return ",".join(
        str(int(color[start : start + 2], 16)) for start in (1, 3, 5)
    )


def color_scheme(titlebar, mode):
    """Breeze, with the titlebar's colors in its header."""
    breeze = pathlib.Path(f"/usr/share/color-schemes/Breeze{mode}.colors")
    config = kconfig.parse(breeze.read_text())
    scheme = titlebar.schemes[mode]
    for section, header in (
        ("Colors:Header", scheme.active),
        ("Colors:Header][Inactive", scheme.inactive),
    ):
        keys = config.sections.setdefault(section, {})
        keys["BackgroundNormal"] = kde_color(header.background)
        if header.foreground:
            keys["ForegroundNormal"] = kde_color(header.foreground)
    # Last in the file.
    config.sections.pop("General", None)
    config.sections["General"] = {
        "ColorScheme": f"Application{titlebar.name}",
        "Name": f"Application - {titlebar.name}",
    }
    return config.text()


def sync(path, text):
    """Write the text unless the file has it, giving whether it had to change."""
    if path.exists() and path.read_text() == text:
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    files.write_atomic(path, text)
    return True


async def current_mode():
    """Dark, unless the desktop says otherwise."""
    if not process.find("dbus-send"):
        return "Dark"
    reply = await process.run(
        "dbus-send",
        "--session",
        "--print-reply",
        "--dest=org.freedesktop.portal.Desktop",
        "/org/freedesktop/portal/desktop",
        "org.freedesktop.portal.Settings.Read",
        "string:org.freedesktop.appearance",
        "string:color-scheme",
        check=False,
        stdout=process.CAPTURE,
        stderr=process.DISCARD,
    )
    preference = re.search(r"uint32 (\d+)", reply.stdout)
    if preference and preference.group(1) != "1":
        return "Light"
    return "Dark"


def set_rules(config, titlebar, mode):
    """Point the rules of a titlebar's windows at its color scheme, giving their names."""
    names = []
    for window in titlebar.windows:
        rule = {
            "Description": f"Application settings for {window.description}",
            "decocolor": titlebar.scheme_name(mode),
            "decocolorrule": "2",
            "wmclass": window.wmclass,
            "wmclassmatch": "1",
        }
        if window.wmclasscomplete:
            rule["wmclasscomplete"] = "true"

        existing = [
            name
            for name, keys in config.sections.items()
            if name != "General" and keys.get("wmclass") == window.wmclass
        ]
        if not existing:
            random = pathlib.Path("/proc/sys/kernel/random/uuid")
            name = random.read_text().strip()
            config.sections[name] = rule
        else:
            name = existing[0]
            keys = config.sections[name]
            if set(keys) == set(rule):
                keys.update(rule)
            else:
                print(
                    f"Warning: Rule for {window.wmclass} has different keys. Skipping update."
                )
                print(f"  Existing keys: {sorted(keys)}")
                print(f"  New keys: {sorted(rule)}")
        names.append(name)

    other_mode = "Light" if mode == "Dark" else "Dark"
    if other_mode in titlebar.schemes:
        outdated = titlebar.scheme_name(other_mode)
        for name, keys in list(config.sections.items()):
            if name != "General" and keys.get("decocolor") == outdated:
                config.sections.pop(name)
    return names


def rules(text, mode):
    """KWin's rules with those of the titlebars, and the names of the latter."""
    config = kconfig.parse(text)
    general = config.sections.setdefault("General", {})
    managed = [
        name
        for titlebar in TITLEBARS
        if mode in titlebar.schemes
        for name in set_rules(config, titlebar=titlebar, mode=mode)
    ]
    listed = [name.strip() for name in general.get("rules", "").split(",")]
    names = [
        name
        for name in dict.fromkeys([*listed, *managed])
        if name in config.sections
    ]
    general["rules"] = ",".join(names)
    general["count"] = str(len(names))
    return config.text(), managed


async def sync_color_schemes(repo):
    directory = xdg.data_home() / "color-schemes"
    directory.mkdir(parents=True, exist_ok=True)

    wanted = {
        f"{titlebar.scheme_name(mode)}.colors": color_scheme(titlebar, mode)
        for titlebar in TITLEBARS
        for mode in titlebar.schemes
    }
    for source in (repo / "kde/color-schemes").glob("Dotfiles - *.colors"):
        wanted[source.name] = source.read_text()

    changed = False
    for name, text in wanted.items():
        changed |= sync(directory / name, text)
    for pattern in ("Titlebar - *.colors", "Dotfiles - *.colors"):
        for installed in directory.glob(pattern):
            if installed.name not in wanted:
                installed.unlink()
                print(f"Removed {installed}")
                changed = True
    if changed:
        await process.run(
            "dbus-send",
            "--type=signal",
            "/KGlobalSettings",
            "org.kde.KGlobalSettings.notifyChange",
            "int32:2",
            "int32:0",
            check=False,
        )


async def sync_rules():
    path = xdg.config_home() / "kwinrulesrc"
    before = path.read_text() if path.exists() else ""
    text, managed = rules(before, await current_mode())
    if sync(path, text):
        await process.run(
            "kwriteconfig6",
            "--notify",
            "--file",
            "kwinrulesrc",
            "--group",
            "General",
            "--key",
            "count",
            str(len(managed)),
            check=False,
        )
    await process.run(
        "dbus-send",
        "--type=method_call",
        "--dest=org.kde.KWin",
        "/KWin",
        "org.kde.KWin.reconfigure",
        check=False,
    )


def new(repo, args):
    if not process.find("plasmashell"):
        return errors.UnsupportedUpdate()

    async def run():
        await sync_color_schemes(repo)
        await sync_rules()

    return run
