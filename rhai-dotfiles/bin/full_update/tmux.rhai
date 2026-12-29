//! Link the tmux configuration.

import "fs" as fs;

fn prepare(repo, args) {
    let target = path::join(path::home(), ".tmux.conf");
    if process::find("tmux") == () {
        fs::delete(target);
        return;
    }
    #{ repo: repo, target: target }
}

fn run(plan) {
    let repo = plan.repo;
    let target = plan.target;

    let source = path::join(repo, "tmux/.tmux.conf");
    if fs::realpath(target) != source {
        log::info("Linking configuration ...");
        fs::link(target, source);
    }
}
