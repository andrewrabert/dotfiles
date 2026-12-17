"""KDE's configuration files."""

import dataclasses

from bertbox import process


async def kwriteconfig6(file, groups, key, value):
    """Set a key, and have the running programs read it."""
    arguments = ["--file", file]
    for group in groups:
        arguments.extend(["--group", group])
    arguments.extend(["--key", key, "--notify", value])
    await process.run("kwriteconfig6", *arguments)


@dataclasses.dataclass
class Config:
    """The text of a KDE configuration file: the value of each key, by section.

    A nested section such as [Colors:Header][Inactive] is named
    "Colors:Header][Inactive".
    """

    sections: dict[str, dict[str, str]]

    def text(self):
        return "".join(
            f"[{name}]\n"
            + "".join(f"{key}={value}\n" for key, value in keys.items())
            + "\n"
            for name, keys in self.sections.items()
        )


def parse(text):
    sections = {}
    keys = None
    for number, line in enumerate(text.splitlines(), start=1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("[") and line.endswith("]"):
            keys = sections.setdefault(line[1:-1], {})
            continue
        key, separator, value = line.partition("=")
        if keys is None or not separator:
            raise ValueError(f"line {number} is not a section's key: {line}")
        keys[key.strip()] = value.strip()
    return Config(sections)
