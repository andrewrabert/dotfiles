//! Link the yazi configuration.

import "fs" as fs;

fn prepare(repo, args) {
    let target = path::join(path::home(), ".config/yazi");
    if process::find("yazi") == () {
        fs::delete(target);
        return;
    }
    #{ repo: repo, target: target }
}

fn run(plan) {
    let repo = plan.repo;
    let target = plan.target;

    let source = path::join(repo, "yazi");
    if fs::realpath(target) != source {
        log::info("Linking configuration ...");
        fs::link(target, source);
    }
}
