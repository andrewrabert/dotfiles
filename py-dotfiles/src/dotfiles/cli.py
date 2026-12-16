"""full-update commands for dotfiles."""

import argparse
import asyncio
import sys

from dotfiles import errors
from dotfiles.commands import (
    krita,
    link_bin,
    syncthing,
    update,
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)

    subparsers.add_parser("kde", help="configure KDE Plasma")
    subparsers.add_parser(
        "kde-color-schemes", help="generate per-app titlebar colors"
    )
    subparsers.add_parser("krita", help="launch krita without splash")
    subparsers.add_parser(
        "link-bin", help="link dotfiles scripts into the dotfiles bin"
    )
    subparsers.add_parser("macos", help="install expected homebrew packages")
    subparsers.add_parser("syncthing", help="write .stignore includes")

    update_parser = subparsers.add_parser(
        "update", help="run every full-update script"
    )
    update_parser.add_argument(
        "--skip",
        action="append",
        default=[],
        metavar="NAME",
        help="skip script by name (can be repeated)",
    )
    update_parser.add_argument(
        "-l",
        "--list",
        action="store_true",
        help="list the scripts that would run, in order, and where each comes from",
    )
    update_parser.add_argument(
        "script", nargs="?", help="run only this script"
    )
    update_parser.add_argument(
        "script_args",
        nargs=argparse.REMAINDER,
        metavar="ARG",
        help="arguments passed to SCRIPT",
    )

    args = parser.parse_args()
    if args.command == "update" and args.list and args.script is not None:
        parser.error("--list takes no SCRIPT")
    try:
        match args.command:
            case "kde":
                from dotfiles.kde import settings

                asyncio.run(settings.main([]))
            case "kde-color-schemes":
                from dotfiles.kde import color_schemes

                asyncio.run(color_schemes.main([]))
            case "krita":
                asyncio.run(krita.main([]))
            case "link-bin":
                link_bin.main()
            case "macos":
                from dotfiles.macos import packages

                asyncio.run(packages.main([]))
            case "syncthing":
                asyncio.run(syncthing.main([]))
            case "update":
                if args.list:
                    asyncio.run(update.list_steps(args.skip))
                else:
                    asyncio.run(
                        update.main(args.skip, args.script, args.script_args)
                    )
    except errors.UnsupportedUpdate:
        pass
    except (errors.ProcessError, errors.UserError) as e:
        print(f"error: {e}", file=sys.stderr)
        sys.exit(1)
