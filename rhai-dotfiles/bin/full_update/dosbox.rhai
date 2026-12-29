//! Link the dosbox configuration.

import "fs" as fs;

fn prepare(repo, args) {
    let target = path::join(path::home(), ".config/dosbox");
    if process::find("dosbox") == () {
        fs::delete(target);
        return;
    }
    #{ repo: repo, target: target }
}

fn run(plan) {
    let repo = plan.repo;
    let target = plan.target;

    let source = path::join(repo, "dosbox");
    if fs::realpath(target) != source {
        log::info("Linking configuration ...");
        fs::link(target, source);
    }
}
