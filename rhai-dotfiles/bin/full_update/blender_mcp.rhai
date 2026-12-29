//! Have Blender host the bridge that rust-blender-mcp's server talks to.

import "log" as log;

private fn server() { "rust-blender-mcp" }

fn command(name) {
    cli::command(name).about("Have Blender host the bridge that rust-blender-mcp's server talks to")
}

fn prepare(repo, matches) {
    if process::find(server()) == () {
        return;
    }
    #{}
}

fn run(plan) {
    log::log(log::INFO, "Installing the Blender extension that hosts the bridge ...");
    process::command(server(), ["install"]).run();
}
