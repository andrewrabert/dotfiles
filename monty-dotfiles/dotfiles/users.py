"""The groups users are in."""

from bertbox import process


async def add_to_group(user, group):
    print(f"Adding user {user} to group {group}")
    await process.run(
        "sudo", "gpasswd", "-a", user, group, stdout=process.DISCARD
    )
