//! The extra repos, whose rhai-dotfiles directories are linked in by name.

import "fs" as fs;

/// Where each extra repo's rhai-dotfiles directory is linked, by the repo's name.
fn links_directory() {
    path::join(fs::scripts(), "local")
}

/// Link a repo's rhai-dotfiles directory into the extras as name.
fn add(name, rhai_dotfiles) {
    let linked = symlink::resolve(rhai_dotfiles);
    let entry = path::join(linked, "mod.rhai");
    if path::kind(entry) == () {
        throw `${entry} does not exist`;
    }
    fs::link(path::join(links_directory(), name), linked);
}

/// Each extra repo's name and root.
fn roots() {
    let roots = [];
    for link in directory::glob(path::join(links_directory(), "*")) {
        roots.push(#{ name: path::name(link), root: path::parent(symlink::resolve(link)) });
    }
    roots
}

/// The extra repo's updates, as its mod.rhai gives them with updates(root): its repo, and the
/// absolute path of each update's module by name, as core.rhai gives them.
fn updates(extra) {
    let entry = path::join(links_directory(), `${extra.name}/mod`);
    import entry as repo;
    repo::updates(extra.root)
}
