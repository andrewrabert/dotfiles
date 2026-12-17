import dataclasses

# An exception of its own is not possible in Monty.
ProcessError = OSError


@dataclasses.dataclass(frozen=True)
class UnsupportedUpdate:
    """What an update gives in place of its run if it is not for this machine."""
