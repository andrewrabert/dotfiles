//! Link the scripts this machine uses into the dotfiles bin.

import "appimage" as appimage;
import "extras" as extras;
import "fs" as fs;
import "full_update/jpegli" as jpegli;
import "machine" as machine;

/// The script directories that only some hosts use.
fn host_directories(hostname) {
    switch hostname {
        "aweber" => ["scripts/mcp"],
        "mars" | "sol" => ["scripts/media"],
        "phobos" => ["scripts/mcp", "scripts/media"],
        _ => [],
    }
}

/// Where scripts come from: a later source overrides an earlier one.
fn collect_sources(primary, extra_roots, hostname, dest) {
    let sources = [path::join(primary, `scripts/hosts/${hostname}`)];
    for extra in extra_roots {
        sources.push(path::join(extra.root, `scripts/hosts/${hostname}`));
    }
    for scripts in directory::list(path::join(primary, "scripts/commands")) {
        if fs::which_outside(path::name(scripts), dest) != () {
            sources.push(scripts);
        }
    }
    sources.push(path::join(primary, "scripts/terminal"));
    for extra in extra_roots {
        sources.push(path::join(extra.root, "scripts/terminal"));
    }
    for host_directory in host_directories(hostname) {
        sources.push(path::join(primary, host_directory));
    }
    sources
}

/// The script, or what it is a symlink to.
fn link_target(script) {
    if path::kind(script) == "symlink" {
        path::join(path::parent(script), symlink::target(script))
    } else {
        script
    }
}

/// What each name in the bin links to: what was installed into the dotfiles, then the scripts, which override it.
fn collect_links(sources) {
    let links = appimage::installed();
    let cjpegli = jpegli::built_cjpegli();
    if cjpegli != () {
        links["cjpegli"] = cjpegli;
    }
    for source in sources {
        let scripts = switch path::kind(fs::realpath(source)) {
            "directory" => directory::list(source),
            () => [],
            _ => [source],
        };
        for script in scripts {
            links[path::name(script)] = link_target(script);
        }
    }
    links
}

fn main() {
    let primary = fs::dotfiles();
    let dest = fs::dotfiles_local_bin();
    directory::create(dest);

    let links = collect_links(collect_sources(primary, extras::roots(), machine::name(), dest));
    for link in directory::list(dest) {
        if !(path::name(link) in links) {
            files::delete(link);
        }
    }
    for name in links.keys() {
        fs::link(path::join(dest, name), links[name]);
    }
    fs::link(path::join(primary, ".bin"), dest);
}
