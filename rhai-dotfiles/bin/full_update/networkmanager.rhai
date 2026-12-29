//! Install the NetworkManager dispatcher scripts.

import "log" as log;

private fn target_dir() { "/etc/NetworkManager/dispatcher.d" }

fn command(name) {
    cli::command(name).about("Install the NetworkManager dispatcher scripts")
}

fn prepare(repo, matches) {
    if process::find("nmcli") == () {
        return;
    }
    #{ repo: repo }
}

fn run(plan) {
    let repo = plan.repo;

    for source in directory::list(path::join(repo, "networkmanager/dispatcher.d")) {
        let target = path::join(target_dir(), path::name(source));
        // Not 0 either if there is no target yet.
        let compared = process::command("diff", [source, target])
            .stdout(process::DISCARD)
            .stderr(process::DISCARD)
            .allow_failure()
            .run();
        if compared.exit_code != 0 {
            log::log(log::INFO, `Syncing ${target}`);
            process::command("sudo", ["mkdir", "-p", target_dir()]).run();
            process::command("sudo", ["cp", source, target]).run();
        }
        if files::owner(target) != "root" || files::group(target) != "root" {
            process::command("sudo", ["chown", "root:root", target]).run();
        }
    }
}
