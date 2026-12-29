//! Have each synced folder ignore what the ignore file synced inside it says.

import "log" as log;

private fn stignore_include() {
    [
    #{ folder: "syncthing/default", include: ".syncthing/ignore_default_folder.txt" },
    #{ folder: "storage/shared", include: "syncthing/default/.syncthing/ignore_android.txt" },
]
}

fn command(name) {
    cli::command(name).about("Have each synced folder ignore what the ignore file synced inside it says")
}

fn prepare(repo, matches) {
    let synced = [];
    for ignored in stignore_include() {
        let folder = path::join(path::home(), ignored.folder);
        if path::kind(path::join(folder, ".stfolder")) != () {
            synced.push(#{ stignore: path::join(folder, ".stignore"), contents: "#include " + ignored.include + "\n" });
        }
    }
    if synced.is_empty() {
        return;
    }
    #{ synced: synced }
}

fn run(plan) {
    let synced = plan.synced;

    for wanted in synced {
        if path::kind(wanted.stignore) == () || files::read(wanted.stignore) != wanted.contents {
            log::log(log::INFO, `Writing ${wanted.stignore}`);
            files::write(wanted.stignore, wanted.contents);
        }
    }
}
