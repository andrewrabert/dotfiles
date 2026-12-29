//! Install expected homebrew packages.

import "macos/homebrew" as homebrew;

private fn expected_packages() {
    [
    "aria2",
    "ast-grep",
    "bat",
    "coreutils",
    "curl",
    "curlie",
    "diffutils", // added mainly so zsh diff completion completes second path
    "exiftool",
    "exiv2",
    "fd",
    "font-hack",
    "font-hack-nerd-font",
    "fzf",
    "gifsicle",
    "git",
    "gnu-sed",
    "gnu-tar",
    "htop",
    "hyperfine",
    "imagemagick",
    "innoextract",
    "iperf3",
    "jpegoptim",
    "jq",
    "moreutils",
    "neovim",
    "node",
    "openssh",
    "oxipng",
    "prettier",
    "ripgrep",
    "rsync",
    "ruff",
    "sevenzip", // aka _the_ 7zip
    "stylua",
    "tmux",
    "tree-sitter-cli",
    "ty",
    "unzip",
    "uv",
    "vips",
    "yazi",
    "zip",
    "zsh",
    "zstd",
]
}

fn command(name) {
    cli::command(name).about("Install expected homebrew packages")
}

fn prepare(repo, matches) {
    if host::os() != "macos" {
        return;
    }
    #{}
}

fn run(plan) {
    let installed = homebrew::get_installed();
    let missing = expected_packages().filter(|wanted| !(wanted in installed));
    if process::find("docker") != () && !("docker-completion" in installed) {
        missing.push("docker-completion");
    }
    if !missing.is_empty() {
        homebrew::install(missing);
    }
}
