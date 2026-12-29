//! Install the ArtCraft apps each machine should have.

import "artcraft" as artcraft;
import "machine" as machine;

private fn expected_flatpaks(hostname) {
    switch hostname {
        "phobos" => ["cadcraft", "lightcraft", "photocraft", "vectorcraft"],
        _ => [],
    }
}

private fn expected_appimages(hostname) { [] }

fn prepare(repo, args) {
    let hostname = machine::name();
    let flatpaks = if process::find("flatpak") == () { [] } else { expected_flatpaks(hostname) };
    let appimages = expected_appimages(hostname);
    if flatpaks.is_empty() && appimages.is_empty() {
        return;
    }
    #{ flatpaks: flatpaks, appimages: appimages }
}

fn run(plan) {
    if !plan.flatpaks.is_empty() {
        artcraft::ensure_flatpaks(plan.flatpaks);
    }
    if !plan.appimages.is_empty() {
        artcraft::ensure_appimages(plan.appimages);
    }
}
