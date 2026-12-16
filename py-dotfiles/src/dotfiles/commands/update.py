import contextlib
import fnmatch
import importlib
import io
import os
import pathlib
import pkgutil
import socket
import sys

from dotfiles import color, errors, process, update

BREW_GNUBIN = pathlib.Path("/opt/homebrew/opt/coreutils/libexec/gnubin")
PIKVM = "pikvm"
PIKVM_SCRIPTS = ["00-dotfiles", "10-pikvm", "60-tmux", "60-zsh"]
ZSH_OVERRIDE = 'if [ -f ~/.zshenv.local ]; then . ~/.zshenv.local; fi && echo "$HOST_DOTFILES"'


def announce(message):
    print(f"{color.YELLOW}{message}{color.RESET}", flush=True)


async def capture_if_installed(*command, env=None):
    try:
        result = await process.run(*command, env=env, stdout=process.PIPE)
    except FileNotFoundError:
        return None
    return result.stdout.decode().strip()


async def resolve_host():
    name = socket.gethostname()
    override = await capture_if_installed(
        "zsh", "-lic", ZSH_OVERRIDE, env={**os.environ, "HOST_DOTFILES": name}
    )
    if override is not None:
        name = override
    hostnamectl = await capture_if_installed("hostnamectl", "hostname")
    if hostnamectl is not None:
        name = hostnamectl
    if not name:
        raise errors.UserError("cannot determine hostname")
    return name


class Step:
    """One update, named source/update: public/60-zsh for public, private/60-git for an extra."""

    def __init__(self, source, name, repo, function):
        self.source = source
        self.name = name
        self.repo = repo
        self.function = function

    @property
    def path(self):
        return f"{self.source}/{self.name}"

    async def run(self, args):
        await self.function(self.repo, args)

    @classmethod
    def all(cls, host):
        """Every update, in the order `dotfiles update` runs them: public first, then each extra repo by name."""
        steps = [
            cls(source=source, name=name, repo=repo.repo, function=function)
            for source, repo in update.all().items()
            for name, function in sorted(repo.updates.items())
        ]
        if host == PIKVM:
            steps = [step for step in steps if step.name in PIKVM_SCRIPTS]
        return steps


def is_read_only_root():
    with open("/proc/mounts") as mounts:
        for line in mounts:
            fields = line.split()
            if (
                len(fields) > 3
                and fields[1] == "/"
                and "ro" in fields[3].split(",")
            ):
                return True
    return False


@contextlib.asynccontextmanager
async def writable_root():
    if not is_read_only_root():
        yield
        return
    await process.run("rw")
    try:
        yield
    finally:
        await process.run("ro")


def setup_environment(host):
    os.environ["HOST_DOTFILES"] = host
    if BREW_GNUBIN.is_dir():
        os.environ["PATH"] = os.pathsep.join(
            [str(BREW_GNUBIN), os.environ.get("PATH", "")]
        )


class AnnouncedStream:
    def __init__(self, stream, announce_once):
        self.stream = stream
        self.announce_once = announce_once

    def write(self, data):
        if data:
            self.announce_once()
        return self.stream.write(data)

    def writelines(self, lines):
        for line in lines:
            self.write(line)

    @property
    def buffer(self):
        return AnnouncedStream(self.stream.buffer, self.announce_once)

    def __getattr__(self, name):
        return getattr(self.stream, name)


@contextlib.contextmanager
def script_output(key):
    output = sys.stdout
    announced = False

    def announce_once():
        nonlocal announced
        if not announced:
            announced = True
            print(
                f"{color.YELLOW}Running {key} ...{color.RESET}",
                file=output,
                flush=True,
            )

    token = process.BEFORE_RUN.set(announce_once)
    try:
        with (
            contextlib.redirect_stdout(AnnouncedStream(output, announce_once)),
            contextlib.redirect_stderr(
                AnnouncedStream(sys.stderr, announce_once)
            ),
        ):
            try:
                yield
            except errors.UnsupportedUpdate:
                pass
            except BaseException:
                announce_once()
                raise
            else:
                announce_once()
    finally:
        process.BEFORE_RUN.reset(token)


async def run_step(step, args=()):
    with script_output(step.path):
        await step.run(list(args))


async def list_steps(skip):
    """Print the path of each step `dotfiles update` would run, in order."""
    for step in Step.all(await resolve_host()):
        if not any(
            fnmatch.fnmatchcase(step.path, skipped) for skipped in skip
        ):
            print(step.path)


async def main(skip, pattern, script_args):
    if isinstance(sys.stdout, io.TextIOWrapper):
        sys.stdout.reconfigure(line_buffering=True)
    host = await resolve_host()
    setup_environment(host)
    root = writable_root() if host == PIKVM else contextlib.nullcontext()
    async with root:
        steps = Step.all(host)
        if pattern is not None:
            steps = [
                step
                for step in steps
                if fnmatch.fnmatchcase(step.path, pattern)
            ]
            if not steps:
                raise errors.UserError(f"no update step matches {pattern}")
        for step in steps:
            if any(
                fnmatch.fnmatchcase(step.path, skipped) for skipped in skip
            ):
                announce(f"Skipping {step.path}")
                continue
            match pattern, step.path, host:
                case None, "public/00-dotfiles", host if host != PIKVM:
                    await run_step(step, ["--system"])
                case None, _, _:
                    await run_step(step)
                case _:
                    await run_step(step, script_args)
