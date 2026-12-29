//! Update sol's services.

import "fs" as fs;
import "log" as log;
import "machine" as machine;

fn command(name) {
    cli::command(name).about("Update sol's services")
}

fn prepare(repo, matches) {
    if machine::name() != "sol" {
        return;
    }
    repo
}

fn run(repo) {
    let home = path::home();
    let target = path::join(home, ".config/systemd");
    let source = path::join(repo, "systemd");
    if fs::realpath(target) != source {
        fs::link(target, source);
    }

    process::command("git-auto-update", [path::join(home, "src/nullsum/ar/sol-docker")]).run();
    process::command("sol-docker", ["pull"]).run();
    process::command("sol-repotool", ["update"]).run();

    log::log(log::INFO, ":: Generating NVIDIA CDI spec");
    process::command("sudo", ["nvidia-ctk", "cdi", "generate", "--output=/etc/cdi/nvidia.yaml"]).run();
}
