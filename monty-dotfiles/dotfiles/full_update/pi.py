"""Update the pi coding agent."""

from bertbox import cli, process

from dotfiles import errors

COMMAND = cli.command(
    "60-pi",
    "Update the pi coding agent",
    parameters=[
        cli.flag("force", "Install/update pi coding agent with npm", short="f")
    ],
)


def new(repo, args):
    given = cli.parse(COMMAND, args)
    if not given.force and not process.find("pi"):
        return errors.UnsupportedUpdate()

    async def run():
        if given.force:
            print("Updating pi coding agent...")
            await process.run(
                "npm",
                "install",
                "-g",
                "--ignore-scripts",
                "@earendil-works/pi-coding-agent",
            )
        if process.find("pi"):
            await process.run("pi", "update", "--self", check=False)
            await process.run("pi", "update", "--extensions")
            await process.run("pi", "update", "--models")

    return run
