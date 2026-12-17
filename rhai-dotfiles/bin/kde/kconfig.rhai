//! KDE's configuration files.

/// Sets a key, and has the running programs read it.
fn kwriteconfig6(file, groups, key, value) {
    let arguments = ["--file", file];
    for group in groups {
        arguments += ["--group", group];
    }
    arguments += ["--key", key, "--notify", value];
    process::command("kwriteconfig6", arguments).run();
}
