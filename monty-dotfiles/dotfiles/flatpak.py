"""Flatpak apps and what they may use."""

from bertbox import process


async def list_installed():
    listed = await process.run(
        "flatpak",
        "list",
        "--app",
        "--columns=application",
        check=False,
        stdout=process.CAPTURE,
        stderr=process.DISCARD,
    )
    if listed.exit_code:
        return set()
    return {
        line.strip() for line in listed.stdout.splitlines() if line.strip()
    }


async def permissions(app, kind):
    """What the app may use of a kind, such as "filesystems" or "sockets"."""
    shown = await process.run(
        "flatpak",
        "info",
        "--show-permissions",
        "--user",
        app,
        check=False,
        stdout=process.CAPTURE,
        stderr=process.DISCARD,
    )
    if shown.exit_code:
        return set()
    values = set()
    for line in shown.stdout.splitlines():
        name, _, listed = line.strip().partition("=")
        if name == kind:
            values.update(
                value.strip() for value in listed.split(";") if value.strip()
            )
    return values


async def install(remote, app):
    await process.run("flatpak", "install", "-y", "--user", remote, app)


async def override_filesystem(app, path):
    await process.run(
        "flatpak", "override", "--user", app, f"--filesystem={path}"
    )


async def override_socket(app, socket):
    await process.run(
        "flatpak", "override", "--user", app, f"--socket={socket}"
    )
