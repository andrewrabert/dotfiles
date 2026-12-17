"""Bring each dotfiles repo up to date with its remote, and the system files with the repos."""

import os
import pathlib

from bertbox import cli, process

from dotfiles import color, extras, fs, sudo
from dotfiles.commands import link_bin

COMMAND = cli.command(
    "00-dotfiles",
    "Update the dotfiles repos",
    parameters=[
        cli.flag("as_root", "Only install system files"),
        cli.flag("no_pull", "Leave the repos as they are"),
        cli.flag("no_push", "Disable git push"),
        cli.option(
            "repo",
            "Only update this repo: DOTFILES, or an extra such as private",
            metavar="NAME",
        ),
        cli.flag("system", "Also install system files"),
        cli.flag(
            "verbose",
            "Also name the system files that are up to date",
            short="v",
        ),
    ],
)


def install_system_files(path, tag, verbose):
    """Copy the files of non-user/TAG to where they are on the system."""
    root = path / "non-user" / tag
    for source in root.rglob("*"):
        if source.is_symlink() or not source.is_file():
            continue
        target = pathlib.Path(str(source).removeprefix(str(root)))
        if target.is_symlink():
            print(
                f"{color.BLUE}Warning: {target} is a symlink but source is not, "
                f"skipping{color.RESET}"
            )
        elif not fs.is_same(source, target):
            fs.install(source, target)
        elif verbose:
            print("Found", tag, target)


def new(repo, args):
    given = cli.parse(COMMAND, args)
    host = os.environ.get("HOST_DOTFILES")
    if not host:
        raise SystemExit("error: HOST_DOTFILES is not set")

    repos = {"DOTFILES": repo, **extras.roots()}
    if given.repo is not None:
        if given.repo not in repos:
            raise SystemExit(f"error: no dotfiles repo is named {given.repo}")
        repos = {given.repo: repos[given.repo]}

    async def run_as_root():
        tags = [host, "_archlinux"] if process.find("pacman") else [host]
        for path in repos.values():
            for tag in tags:
                install_system_files(path, tag=tag, verbose=given.verbose)

    async def run():
        origin = await process.run(
            "git",
            "-C",
            repo,
            "remote",
            "get-url",
            "origin",
            stdout=process.CAPTURE,
        )
        push = not given.no_push and not origin.stdout.startswith("https://")

        if not process.find("git-auto-update"):
            link_bin.main()

        no_push = [] if push else ["--no-push"]
        verbose = ["--verbose"] if given.verbose else []
        for name, path in repos.items():
            print(f"{color.MAGENTA}Updating {name} ({path})...{color.RESET}")
            if not given.no_pull:
                await process.run("git", "auto-update", *no_push, path)

            if given.system:
                print(
                    f"{color.MAGENTA}Updating non-user files {name} ({path})...{color.RESET}"
                )
                if process.find("sudo"):
                    await sudo.run_update(
                        "public/00-dotfiles",
                        "--as-root",
                        "--repo",
                        name,
                        *verbose,
                    )

        link_bin.main()

    return run_as_root if given.as_root else run
