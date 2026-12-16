from dotfiles import errors, process


class Pacman:
    UNSATISFIED = 127  # pacman -T: some dependencies are not satisfied

    @staticmethod
    async def installed():
        result = await process.run("pacman", "-Qq", stdout=process.PIPE)
        return set(result.stdout.decode().split())

    @staticmethod
    async def explicitly_installed():
        result = await process.run("pacman", "-Qqe", stdout=process.PIPE)
        return set(result.stdout.decode().split())

    @staticmethod
    async def unsatisfied(dependencies):
        command = ["pacman", "-T", "--", *dependencies]
        result = await process.run(*command, check=False, stdout=process.PIPE)
        match result.returncode:
            case 0:
                return set()
            case Pacman.UNSATISFIED:
                return set(result.stdout.decode().split())
            case _:
                raise errors.ProcessError(result, " ".join(command))

    @staticmethod
    async def install(packages, asdeps=False):
        args = ["sudo", "pacman", "-S", "--needed", "--overwrite", "*"]
        if asdeps:
            args.append("--asdeps")
        args.extend(["--", *packages])
        await process.run(*args)

    @staticmethod
    async def set_reason(packages, explicit=False, asdeps=False):
        if explicit and asdeps:
            raise ValueError("Cannot set both explicit and asdeps")
        if not explicit and not asdeps:
            raise ValueError("Must set either explicit or asdeps")
        args = ["sudo", "pacman", "-D"]
        if explicit:
            args.append("--asexplicit")
        if asdeps:
            args.append("--asdeps")
        args.extend(["--", *packages])
        await process.run(*args)
