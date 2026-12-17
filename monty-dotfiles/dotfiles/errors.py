import dataclasses


@dataclasses.dataclass(frozen=True)
class UnsupportedUpdate:
    """What an update gives in place of its run if it is not for this machine."""
