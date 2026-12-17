"""Set up this machine from the dotfiles."""

from bertbox import cli

from dotfiles import errors, extras, fs
from dotfiles.commands import krita, link_bin, syncthing, update
from dotfiles.kde import color_schemes, settings
from dotfiles.macos import packages

COMMAND = cli.command(
    "dotfiles",
    "Set up this machine from the dotfiles",
    commands=[
        cli.command("kde", "Configure KDE Plasma"),
        cli.command("kde-color-schemes", "Generate per-app titlebar colors"),
        cli.command("krita", "Launch krita without splash"),
        cli.command("link-bin", "Link dotfiles scripts into the dotfiles bin"),
        cli.command("macos", "Install expected homebrew packages"),
        cli.command("syncthing", "Write .stignore includes"),
        cli.command(
            "add-extra",
            "Link a repo's monty-dotfiles package, so update runs its updates too",
            parameters=[
                cli.value("name", "What to call the repo, such as private"),
                cli.value("path", "Its monty-dotfiles package"),
            ],
        ),
        cli.command(
            "update",
            "Run every update",
            parameters=[
                cli.option(
                    "skip",
                    "Skip updates whose path matches, e.g. 'private/*'",
                    metavar="PATTERN",
                    repeated=True,
                ),
                cli.flag(
                    "list",
                    "List the path of each update that would run, in order",
                    short="l",
                ),
                cli.flag(
                    "quiet",
                    "Do not name each update that runs or is skipped",
                    short="q",
                ),
                cli.value(
                    "pattern",
                    "Run only updates whose path matches, e.g. 'public/60-*'",
                    required=False,
                ),
                cli.rest("args", "Arguments passed to each matching update"),
            ],
        ),
    ],
)


async def run_update(new):
    """Run one update by itself."""
    match new(fs.dotfiles(), []):
        case errors.UnsupportedUpdate():
            pass
        case run:
            await run()


async def main():
    given = cli.parse(COMMAND)
    arguments = given.arguments
    try:
        match given.command:
            case "kde":
                await run_update(settings.new)
            case "kde-color-schemes":
                await run_update(color_schemes.new)
            case "krita":
                await run_update(krita.new)
            case "link-bin":
                link_bin.main()
            case "macos":
                await run_update(packages.new)
            case "syncthing":
                await run_update(syncthing.new)
            case "add-extra":
                extras.add(arguments.name, arguments.path)
            case "update" if not arguments.list:
                await update.main(
                    skip=arguments.skip,
                    pattern=arguments.pattern,
                    args=arguments.args,
                    quiet=arguments.quiet,
                )
            case "update" if arguments.pattern is None:
                await update.list_steps(arguments.skip)
            case "update":
                raise SystemExit("error: --list takes no PATTERN")
    except OSError as error:
        raise SystemExit(f"error: {error}")
