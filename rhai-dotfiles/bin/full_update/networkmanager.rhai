//! Install the NetworkManager dispatcher scripts.

const TARGET_DIR = "/etc/NetworkManager/dispatcher.d";

fn prepare(repo, args) {
    if process::find("nmcli") == () {
        return;
    }
    #{ repo: repo }
}

fn run(plan) {
    let repo = plan.repo;

    for source in directory::list(path::join(repo, "networkmanager/dispatcher.d")) {
        let target = path::join(global::TARGET_DIR, path::name(source));
        // Not 0 either if there is no target yet.
        let compared = process::command("diff", [source, target])
            .stdout(process::DISCARD)
            .stderr(process::DISCARD)
            .allow_failure()
            .run();
        if compared.exit_code != 0 {
            print(`Syncing ${target}`);
            process::command("sudo", ["mkdir", "-p", global::TARGET_DIR]).run();
            process::command("sudo", ["cp", source, target]).run();
        }
        if files::owner(target) != "root" || files::group(target) != "root" {
            process::command("sudo", ["chown", "root:root", target]).run();
        }
    }
}
