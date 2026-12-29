//! Install the bedroom TV's player.

import "machine" as machine;

fn prepare(repo, args) {
    if machine::name() != "bedroom-tv" {
        return;
    }
    #{ repo: repo }
}

fn run(plan) {
    let repo = plan.repo;
    process::command("bertbox", ["install", "--flatpak", "jellium-desktop"]).run();
}
