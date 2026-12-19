#!/bin/sh
exec bertbox rhaix run "$(dirname "$(readlink -f "$0")")/rhai-dotfiles/bin/cli.rhai" "$@"
