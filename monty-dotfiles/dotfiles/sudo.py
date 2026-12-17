"""What root runs, for which the password is asked once."""

import getpass

import bertbox

from dotfiles import process

ATTEMPTS = 3


class Session:
    """The password that sudo takes, from the first time it is needed."""

    def __init__(self):
        self.is_open = False
        self.password = None

    async def open(self):
        # Without what sudo remembers from before, which could run out midway.
        passwordless = await process.run(
            "sudo",
            "--reset-timestamp",
            "--non-interactive",
            "true",
            check=False,
            stdout=process.DEVNULL,
            stderr=process.DEVNULL,
        )
        if passwordless.returncode:
            self.password = await ask_password()
        self.is_open = True

    async def renew(self):
        """Have sudo remember the password from now."""
        if not self.is_open:
            await self.open()
        elif self.password is not None:
            validated = await validate(self.password)
            if validated.returncode:
                raise SystemExit(f"error: {validated.stderr.decode().strip()}")


SESSION = Session()


async def validate(password):
    return await process.run(
        "sudo",
        "--stdin",
        "--prompt=",
        "--validate",
        check=False,
        stdin=f"{password}\n".encode(),
        stderr=process.PIPE,
    )


async def ask_password():
    for _ in range(ATTEMPTS):
        password = getpass.getpass(
            f"[sudo] password for {getpass.getuser()}: "
        )
        validated = await validate(password)
        if not validated.returncode:
            return password
        print("Sorry, try again.")
    raise SystemExit(f"error: {validated.stderr.decode().strip()}")


async def run(*command, check=True, stdout=None):
    """Have root run a command."""
    await SESSION.renew()
    return await process.run("sudo", *command, check=check, stdout=stdout)


async def run_update(update, *args):
    """Have root run an update of this script, as part of the one that runs."""
    await run(
        "--preserve-env=HOST_DOTFILES",
        *bertbox.process.this_script(),
        "update",
        "--quiet",
        update,
        *args,
    )
