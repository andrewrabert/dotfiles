//! Build git-sync's cache.

fn command(name) {
    cli::command(name).about("Build git-sync's cache")
}

fn prepare(repo, matches) {
    if process::find("git-sync") == () {
        return;
    }
    #{}
}

fn run(plan) {
    process::command("git-sync", ["--build-cache"]).run();
}
