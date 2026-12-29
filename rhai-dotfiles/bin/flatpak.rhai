//! Flatpak apps and what they may use.

import "text" as text;

fn list_installed() {
    let listed = process::command("flatpak", ["list", "--app", "--columns=application"])
        .stderr(process::DISCARD)
        .allow_failure()
        .capture();
    if listed.exit_code != 0 {
        return [];
    }
    listed.stdout_lines().map(|line| text::trimmed(line)).filter(|app| app != "")
}

fn is_running(app) {
    process::command("flatpak", ["ps", "--columns=application"]).capture()
        .stdout_lines()
        .some(|running| text::trimmed(running) == app)
}

/// Where the app keeps its settings.
fn settings(app) {
    path::join(path::home(), `.var/app/${app}/config`)
}

/// What the app may use of a kind, such as "filesystems" or "sockets".
fn permissions(app, kind) {
    let shown = process::command("flatpak", ["info", "--show-permissions", "--user", app])
        .stderr(process::DISCARD)
        .allow_failure()
        .capture();
    let permissions = [];
    if shown.exit_code != 0 {
        return permissions;
    }
    for line in shown.stdout_lines() {
        let setting = text::trimmed(line).split("=", 2);
        if setting.len() == 2 && setting[0] == kind {
            permissions += setting[1].split(";").map(|value| text::trimmed(value)).filter(|value| value != "");
        }
    }
    permissions
}

fn add_remote(remote, url) {
    process::command("flatpak", ["remote-add", "--user", "--if-not-exists", remote, url]).run();
}

fn install(remote, app) {
    process::command("flatpak", ["install", "-y", "--user", remote, app]).run();
}

/// What an environment variable of the app is overridden to, or () when it is not.
fn overridden_environment(app, name) {
    let shown = process::command("flatpak", ["override", "--user", "--show", app]).capture();
    let assignment = `${name}=`;
    for line in shown.stdout_lines() {
        if line.starts_with(assignment) {
            return line.sub_string(assignment.len());
        }
    }
    ()
}

fn override_environment(app, name, value) {
    process::command("flatpak", ["override", "--user", app, `--env=${name}=${value}`]).run();
}

fn override_filesystem(app, path) {
    process::command("flatpak", ["override", "--user", app, `--filesystem=${path}`]).run();
}

fn override_socket(app, socket) {
    process::command("flatpak", ["override", "--user", app, `--socket=${socket}`]).run();
}
