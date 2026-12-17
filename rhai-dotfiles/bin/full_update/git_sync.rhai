//! Build git-sync's cache.

fn prepare(repo, args) {
    if process::find("git-sync") == () {
        return;
    }
    #{}
}

fn run(plan) {
    process::command("git-sync", ["--build-cache"]).run();
}
