//! The public repo's updates.
//!
//! An update is a module with three functions:
//! - command(name): the update's command line under that name, with the flags it alone takes
//! - prepare(repo, matches): () when the update is not for this machine, or else the plan of what it will do
//!   with the flags it was given
//! - run(plan): carries out the plan

import "fs" as fs;

/// The repo, and the module of each update by its name, which orders them.
fn updates() {
    #{
        repo: fs::dotfiles(),
        updates: #{
            "00-dotfiles": "full_update/dotfiles",
            "10-arch-linux": "arch_linux",
            "10-fedora-kinoite": "full_update/fedora_kinoite",
            "10-macos": "macos",
            "10-pikvm": "full_update/pikvm",
            "10-termux": "full_update/termux",
            "20-flatpak": "full_update/flatpak",
            "25-artcraft": "full_update/artcraft",
            "30-nvm": "full_update/nvm",
            "30-rust": "full_update/rust",
            "35-uv": "full_update/uv",
            "40-jpegli": "full_update/jpegli",
            "50-podman": "full_update/podman",
            "60-base16-shell": "full_update/base16_shell",
            "60-dosbox": "full_update/dosbox",
            "60-fontconfig": "full_update/fontconfig",
            "60-fwupd": "full_update/fwupd",
            "60-ghostty": "full_update/ghostty",
            "60-git-sync": "full_update/git_sync",
            "60-kde": "kde/settings",
            "60-krita": "commands/krita",
            "60-mpv": "full_update/mpv",
            "60-neovim": "full_update/neovim",
            "60-networkmanager": "full_update/networkmanager",
            "60-pi": "full_update/pi",
            "60-pipewire": "full_update/pipewire",
            "60-remove-broken-symlinks": "full_update/remove_broken_symlinks",
            "60-tmux": "full_update/tmux",
            "60-update-mime-database": "full_update/update_mime_database",
            "60-yazi": "full_update/yazi",
            "60-zsh": "full_update/zsh",
            "65-kde-color-schemes": "kde/color_schemes",
            "70-ruff-config": "full_update/ruff_config",
            "99-arch-linux": "arch_linux/__main__",
            "99-blender-mcp": "full_update/blender_mcp",
            "99-host-bedroom-tv": "full_update/host_bedroom_tv",
            "99-host-sol": "full_update/host_sol",
            "99-host-termux": "full_update/host_termux",
            "99-macos": "macos/packages",
            "99-syncthing": "commands/syncthing",
        },
    }
}
