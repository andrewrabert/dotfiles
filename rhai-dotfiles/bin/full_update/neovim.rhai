//! Link the neovim configuration, and sync its plugins.

import "fs" as fs;

fn command(name) {
    cli::command(name).about("Link the neovim configuration, and sync its plugins")
}

fn prepare(repo, matches) {
    let home = path::home();
    let target = path::join(home, ".config/nvim");
    if process::find("nvim") == () {
        fs::delete(target);
        fs::delete(path::join(home, ".cache/nvim"));
        fs::delete(path::join(home, ".local/share/nvim"));
        return;
    }
    #{ repo: repo, target: target }
}

fn run(plan) {
    let repo = plan.repo;
    let target = plan.target;

    let source = path::join(repo, "nvim");
    if fs::realpath(target) != source {
        fs::link(target, source);
    }
    process::command("nvim", ["--headless", "-c", "PackSync", "+qa"]).run();
}
