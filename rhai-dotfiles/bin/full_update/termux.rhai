//! Set up Termux.

import "fs" as fs;
import "log" as log;

private fn sshd_config() { "/data/data/com.termux/files/usr/etc/ssh/sshd_config" }
private fn sshd_config_text() { "PrintMotd no\nPasswordAuthentication no\nSubsystem sftp /data/data/com.termux/files/usr/libexec/sftp-server\n" }

fn command(name) {
    cli::command(name).about("Set up Termux")
}

fn prepare(repo, matches) {
    if process::find("termux-info") == () {
        return;
    }
    repo
}

fn run(repo) {
    let home = path::home();
    for config in [#{ name: ".termux", source: "termux" }, #{ name: "bin", source: "termux/bin" }] {
        let target = path::join(home, config.name);
        let source = path::join(repo, config.source);
        if fs::realpath(target) != source {
            log::log(log::INFO, "Linking configuration ...");
            fs::link(target, source);
        }
    }

    process::command("pkg", ["install", "-y", "openssh", "termux-services"]).run();
    process::command("sv-enable", ["sshd"]).run();

    if path::kind(sshd_config()) != () {
        log::log(log::INFO, "Linking sshd configuration ...");
        files::write(sshd_config(), sshd_config_text());
    }

    // yes | termux-setup-storage
    fs::link(path::join(home, "notes"), "/storage/emulated/0/Syncthing/default/notes");
    fs::link(path::join(home, "syncthing"), "/storage/emulated/0/Syncthing");
    fs::link(path::join(home, "download"), "/storage/emulated/0/Download");

    // symlinking wont work
    process::command("rsync", [
        "-a",
        "--delete",
        `${repo}/termux/shortcuts/`,
        path::join(home, ".shortcuts"),
    ]).run();

    process::command("sh", ["-c", "yes | pkg upgrade"]).run();
    process::command("sh", ["-c", "yes | pkg clean"]).run();

    files::touch(path::join(home, ".hushlogin"));
}
