"""The public repo's updates."""

from dotfiles import arch_linux, macos
from dotfiles.arch_linux import machine
from dotfiles.commands import krita, syncthing
from dotfiles.full_update import (
    base16_shell,
    dosbox,
    fedora_kinoite,
    flatpak,
    fontconfig,
    fwupd,
    ghostty,
    git_sync,
    host_bedroom_tv,
    host_sol,
    host_termux,
    jpegli,
    mpv,
    neovim,
    networkmanager,
    nvm,
    pi,
    pikvm,
    pipewire,
    podman,
    remove_broken_symlinks,
    ruff_config,
    rust,
    termux,
    tmux,
    update_mime_database,
    uv,
    yazi,
    zsh,
)
from dotfiles.full_update import dotfiles as dotfiles_sync
from dotfiles.kde import color_schemes, settings
from dotfiles.macos import packages


def updates():
    """Each update by name: new(repo, args) gives its run, or that it is unsupported."""
    return {
        "00-dotfiles": dotfiles_sync.new,
        "10-arch-linux": arch_linux.new,
        "10-fedora-kinoite": fedora_kinoite.new,
        "10-macos": macos.new,
        "10-pikvm": pikvm.new,
        "10-termux": termux.new,
        "20-flatpak": flatpak.new,
        "30-nvm": nvm.new,
        "30-rust": rust.new,
        "35-uv": uv.new,
        "40-jpegli": jpegli.new,
        "50-podman": podman.new,
        "60-base16-shell": base16_shell.new,
        "60-dosbox": dosbox.new,
        "60-fontconfig": fontconfig.new,
        "60-fwupd": fwupd.new,
        "60-ghostty": ghostty.new,
        "60-git-sync": git_sync.new,
        "60-kde": settings.new,
        "60-krita": krita.new,
        "60-mpv": mpv.new,
        "60-neovim": neovim.new,
        "60-networkmanager": networkmanager.new,
        "60-pi": pi.new,
        "60-pipewire": pipewire.new,
        "60-remove-broken-symlinks": remove_broken_symlinks.new,
        "60-tmux": tmux.new,
        "60-update-mime-database": update_mime_database.new,
        "60-yazi": yazi.new,
        "60-zsh": zsh.new,
        "65-kde-color-schemes": color_schemes.new,
        "70-ruff-config": ruff_config.new,
        "99-arch-linux": machine.new,
        "99-host-bedroom-tv": host_bedroom_tv.new,
        "99-host-sol": host_sol.new,
        "99-host-termux": host_termux.new,
        "99-macos": packages.new,
        "99-syncthing": syncthing.new,
    }
