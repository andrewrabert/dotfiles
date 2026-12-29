//! Link podman's registries.

import "fs" as fs;

fn command(name) {
    cli::command(name).about("Link podman's registries")
}

fn prepare(repo, matches) {
    if process::find("podman") == () {
        return;
    }
    #{ repo: repo }
}

fn run(plan) {
    let repo = plan.repo;

    let source = path::join(repo, "podman/registries.conf");
    let config_dir = path::join(path::home(), ".config/containers");
    let target = path::join(config_dir, "registries.conf");
    if fs::realpath(target) != source {
        directory::create(config_dir);
        symlink::create(target, source);
    }
}
