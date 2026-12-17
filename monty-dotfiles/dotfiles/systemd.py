"""The system's units."""

from dotfiles import process, sudo


async def is_enabled(unit):
    result = await process.run(
        "systemctl",
        "--system",
        "show",
        "--property=UnitFileState",
        "--",
        unit,
        stdout=process.PIPE,
    )
    match result.stdout.decode().strip():
        case "UnitFileState=enabled":
            return True
        case "UnitFileState=disabled":
            return False
        case state:
            raise RuntimeError(f"Unexpected UnitFileState of {unit}: {state}")


async def enable_now(unit):
    """Enable and start the unit, unless it is enabled."""
    if await is_enabled(unit):
        return
    print(f"Enabling unit {unit}")
    await sudo.run("systemctl", "--system", "enable", "--now", "--", unit)
