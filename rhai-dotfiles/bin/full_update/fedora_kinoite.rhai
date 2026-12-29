//! Upgrade Fedora Kinoite.

import "log" as log;

fn prepare(repo, args) {
    let matches = cli::command("10-fedora-kinoite")
        .about("Upgrade Fedora Kinoite")
        .arg(cli::arg("rebase").long("rebase").help("Rebase to newest Fedora version if available").action(cli::SET_TRUE))
        .try_get_matches_from(args);
    if process::find("rpm-ostree") == () {
        return;
    }
    #{ rebase: matches.get_flag("rebase") }
}

/// The newest Fedora version that has a Kinoite.
fn latest_version() {
    let refs = process::command("ostree", ["--repo=/ostree/repo", "remote", "refs", "fedora"]).capture();
    let separator = regex::compile("[:/]");
    let number = regex::compile("^[0-9]+$");
    let latest = 0;
    for line in refs.stdout_lines() {
        let fields = separator.split(line);
        if fields.len() >= 5 && fields[4] == "kinoite" && number.is_match(fields[2]) {
            let version = parse_int(fields[2]);
            if version > latest {
                latest = version;
            }
        }
    }
    if latest == 0 {
        throw "the fedora remote has no kinoite";
    }
    latest
}

fn run(plan) {
    let rebase = plan.rebase;
    let release = env::read_file("/etc/os-release");
    let current = parse_int(release["VERSION_ID"]);
    let latest = latest_version();
    if current < latest {
        if rebase {
            log::log(log::INFO, `Rebasing from Fedora ${current} to ${latest}`);
            process::command("sudo", ["rpm-ostree", "rebase", `fedora:fedora/${latest}/x86_64/kinoite`]).run();
            return;
        }
        terminal::eprintln(
            `WARNING: Fedora ${latest} is available (currently on ${current}); pass --rebase to upgrade`,
        );
    }
    process::command("sudo", ["rpm-ostree", "upgrade"]).run();
}
