"""Update the pi coding agent."""

import shutil

from bertbox import cli

from dotfiles import errors, process

COMMAND = cli.command(
    "60-pi",
    "Update the pi coding agent",
    parameters=[
        cli.flag("force", "Install/update pi coding agent with npm", short="f")
    ],
)


def new(repo, args):
    args = cli.parse(COMMAND, args)
    if not args.force and not shutil.which("pi"):
        return errors.UnsupportedUpdate()

    async def run():
        if args.force:
            print("Updating pi coding agent...")
            await process.run(
                "npm",
                "install",
                "-g",
                "--ignore-scripts",
                "@earendil-works/pi-coding-agent",
            )
        if shutil.which("pi"):
            await process.run("pi", "update", "--self", check=False)
            await process.run("pi", "update", "--extensions")
            await process.run("pi", "update", "--models")

    return run
