import contextlib
import fnmatch
import importlib
import io
import os
import pathlib
import pkgutil
import socket
import sys

from dotfiles import errors, plugins, process

YELLOW = "\033[1;33m"
RESET_COLOR = "\033[0m"
BREW_GNUBIN = pathlib.Path("/opt/homebrew/opt/coreutils/libexec/gnubin")
DOTFILES_SCRIPT = "00-dotfiles"
PIKVM = "pikvm"
PIKVM_SCRIPTS = ["00-dotfiles", "10-pikvm", "60-tmux", "60-zsh"]
ZSH_OVERRIDE = 'if [ -f ~/.zshenv.local ]; then . ~/.zshenv.local; fi && echo "$HOST_DOTFILES"'
SCRIPTS = {
    "00-dotfiles": "dotfiles.full_update.dotfiles:main",
    "10-arch-linux": "dotfiles.arch_linux:main",
    "10-fedora-kinoite": "dotfiles.full_update.fedora_kinoite:main",
    "10-macos": "dotfiles.macos:main",
    "10-pikvm": "dotfiles.full_update.pikvm:main",
    "10-termux": "dotfiles.full_update.termux:main",
    "20-flatpak": "dotfiles.full_update.flatpak:main",
    "30-nvm": "dotfiles.full_update.nvm:main",
    "30-rust": "dotfiles.full_update.rust:main",
    "35-uv": "dotfiles.full_update.uv:main",
    "40-jpegli": "dotfiles.full_update.jpegli:main",
    "50-podman": "dotfiles.full_update.podman:main",
    "60-base16-shell": "dotfiles.full_update.base16_shell:main",
    "60-dosbox": "dotfiles.full_update.dosbox:main",
    "60-fontconfig": "dotfiles.full_update.fontconfig:main",
    "60-fwupd": "dotfiles.full_update.fwupd:main",
    "60-ghostty": "dotfiles.full_update.ghostty:main",
    "60-git-sync": "dotfiles.full_update.git_sync:main",
    "60-kde": "dotfiles.kde.settings:main",
    "60-krita": "dotfiles.commands.krita:main",
    "60-mpv": "dotfiles.full_update.mpv:main",
    "60-neovim": "dotfiles.full_update.neovim:main",
    "60-networkmanager": "dotfiles.full_update.networkmanager:main",
    "60-pi": "dotfiles.full_update.pi:main",
    "60-pipewire": "dotfiles.full_update.pipewire:main",
    "60-remove-broken-symlinks": "dotfiles.full_update.remove_broken_symlinks:main",
    "60-tmux": "dotfiles.full_update.tmux:main",
    "60-update-mime-database": "dotfiles.full_update.update_mime_database:main",
    "60-yazi": "dotfiles.full_update.yazi:main",
    "60-zsh": "dotfiles.full_update.zsh:main",
    "65-kde-color-schemes": "dotfiles.kde.color_schemes:main",
    "70-ruff-config": "dotfiles.full_update.ruff_config:main",
    "99-arch-linux": "dotfiles.arch_linux:main_99",
    "99-host-bedroom-tv": "dotfiles.full_update.host_bedroom_tv:main",
    "99-host-sol": "dotfiles.full_update.host_sol:main",
    "99-host-termux": "dotfiles.full_update.host_termux:main",
    "99-macos": "dotfiles.macos.packages:main",
    "99-syncthing": "dotfiles.commands.syncthing:main",
}


def announce(message):
    print(f"{YELLOW}{message}{RESET_COLOR}", flush=True)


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
    """One update step, named plugin/step: dotfiles/60-zsh for SCRIPTS, private/60-git for a plugin."""

    def __init__(self, plugin, name, run):
        self.plugin = plugin
        self.name = name
        self.run = run

    @property
    def path(self):
        return f"{self.plugin}/{self.name}"

    @classmethod
    def builtin(cls, name):
        async def run(args):
            module, function = SCRIPTS[name].split(":")
            await getattr(importlib.import_module(module), function)(args)

        return cls(plugin="dotfiles", name=name, run=run)

    @classmethod
    def all(cls, host):
        """Every step, in the order `dotfiles update` runs them: SCRIPTS first, then each plugin's STEPS."""
        steps = [
            cls.builtin(name)
            for name in sorted(
                SCRIPTS, key=lambda name: (name != DOTFILES_SCRIPT, name)
            )
        ]
        for plugin in sorted(
            pkgutil.iter_modules(plugins.__path__),
            key=lambda plugin: plugin.name,
        ):
            package = importlib.import_module(
                f"{plugins.__name__}.{plugin.name}"
            )
            steps.extend(
                cls(plugin=plugin.name, name=name, run=run)
                for name, run in sorted(package.STEPS.items())
            )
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
                f"{YELLOW}Running {key} ...{RESET_COLOR}",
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
                case None, "dotfiles/00-dotfiles", host if host != PIKVM:
                    await run_step(step, ["--system"])
                case None, _, _:
                    await run_step(step)
                case _:
                    await run_step(step, script_args)
