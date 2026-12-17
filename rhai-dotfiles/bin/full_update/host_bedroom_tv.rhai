//! Install the bedroom TV's player.

import "full_update/uv" as uv;
import "machine" as machine;

fn prepare(repo, args) {
    if machine::name() != "bedroom-tv" {
        return;
    }
    #{ repo: repo }
}

fn run(plan) {
    let repo = plan.repo;

    if process::find("uv") == () {
        uv::run(uv::prepare(repo, ["--force"]));
    }
    process::command("bertbox", ["install", "--flatpak", "jellium-desktop"]).run();
}
