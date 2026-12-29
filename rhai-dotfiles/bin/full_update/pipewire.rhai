//! Link the pipewire configuration.

import "fs" as fs;
import "log" as log;

fn command(name) {
    cli::command(name).about("Link the pipewire configuration")
}

fn prepare(repo, matches) {
    let target = path::join(path::home(), ".config/pipewire");
    if process::find("pipewire") == () {
        fs::delete(target);
        return;
    }
    #{ repo: repo, target: target }
}

fn run(plan) {
    let repo = plan.repo;
    let target = plan.target;

    let source = path::join(repo, "pipewire");
    if fs::realpath(target) != source {
        log::log(log::INFO, "Linking configuration ...");
        fs::link(target, source);
    }
}
