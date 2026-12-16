"""Bake the dotfiles checkout a wheel is built from into dotfiles._source."""

import pathlib
import tempfile

from hatchling.builders.hooks.plugin import interface


class CustomBuildHook(interface.BuildHookInterface):
    def initialize(self, version, build_data):
        if self.target_name != "wheel" or version == "editable":
            return
        checkout = pathlib.Path(self.root).resolve().parent
        if not (checkout / ".git").exists():
            raise RuntimeError(
                f"{checkout} is not a dotfiles checkout; build the wheel from the repository, not from an sdist"
            )
        self.baked = pathlib.Path(tempfile.mkdtemp()) / "_source.py"
        self.baked.write_text(
            f"import pathlib\n\nDOTFILES = pathlib.Path({str(checkout)!r})\n"
        )
        build_data["force_include"][str(self.baked)] = "dotfiles/_source.py"

    def finalize(self, version, build_data, artifact_path):
        if hasattr(self, "baked"):
            self.baked.unlink()
            self.baked.parent.rmdir()
