"""full-update commands for dotfiles."""

import argparse
import asyncio
import sys

from dotfiles import errors, fs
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
        metavar="PATTERN",
        help="skip steps whose path matches PATTERN, e.g. 'private/*' (can be repeated)",
    )
    update_parser.add_argument(
        "-l",
        "--list",
        action="store_true",
        help="list the path of each step that would run, in order",
    )
    update_parser.add_argument(
        "script",
        nargs="?",
        metavar="PATTERN",
        help="run only steps whose path matches PATTERN, e.g. 'public/60-*'",
    )
    update_parser.add_argument(
        "script_args",
        nargs=argparse.REMAINDER,
        metavar="ARG",
        help="arguments passed to each matching step",
    )

    args = parser.parse_args()
    if args.command == "update" and args.list and args.script is not None:
        parser.error("--list takes no PATTERN")
    try:
        match args.command:
            case "kde":
                from dotfiles.kde import settings

                asyncio.run(settings.main(fs.dotfiles(), []))
            case "kde-color-schemes":
                from dotfiles.kde import color_schemes

                asyncio.run(color_schemes.main(fs.dotfiles(), []))
            case "krita":
                asyncio.run(krita.main(fs.dotfiles(), []))
            case "link-bin":
                link_bin.main()
            case "macos":
                from dotfiles.macos import packages

                asyncio.run(packages.main(fs.dotfiles(), []))
            case "syncthing":
                asyncio.run(syncthing.main(fs.dotfiles(), []))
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
