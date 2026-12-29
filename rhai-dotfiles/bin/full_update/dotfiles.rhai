//! Bring each dotfiles repo up to date with its remote, and the system files with the repos.

import "commands/link_bin" as link_bin;
import "extras" as extras;
import "fs" as fs;
import "log" as log;
import "zsh" as zsh;

fn sudo_test(flag, path) {
    process::command("sudo", ["test", flag, path]).allow_failure().run().exit_code == 0
}

fn is_same(source, target) {
    if !sudo_test("-f", target) {
        return false;
    }
    let compared = process::command("sudo", ["diff", source, target])
        .stdout(process::DISCARD)
        .stderr(process::DISCARD)
        .allow_failure()
        .run();
    compared.exit_code == 0
}

/// Copies the files of non-user/TAG to where they are on the system.
fn update_non_user(root, tag, verbose) {
    let backup_root = path::join(root, `non-user/${tag}`);
    if path::kind(backup_root) == () {
        return;
    }
    for source in directory::walk(backup_root) {
        if path::kind(source) != "file" {
            continue;
        }
        let target = source.sub_string(backup_root.len());
        if sudo_test("-L", target) {
            let warning = `Warning: ${target} is a symlink but source is not, skipping`;
            terminal::println(terminal::colored(warning, terminal::BLUE));
        } else if !is_same(source, target) {
            log::log(log::INFO, `Syncing ${target}`);
            process::command("sudo", ["mkdir", "-p", path::parent(target)]).run();
            process::command("sudo", ["cp", source, target]).run();
        } else if verbose {
            log::log(log::INFO, `Found ${tag} ${target}`);
        }
    }
}

fn update_repo(name, root, hostname, matches, no_push) {
    terminal::println(terminal::colored(`Updating ${name} (${root})...`, terminal::MAGENTA));
    if !matches.get_flag("no-pull") {
        let arguments = ["auto-update"];
        if no_push {
            arguments.push("--no-push");
        }
        arguments.push(root);
        process::command("git", arguments).run();
    }
    if matches.get_flag("system") {
        terminal::println(terminal::colored(`Updating non-user files ${name} (${root})...`, terminal::MAGENTA));
        if process::find("sudo") != () {
            update_non_user(root, hostname, matches.get_flag("verbose"));
            if process::find("pacman") != () {
                update_non_user(root, "_archlinux", matches.get_flag("verbose"));
            }
        }
    }
}

/// Writes the zsh completions of the dotfiles command, as the fetched scripts declare it.
fn update_zsh_completions() {
    if process::find("zsh") == () {
        return;
    }
    let declaration = path::join(fs::scripts(), "cli.rhai");
    let generated = process::command(env::current_exe(), ["rhaix", "completions", "zsh", declaration]).capture();
    let completions = zsh::completions("dotfiles");
    if path::kind(completions) != () && files::read(completions) == generated.stdout {
        return;
    }
    log::log(log::INFO, `Writing ${completions}`);
    directory::create(path::parent(completions));
    files::write_atomic(completions, generated.stdout);
    zsh::reload_completions();
}

fn prepare(repo, args) {
    let matches = cli::command("00-dotfiles")
        .about("Update the dotfiles repos")
        .arg(cli::arg("no-pull").long("no-pull").help("Leave the repos as they are").action(cli::SET_TRUE))
        .arg(cli::arg("no-push").long("no-push").help("Disable git push").action(cli::SET_TRUE))
        .arg(cli::arg("system").long("system").help("Also install system files").action(cli::SET_TRUE))
        .arg(cli::arg("verbose").long("verbose").short('v').help("Also name the system files that are up to date").action(cli::SET_TRUE))
        .try_get_matches_from(args);
    let hostname = env::get("HOST_DOTFILES") ?? "";
    if hostname == "" {
        throw "HOST_DOTFILES is not set";
    }
    #{ repo: repo, hostname: hostname, matches: matches }
}

fn run(plan) {
    let repo = plan.repo;
    let hostname = plan.hostname;
    let matches = plan.matches;

    let origin = process::command("git", ["-C", repo, "remote", "get-url", "origin"]).capture();
    let no_push = matches.get_flag("no-push") || origin.stdout.starts_with("https://");

    if process::find("git-auto-update") == () {
        link_bin::main();
    }
    update_repo("DOTFILES", repo, hostname, matches, no_push);
    for extra in extras::roots() {
        update_repo(extra.name, extra.root, hostname, matches, no_push);
    }
    link_bin::main();
    update_zsh_completions();
}
