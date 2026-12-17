"""Have each synced folder ignore what the ignore file synced inside it says."""

from bertbox import user

from dotfiles import errors

STIGNORE_INCLUDE = {
    "syncthing/default": ".syncthing/ignore_default_folder.txt",
    "storage/shared": "syncthing/default/.syncthing/ignore_android.txt",
}


def new(repo, args):
    synced = {
        user.home() / folder / ".stignore": f"#include {include}\n"
        for folder, include in STIGNORE_INCLUDE.items()
        if (user.home() / folder / ".stfolder").is_dir()
    }
    if not synced:
        return errors.UnsupportedUpdate()

    async def run():
        for stignore, contents in synced.items():
            if not stignore.is_file() or stignore.read_text() != contents:
                print("Writing", stignore)
                stignore.write_text(contents)

    return run
