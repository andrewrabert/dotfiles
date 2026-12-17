"""Run every update: the public repo's, then those of each extra repo."""

import fnmatch
import os
import pathlib
import shutil
import socket

from bertbox import env

from dotfiles import color, core, errors, extras, fs, process

BREW_GNUBIN = pathlib.Path("/opt/homebrew/opt/coreutils/libexec/gnubin")
PIKVM = "pikvm"
PIKVM_SCRIPTS = ["00-dotfiles", "10-pikvm", "60-tmux", "60-zsh"]
ZSH_OVERRIDE = 'if [ -f ~/.zshenv.local ]; then . ~/.zshenv.local; fi && echo "$HOST_DOTFILES"'


def announce(message):
    print(f"{color.YELLOW}{message}{color.RESET}")


async def resolve_host():
    name = socket.gethostname()
    if shutil.which("zsh"):
        result = await process.run(
            "zsh",
            "-lic",
            ZSH_OVERRIDE,
            env={**os.environ, "HOST_DOTFILES": name},
            stdout=process.PIPE,
        )
        name = result.stdout.decode().strip()
    if shutil.which("hostnamectl"):
        result = await process.run(
            "hostnamectl", "hostname", stdout=process.PIPE
        )
        name = result.stdout.decode().strip()
    if not name:
        raise SystemExit("error: cannot determine hostname")
    return name


def setup_environment(host):
    env.set("HOST_DOTFILES", host)
    if BREW_GNUBIN.is_dir():
        env.set("PATH", f"{BREW_GNUBIN}:{os.environ.get('PATH', '')}")


class Step:
    """One update, whose path is source/name: public/60-zsh for public, private/60-git for an extra."""

    def __init__(self, source, name, repo, new):
        self.path = f"{source}/{name}"
        self.name = name
        self.repo = repo
        self.new = new

    async def run(self, args, quiet):
        match self.new(self.repo, args):
            case errors.UnsupportedUpdate():
                pass
            case run:
                if not quiet:
                    announce(f"Running {self.path} ...")
                await run()


def all_steps(host):
    """Every update, in the order they run: public first, then each extra repo by name."""
    repos = [("public", fs.dotfiles(), core.updates())]
    for source, root in extras.roots().items():
        repos.append((source, root, extras.updates(source, root)))
    return [
        Step(source=source, name=name, repo=repo, new=updates[name])
        for source, repo, updates in repos
        for name in sorted(updates)
        if host != PIKVM or name in PIKVM_SCRIPTS
    ]


async def run_steps(steps, host, skip, pattern, args, quiet):
    for step in steps:
        if any(fnmatch.fnmatchcase(step.path, skipped) for skipped in skip):
            if not quiet:
                announce(f"Skipping {step.path}")
        elif pattern is not None:
            await step.run(args, quiet)
        elif step.path == "public/00-dotfiles" and host != PIKVM:
            await step.run(["--system"], quiet)
        else:
            await step.run([], quiet)


def is_read_only_root():
    for line in pathlib.Path("/proc/mounts").read_text().splitlines():
        _, mount_point, _, options, *_ = line.split()
        if mount_point == "/" and "ro" in options.split(","):
            return True
    return False


async def list_steps(skip):
    """Print the path of each update that would run, in order."""
    for step in all_steps(await resolve_host()):
        if not any(
            fnmatch.fnmatchcase(step.path, skipped) for skipped in skip
        ):
            print(step.path)


async def main(skip, pattern, args, quiet):
    host = await resolve_host()
    setup_environment(host)
    steps = all_steps(host)
    if pattern is not None:
        steps = [
            step for step in steps if fnmatch.fnmatchcase(step.path, pattern)
        ]
        if not steps:
            raise SystemExit(f"error: no update step matches {pattern}")
    writable = host == PIKVM and is_read_only_root()
    if writable:
        await process.run("rw")
    try:
        await run_steps(
            steps,
            host=host,
            skip=skip,
            pattern=pattern,
            args=args,
            quiet=quiet,
        )
    finally:
        if writable:
            await process.run("ro")
