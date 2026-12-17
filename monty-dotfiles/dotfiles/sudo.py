"""Root, for the updates that change its files."""

from bertbox import process


async def run_update(update, *args):
    """Have root run an update of this script, as part of the one that runs."""
    await process.run(
        "sudo",
        "--preserve-env=HOST_DOTFILES",
        *process.this_script(),
        "update",
        "--quiet",
        update,
        *args,
    )
