#!/bin/sh
exec bertbox rhaix "$(dirname "$(readlink -f "$0")")/rhai-dotfiles/bin/cli.rhai" "$@"
