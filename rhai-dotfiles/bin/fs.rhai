//! The dotfiles checkout, and links into it.

/// The directory of cli.rhai.
fn scripts() {
    path::parent(symlink::resolve(script::path()))
}

/// The dotfiles checkout, which cli.rhai is in as rhai-dotfiles/bin/cli.rhai.
fn dotfiles() {
    path::parent(path::parent(scripts()))
}

/// The user's own bin, ~/.local/bin.
fn local_bin() {
    path::join(path::home(), ".local/bin")
}

/// What the dotfiles keep for this machine alone, outside of git.
fn dotfiles_local() {
    path::join(dotfiles(), ".local")
}

/// The dotfiles' bin, which PATH has: links to what this machine runs.
fn dotfiles_local_bin() {
    path::join(dotfiles_local(), "bin")
}

/// The zsh completions of a command, where zsh's fpath has them.
fn zsh_completions(command) {
    path::join(dotfiles_local(), `zcomp/_${command}`)
}

/// Where the dotfiles keep AppImages, each app's in a directory of the app's name.
fn appimages() {
    path::join(dotfiles_local(), "appimage")
}

/// The path with every symlink followed, or as it is if nothing is there.
fn realpath(path) {
    try {
        return symlink::resolve(path);
    } catch {
        return path;
    }
}

/// Deletes a file, a symlink, or a directory and all that is in it.
fn delete(path) {
    if path::kind(path) == "directory" {
        directory::delete(path);
    } else {
        files::delete(path);
    }
}

/// Makes the path a symlink to the target, in place of what is there.
fn link(path, target) {
    if path::kind(path) == "symlink" && symlink::target(path) == target {
        return;
    }
    delete(path);
    directory::create(path::parent(path));
    symlink::create(path, target);
}

/// Where PATH has the program, leaving out one directory.
fn which_outside(program, excluded) {
    let directories = env::get("PATH") ?? "";
    for directory in directories.split(":") {
        if directory == "" || realpath(directory) == realpath(excluded) {
            continue;
        }
        let candidate = path::join(directory, program);
        let file = realpath(candidate);
        if path::kind(file) == "file" && (files::mode(file) & 0o111) != 0 {
            return candidate;
        }
    }
    ()
}
