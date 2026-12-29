//! Link the ghostty configuration.

import "fs" as fs;
import "log" as log;

fn command(name) {
    cli::command(name).about("Link the ghostty configuration")
}

fn prepare(repo, matches) {
    let on_macos = host::os() == "macos";
    let target = path::join(
        path::home(),
        if on_macos { "Library/Application Support/com.mitchellh.ghostty" } else { ".config/ghostty" },
    );
    let installed = if on_macos {
        path::kind("/Applications/Ghostty.app") != ()
    } else {
        process::find("ghostty") != ()
    };
    if !installed {
        fs::delete(target);
        return;
    }
    #{ repo: repo, target: target, on_macos: on_macos }
}

fn run(plan) {
    let repo = plan.repo;
    let target = plan.target;
    let on_macos = plan.on_macos;

    let source = path::join(repo, "ghostty");
    if fs::realpath(target) != source {
        log::log(log::INFO, "Linking configuration ...");
        fs::link(target, source);
    }
    let config_local = path::join(source, "config-local");
    if on_macos {
        files::write(config_local, "config-file = config-macos\n");
    } else {
        files::delete(config_local);
    }
}
