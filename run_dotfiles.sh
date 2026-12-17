#!/bin/sh
exec bertbox montyx "$(dirname "$(readlink -f "$0")")/monty-dotfiles/main.py" "$@"
