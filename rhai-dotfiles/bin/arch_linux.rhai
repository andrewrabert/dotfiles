//! Update Arch Linux's packages.

import "fs" as fs;

const KEY_ID = "952DF315E396E06A";
const PARU_URL = "https://aur.archlinux.org/cgit/aur.git/snapshot/paru.tar.gz";
const PKGEXT = ".pkg.tar";

fn announce(message) {
    terminal::println(terminal::colored(`${message} ...`, terminal::MAGENTA));
}

fn warn(message) {
    terminal::println(terminal::colored(message, terminal::YELLOW));
}

fn install_paru() {
    announce("Syncing package databases");
    process::command("sudo", ["pacman", "-Sy"]).run();

    let known = process::command("pacman", ["-Si", "paru"])
        .stdout(process::DISCARD)
        .stderr(process::DISCARD)
        .allow_failure()
        .run();
    if known.exit_code == 0 {
        announce("Installing paru from repositories");
        process::command("sudo", ["pacman", "-S", "--needed", "--noconfirm", "paru"]).run();
        return;
    }

    announce("Building paru from AUR");
    let build = temp::directory();
    let snapshot = process::command("curl", [global::PARU_URL]).stdout(process::CAPTURE_BYTES).run();
    process::command("tar", ["-zxv"]).cwd(build.path).stdin(snapshot.stdout).run();
    process::command("makepkg", ["-s", "--install", "--noconfirm"])
        .cwd(path::join(build.path, "paru"))
        .env("PKGEXT", global::PKGEXT)
        .run();
}

fn update_aur(aur) {
    announce("Checking for AUR updates");
    let listed = process::command("paru", ["-Qua"]).stderr(process::DISCARD).allow_failure().capture();
    let outdated = listed.stdout_lines().filter(|line| line != "");
    if outdated.is_empty() {
        return announce("No AUR updates available");
    }
    if aur {
        announce(`Updating ${outdated.len()} AUR packages`);
        process::command("paru", ["-Sua", "--noconfirm", "--devel"]).env("PKGEXT", global::PKGEXT).run();
        return;
    }
    warn(`⚠️  ${outdated.len()} AUR package(s) have updates available:`);
    outdated.sort();
    for outdated_package in outdated {
        print(outdated_package);
    }
    warn("Run with --aur flag to update them.");
}

fn prepare(repo, args) {
    let matches = cli::command("10-arch-linux")
        .about("Update Arch Linux's packages")
        .arg(cli::arg("aur").long("aur").help("Also update the packages from the AUR").action(cli::SET_TRUE))
        .try_get_matches_from(args);
    if process::find("pacman") == () {
        return;
    }
    #{ repo: repo, aur: matches.get_flag("aur") }
}

fn run(plan) {
    let repo = plan.repo;
    let aur = plan.aur;

    let target = path::join(path::home(), ".config/pacman");
    let source = path::join(repo, "pacman");
    if fs::realpath(target) != source {
        fs::link(target, source);
    }

    let key = process::command("pacman-key", ["--list-keys", global::KEY_ID])
        .stdout(process::DISCARD)
        .stderr(process::DISCARD)
        .allow_failure()
        .run();
    if key.exit_code != 0 {
        announce("Adding personal GPG key to pacman keyring");
        process::command("sudo", ["pacman-key", "--add", "/etc/pacman.d/ar.asc"]).run();
        process::command("sudo", ["pacman-key", "--lsign-key", global::KEY_ID]).run();
    }

    if process::find("paru") == () {
        install_paru();
    }

    announce("Updating repository packages");
    process::command("sudo", ["pacman", "-Syu", "--noconfirm"]).run();

    if process::find("paru") != () {
        update_aur(aur);
    }

    if process::find("pkgfile") != () {
        announce("Updating file cache");
        process::command("sudo", ["pkgfile", "--update"]).stdout(process::DISCARD).run();
    }

    // TODO create prune script which keeps n-number of old versions of a
    // package
    if process::find("paccache") != () {
        announce("Pruning package cache");
        process::command("paccache", ["--remove", "--keep", "3", "--min-mtime", "30 days ago"]).run();
    }

    announce("Locating .pac* files");
    process::command("sudo", ["rm", "-f", "/etc/pacman.d/mirrorlist.pacnew"]).run();
    process::command("sudo", ["find", "/etc", "-regextype", "posix-extended", "-regex", ".+\\.pac(new|save)"])
        .stderr(process::DISCARD)
        .allow_failure()
        .run();
}
