//! Link the zsh configuration.

import "fs" as fs;
import "machine" as machine;
import "zsh" as zsh;

fn command(name) {
    cli::command(name).about("Link the zsh configuration")
}

fn prepare(repo, matches) {
    let home = path::home();
    if process::find("zsh") == () {
        for name in [".zshenv", ".zshrc", ".zlogin"] {
            fs::delete(path::join(home, name));
        }
        return;
    }
    #{ repo: repo, home: home }
}

fn run(plan) {
    let repo = plan.repo;
    let home = plan.home;

    fs::link(path::join(home, ".zshenv"), path::join(repo, "zsh/.zshenv"));
    fs::link(path::join(home, ".zshrc"), path::join(repo, "zsh/.zshrc"));

    let zlogin = path::join(repo, `zsh/hosts/${machine::name()}/.zlogin`);
    if path::kind(zlogin) != () {
        fs::link(path::join(home, ".zlogin"), zlogin);
    }
    zsh::reload_completions();
}
