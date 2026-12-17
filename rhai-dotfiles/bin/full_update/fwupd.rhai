//! List the firmware updates.

fn prepare(repo, args) {
    if process::find("fwupdmgr") == () {
        return;
    }
    #{}
}

fn run(plan) {
    process::command("sudo", ["fwupdmgr", "refresh", "--force"]).allow_failure().run();
    // captured to disable upload question
    let updates = process::command("sudo", ["fwupdmgr", "get-updates"]).allow_failure().capture();
    terminal::write(updates.stdout);
}
