//! Link the MIME types and the apps that open them.

import "fs" as fs;

fn command(name) {
    cli::command(name).about("Link the MIME types and the apps that open them")
}

fn prepare(repo, matches) {
    let home = path::home();
    let mimeapps = path::join(home, ".config/mimeapps.list");
    let mime_dir = path::join(home, ".local/share/mime");
    if process::find("update-mime-database") == () {
        fs::delete(mimeapps);
        fs::delete(mime_dir);
        return;
    }
    #{ repo: repo, mimeapps: mimeapps, mime_dir: mime_dir }
}

fn run(plan) {
    let repo = plan.repo;
    let mimeapps = plan.mimeapps;
    let mime_dir = plan.mime_dir;

    fs::link(mimeapps, path::join(repo, "mimeapps/mimeapps.list"));

    let packages = path::join(mime_dir, "packages");
    let source = path::join(repo, "shared-mime-info/packages");
    if fs::realpath(packages) != source {
        if path::kind(fs::realpath(packages)) == "directory" {
            throw `${packages} unexpectedly exists`;
        }
        fs::link(packages, source);
    }
    process::command("update-mime-database", [mime_dir]).allow_failure().run();
}
