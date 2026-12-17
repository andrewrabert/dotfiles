"""Say which firmware has updates."""

from bertbox import process

from dotfiles import errors


def new(repo, args):
    if not process.find("fwupdmgr"):
        return errors.UnsupportedUpdate()

    async def run():
        await process.run(
            "sudo", "fwupdmgr", "refresh", "--force", check=False
        )
        # Captured, as fwupdmgr asks whether to upload a report otherwise.
        updates = await process.run(
            "sudo",
            "fwupdmgr",
            "get-updates",
            check=False,
            stdout=process.CAPTURE,
        )
        print(updates.stdout, end="")

    return run
