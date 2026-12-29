//! Install ty on Termux.

fn command(name) {
    cli::command(name).about("Install ty on Termux")
}

fn prepare(repo, matches) {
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
