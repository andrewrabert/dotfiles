//! Install ty on Termux.

fn prepare(repo, args) {
    // hostname is not set to anything useful
    if process::find("termux-info") == () {
        return;
    }
    #{}
}

fn run(plan) {
    if process::find("ty") == () {
        process::command("pkg", ["install", "ty"]).run();
    }
}
