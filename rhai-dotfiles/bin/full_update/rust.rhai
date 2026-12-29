//! Update the Rust toolchains.

import "fs" as fs;
import "log" as log;

private fn rustup_url() { "https://sh.rustup.rs" }

fn install_rustup_sh() {
    let cargo_home = path::join(path::home(), ".cargo");
    env::set("CARGO_HOME", cargo_home);
    log::log(log::INFO, `Installing rustup from ${rustup_url()}`);
    let scratch = temp::file();
    process::command("curl", ["-o", scratch.path, rustup_url()]).run();
    files::set_mode(scratch.path, 0o755);
    process::command(scratch.path, ["-y", "--no-modify-path"])
        .env("RUSTUP_INIT_SKIP_PATH_CHECK", "yes")
        .run();
    log::log(log::INFO, "Successfully installed rustup");
    let directories = env::get("PATH") ?? "";
    env::set("PATH", `${cargo_home}/bin:${directories}`);
}

/// Whether rustup lists something that starts so.
fn has_installed(arguments, prefix) {
    let listed = process::command("rustup", arguments).allow_failure().capture();
    listed.stdout_lines().some(|line| line.starts_with(prefix))
}

fn prepare(repo, args) {
    let matches = cli::command("30-rust")
        .about("Update the Rust toolchains")
        .arg(cli::arg("force").long("force").short('f').help("Force installation").action(cli::SET_TRUE))
        .arg(cli::arg("rustup-sh").long("rustup-sh").help("Install rustup via sh.rustup.rs even if pacman is present").action(cli::SET_TRUE))
        .try_get_matches_from(args);
    if !matches.get_flag("force") && process::find("rustup") == () {
        return;
    }
    #{ repo: repo, rustup_sh: matches.get_flag("rustup-sh") }
}

fn run(plan) {
    let repo = plan.repo;
    let rustup_sh = plan.rustup_sh;

    if process::find("rustup") == () {
        if !rustup_sh && process::find("pacman") != () {
            log::log(log::INFO, "Installing rustup via pacman");
            process::command("sudo", ["pacman", "-S", "--needed", "--noconfirm", "rustup"]).run();
        } else {
            install_rustup_sh();
        }
    }

    if !has_installed(["toolchain", "list"], "stable-") {
        log::log(log::INFO, "Installing toolchain: stable");
        process::command("rustup", ["toolchain", "install", "stable"]).run();
    }
    if !has_installed(["component", "list", "--installed"], "rust-analyzer-") {
        log::log(log::INFO, "Installing component: rust-analyzer");
        process::command("rustup", ["component", "add", "rust-analyzer"]).run();
    }
    process::command("rustup", ["update"]).run();

    let cargo_home = env::get("CARGO_HOME") ?? path::join(path::home(), ".cargo");
    let target = path::join(cargo_home, "config.toml");
    let source = path::join(repo, "cargo/config.toml");
    if fs::realpath(target) != source {
        log::log(log::INFO, "Linking cargo config ...");
        fs::link(target, source);
    }
}
