"""Build cjpegli from source."""

import multiprocessing
import os
import platform

from bertbox import user

from dotfiles import errors, fs, process

REPO_URL = "https://github.com/google/jpegli.git"
BREW_DEPS = ["giflib", "jpeg-turbo", "libpng", "openexr", "zlib"]
PREFIX_DEPS = ["giflib", "jpeg-turbo", "libpng", "zlib"]


async def remote_commit(install_dir):
    """The newest commit, or "" if the remote cannot tell."""
    result = await process.run(
        "git",
        "-C",
        install_dir,
        "ls-remote",
        "origin",
        "main",
        check=False,
        stdout=process.PIPE,
    )
    return result.stdout.decode().partition("\t")[0]


async def clone(install_dir):
    print("Cloning jpegli...")
    await process.run(
        "git",
        "clone",
        "--depth",
        "1",
        "--recurse-submodules",
        "--shallow-submodules",
        REPO_URL,
        install_dir,
    )


async def pull(install_dir):
    print("Updating jpegli...")
    git = ["git", "-C", install_dir]
    await process.run(*git, "fetch", "--depth", "1", "origin", "main")
    await process.run(*git, "reset", "--hard", "origin/main")
    await process.run(
        *git,
        "submodule",
        "update",
        "--init",
        "--recursive",
        "--depth",
        "1",
        "--force",
    )


async def build(install_dir, build_dir):
    await process.run("brew", "install", "--no-ask", *BREW_DEPS)
    prefixes = []
    for dependency in PREFIX_DEPS:
        result = await process.run(
            "brew", "--prefix", dependency, stdout=process.PIPE
        )
        prefixes.append(result.stdout.decode().strip())
    env = {**os.environ, "CMAKE_PREFIX_PATH": ":".join(prefixes)}

    fs.delete(build_dir)
    build_dir.mkdir(parents=True, exist_ok=True)
    await process.run(
        "cmake",
        "-S",
        install_dir,
        "-B",
        build_dir,
        "-DCMAKE_BUILD_TYPE=Release",
        "-DBUILD_TESTING=OFF",
        env=env,
    )
    jobs = str(multiprocessing.cpu_count())
    await process.run("cmake", "--build", build_dir, "-j", jobs, env=env)


def new(repo, args):
    if platform.system() != "Darwin":
        return errors.UnsupportedUpdate()

    async def run():
        install_dir = user.home() / ".local/share/jpegli"
        build_dir = install_dir / "build"
        built_commit_file = build_dir / ".built-commit"

        if (install_dir / ".git").is_dir():
            remote = await remote_commit(install_dir)
            if (
                built_commit_file.is_file()
                and built_commit_file.read_text().strip() == remote
            ):
                print(f"jpegli: already up to date ({remote})")
                return
            await pull(install_dir)
        else:
            await clone(install_dir)

        result = await process.run(
            "git",
            "-C",
            install_dir,
            "rev-parse",
            "HEAD",
            stdout=process.PIPE,
        )
        commit = result.stdout.decode().strip()
        print(f"Building jpegli ({commit})...")
        await build(install_dir, build_dir)

        fs.link(
            user.home() / ".local/bin/cjpegli", build_dir / "tools/cjpegli"
        )
        built_commit_file.write_text(f"{commit}\n")
        print(f"jpegli: built and installed cjpegli ({commit})")

    return run
