"""The groups users are in."""

from dotfiles import process, sudo


async def add_to_group(user, group):
    print(f"Adding user {user} to group {group}")
    await sudo.run("gpasswd", "-a", user, group, stdout=process.DEVNULL)
