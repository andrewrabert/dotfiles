//! Remove the symlinks in ~/.local/bin that lead nowhere.

import "fs" as fs;

fn command(name) {
    cli::command(name).about("Remove the symlinks in ~/.local/bin that lead nowhere")
}

fn prepare(repo, matches) {
    #{}
}

fn run(plan) {
    let bin = fs::local_bin();
    if path::kind(bin) == () {
        return;
    }
    for link in directory::list(bin) {
        if path::kind(link) != "symlink" {
            continue;
        }
        let broken = false;
        try {
            symlink::resolve(link);
        } catch {
            broken = true;
        }
        if broken {
            files::delete(link);
        }
    }
}
