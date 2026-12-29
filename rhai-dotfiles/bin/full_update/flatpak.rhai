//! Update the flatpak apps.

import "log" as log;

private fn flathub_url() { "https://flathub.org/repo/flathub.flatpakrepo" }

fn prepare(repo, args) {
    if process::find("flatpak") == () {
        return;
    }
    #{}
}

fn run(plan) {
    for install_type in ["--user", "--system"] {
        log::log(log::INFO, `flatpak: ${install_type}`);
        for arguments in [
            ["remote-add", install_type, "--if-not-exists", "flathub", flathub_url()],
            ["update", install_type, "--assumeyes"],
            // flatpak repair --user
            ["uninstall", "--unused", install_type, "--assumeyes"],
        ] {
            process::command("flatpak", arguments).allow_failure().run();
        }
    }
}
