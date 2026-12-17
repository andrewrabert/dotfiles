"""Update what only sol has."""

from bertbox import user

from dotfiles import errors, fs, host, process, sudo


def new(repo, args):
    if host.name() != "sol":
        return errors.UnsupportedUpdate()

    async def run():
        target = user.home() / ".config/systemd"
        source = repo / "systemd"
        if target.resolve() != source:
            fs.link(target, source)

        await process.run(
            "git-auto-update", user.home() / "src/nullsum/ar/sol-docker"
        )
        await process.run("sol-docker", "pull")
        await process.run("sol-repotool", "update")

        print(":: Generating NVIDIA CDI spec")
        await sudo.run(
            "nvidia-ctk",
            "cdi",
            "generate",
            "--output=/etc/cdi/nvidia.yaml",
        )

    return run
