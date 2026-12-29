//! Install the bedroom TV's player.

import "machine" as machine;

fn command(name) {
    cli::command(name).about("Install the bedroom TV's player")
}

fn prepare(repo, matches) {
    if machine::name() != "bedroom-tv" {
        return;
    }
    #{ repo: repo }
}

fn run(plan) {
    let repo = plan.repo;
    process::command("bertbox", ["install", "--flatpak", "jellium-desktop"]).run();
}
