//! Launch krita without its splash screen.

import "log" as log;
import "text" as text;

private fn wmclass() { "org.kde.krita" }

/// The desktop files of krita in a directory, its main one first.
fn krita_desktop_files(applications) {
    let found = [];
    let main_file = path::join(applications, `${wmclass()}.desktop`);
    if path::kind(main_file) != () {
        found.push(main_file);
    }
    found += directory::glob(path::join(applications, `${wmclass()}.*.desktop`));
    found
}

fn inject_nosplash(content) {
    let launcher = `${wmclass()} `;
    let injected = "";
    let modified = false;
    for line in text::trimmed(content).split("\n") {
        if line.starts_with("Exec=") && !line.contains("--nosplash") {
            let at = line.index_of(launcher);
            if at < 0 {
                throw "fail to add --nosplash";
            }
            line = `${line.sub_string(0, at)}${wmclass()} --nosplash ${line.sub_string(at + launcher.len())}`;
            modified = true;
        }
        injected += line + "\n";
    }
    if !modified {
        throw "could not find Exec line";
    }
    injected
}

fn command(name) {
    cli::command(name).about("Launch krita without its splash screen")
}

fn prepare(repo, matches) {
    let sources = [];
    if process::find("flatpak") != () {
        for exports in [
            path::join(path::data(), "flatpak/exports/share/applications"),
            "/var/lib/flatpak/exports/share/applications",
        ] {
            // Without its main desktop file, krita is not installed there.
            if path::kind(path::join(exports, `${wmclass()}.desktop`)) != () {
                sources += krita_desktop_files(exports);
            }
        }
    }
    let names = sources.map(|source| path::name(source));

    let applications = path::join(path::data(), "applications");
    let stale = krita_desktop_files(applications).filter(|installed| !(path::name(installed) in names));
    if sources.is_empty() && stale.is_empty() {
        return;
    }
    #{ sources: sources, applications: applications, stale: stale }
}

fn run(plan) {
    let sources = plan.sources;
    let applications = plan.applications;
    let stale = plan.stale;

    let changed = 0;
    directory::create(applications);
    for source in sources {
        let content = inject_nosplash(files::read(source));
        let target = path::join(applications, path::name(source));
        if path::kind(target) != () && files::read(target) == content {
            continue;
        }
        files::write(target, content);
        changed += 1;
    }
    for installed in stale {
        files::delete(installed);
        changed += 1;
    }
    if changed > 0 {
        log::log(log::INFO, `updated ${changed} krita desktop files`);
        process::command("update-desktop-database", []).run();
    }
}
