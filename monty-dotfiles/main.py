"""Commands of the dotfiles, for montyx."""

import asyncio

from dotfiles import cli

if __name__ == "__main__":
    asyncio.run(cli.main())
