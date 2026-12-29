//! Update PiKVM's packages, keeping each installed one in the cache.

import "log" as log;

fn announce(message) {
    terminal::println(terminal::colored(`==> ${message}`, terminal::BLUE));
}

fn installed_packages() {
    process::command("pacman", ["-Qq"]).allow_failure().capture().stdout_lines()
}

fn command(name) {
    cli::command(name).about("Update PiKVM's packages, keeping each installed one in the cache")
}

fn prepare(repo, matches) {
    if env::get("HOST_DOTFILES") != "pikvm" {
        return;
    }
    #{}
}

fn run(plan) {
    announce("Updating all installed packages...");
    process::command("pacman", ["-Syu", "--noconfirm"]).allow_failure().run();
    stdout.writeln("");

    announce("Checking for foreign packages (not in repos)...");
    process::command("pacman", ["-Qm"]).allow_failure().run();
    stdout.writeln("");

    announce("Checking for packages with missing dependencies...");
    process::command("pacman", ["-Dk"]).allow_failure().run();
    stdout.writeln("");

    announce("Checking if all installed packages are cached...");
    let arguments = ["-Sp"];
    arguments += installed_packages();
    let locations = process::command("pacman", arguments).stderr(process::DISCARD).allow_failure().capture();
    if locations.stdout_lines().all(|location| location.starts_with("file://")) {
        log::log(log::INFO, "All packages cached");
    } else {
        terminal::println(terminal::colored("Some packages not cached, downloading...", terminal::RED));
        let arguments = ["-Sw", "--noconfirm"];
        arguments += installed_packages();
        process::command("pacman", arguments).allow_failure().run();
    }
    stdout.writeln("");

    announce("Pruning pacman cache to only installed packages...");
    process::command("paccache", ["--remove", "--keep", "1"]).allow_failure().run();
    stdout.writeln("");

    announce("Checking for .pacnew and .pacsave files...");
    process::command("find", ["/etc", "-regextype", "posix-extended", "-regex", ".+\\.pac(new|save)"])
        .stderr(process::DISCARD)
        .allow_failure()
        .run();
    stdout.writeln("");
}
