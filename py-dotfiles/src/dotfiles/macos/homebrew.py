import dataclasses
import json

from dotfiles import process


@dataclasses.dataclass(frozen=True)
class Formula:
    full_name: str


@dataclasses.dataclass(frozen=True)
class Cask:
    full_token: str


@dataclasses.dataclass(frozen=True)
class Info:
    formulae: list[Formula]
    casks: list[Cask]

    @classmethod
    def from_json(cls, data: str | bytes) -> "Info":
        raw = json.loads(data)
        return cls(
            formulae=[
                Formula(full_name=f["full_name"]) for f in raw["formulae"]
            ],
            casks=[Cask(full_token=c["full_token"]) for c in raw["casks"]],
        )


class Homebrew:
    @staticmethod
    async def get_installed():
        result = await process.run(
            "brew", "info", "--json=v2", "--installed", stdout=process.PIPE
        )
        info = Info.from_json(result.stdout)
        installed = set()
        names = [f.full_name for f in info.formulae]
        names.extend(c.full_token for c in info.casks)
        for name in names:
            if name in installed:
                raise RuntimeError(f"duplicate full_name {name}")
            installed.add(name)
        return installed

    @staticmethod
    async def install(packages):
        await process.run("brew", "install", "--no-ask", "--", *packages)
