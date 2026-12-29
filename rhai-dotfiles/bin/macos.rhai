//! Update macOS's packages.

fn command(name) {
    cli::command(name).about("Update macOS's packages")
}

fn prepare(repo, matches) {
    if host::os() != "macos" {
        return;
    }
    #{}
}

fn run(plan) {
    process::command("brew", ["update"]).run();
    process::command("brew", ["upgrade", "--no-ask"]).run();
    files::touch(path::join(path::home(), ".hushlogin"));
}
