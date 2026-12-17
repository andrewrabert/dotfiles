//! Update macOS's packages.

fn prepare(repo, args) {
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
