//! Link the tmux configuration.

import "fs" as fs;
import "log" as log;

fn command(name) {
    cli::command(name).about("Link the tmux configuration")
}

fn prepare(repo, matches) {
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
        log::log(log::INFO, "Linking configuration ...");
        fs::link(target, source);
    }
}
