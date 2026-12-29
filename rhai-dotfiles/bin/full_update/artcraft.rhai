//! Install the ArtCraft apps each machine should have, or let agents connect to PhotoCraft.

import "artcraft" as artcraft;
import "machine" as machine;

private fn expected_flatpaks(hostname) {
    switch hostname {
        "phobos" => ["cadcraft", "lightcraft", "photocraft", "vectorcraft"],
        _ => [],
    }
}

private fn expected_appimages(hostname) {
    switch hostname {
        "phobos" => ["loopcraft"],
        _ => [],
    }
}

fn command(name) {
    cli::command(name)
        .about("Install the ArtCraft apps this machine should have")
        .subcommand(cli::command("connect-agents").about("Let AI agents connect to the open PhotoCraft"))
}

fn prepare(repo, matches) {
    if matches.subcommand() != () {
        return #{ connect_agents: true };
    }
    let hostname = machine::name();
    let flatpaks = if process::find("flatpak") == () { [] } else { expected_flatpaks(hostname) };
    let appimages = expected_appimages(hostname);
    if flatpaks.is_empty() && appimages.is_empty() {
        return;
    }
    #{ connect_agents: false, flatpaks: flatpaks, appimages: appimages }
}

fn run(plan) {
    if plan.connect_agents {
        artcraft::connect_agents_to_photocraft();
        return;
    }
    if !plan.flatpaks.is_empty() {
        artcraft::ensure_flatpaks(plan.flatpaks);
    }
    if "cadcraft" in plan.flatpaks {
        artcraft::ensure_agents_can_connect_to_cadcraft();
    }
    if !plan.appimages.is_empty() {
        artcraft::ensure_appimages(plan.appimages);
    }
}
