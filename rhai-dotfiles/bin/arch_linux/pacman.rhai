//! Pacman's packages.

// What "pacman -T" exits with if some dependencies are not satisfied.
private fn unsatisfied_exit_code() { 127 }

fn installed() {
    process::command("pacman", ["-Qq"]).capture().stdout_lines()
}

fn explicitly_installed() {
    process::command("pacman", ["-Qqe"]).capture().stdout_lines()
}

/// The dependencies that no installed package provides.
fn unsatisfied(dependencies) {
    let arguments = ["-T", "--"];
    arguments += dependencies;
    let tested = process::command("pacman", arguments).allow_failure().capture();
    if tested.exit_code != 0 && tested.exit_code != unsatisfied_exit_code() {
        throw `pacman -T exited with ${tested.exit_code}`;
    }
    tested.stdout_lines()
}

/// Installs packages, with more options such as "--asdeps".
fn install(packages, options) {
    let arguments = ["pacman", "-S", "--needed", "--overwrite", "*"];
    arguments += options;
    arguments.push("--");
    arguments += packages;
    process::command("sudo", arguments).run();
}

/// Marks packages as "--asexplicit" or "--asdeps".
fn set_reason(packages, reason) {
    let arguments = ["pacman", "-D", reason, "--"];
    arguments += packages;
    process::command("sudo", arguments).run();
}
