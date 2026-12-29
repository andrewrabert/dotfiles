//! Configure KDE Plasma.

import "fs" as fs;
import "kde/kconfig" as kconfig;
import "log" as log;
import "machine" as machine;
import "text" as text;

/// The programs that keys start.
fn global_shortcuts(hostname, dotfiles) {
    switch hostname {
        "lounge-htpc" => [
            #{
                name: "Lounge HTPC Brightness Max",
                exec: "lounge-htpc-brightness-max.sh",
                shortcut: "Back",
            },
            #{
                name: "Lounge HTPC Brightness Min",
                exec: "lounge-htpc-brightness-min.sh",
                shortcut: "Home Page",
            },
            #{
                name: "Lounge HTPC Power Toggle",
                exec: "lounge-htpc-power-toggle.sh",
                shortcut: "Menu",
            },
            #{
                name: "Lounge HTPC Volume Down",
                exec: "lounge-htpc-volume-down.sh",
                shortcut: "Volume Down",
            },
            #{
                name: "Lounge HTPC Volume Mute Toggle",
                exec: "lounge-htpc-volume-mute-toggle.sh",
                shortcut: "Volume Mute",
            },
            #{
                name: "Lounge HTPC Volume Up",
                exec: "lounge-htpc-volume-up.sh",
                shortcut: "Volume Up",
            },
        ],
        "mars" | "phobos" => [
            #{
                name: "Center and scale the focused window",
                exec: `${dotfiles}/kde/kde-center-scaled`,
                shortcut: "Meta+Shift+C",
            },
            #{
                name: "Toggle tmux-scratchpad",
                exec: `${dotfiles}/kde/kde-toggle-tmux-scratchpad`,
                shortcut: "Meta+Return",
            },
            #{
                name: "Toggle Obsidian",
                exec: `${dotfiles}/kde/kde-toggle-obsidian`,
                shortcut: "Meta+n",
            },
        ],
        _ => [],
    }
}

/// The path of each shortcut's desktop file: after its program, and numbered if others run the same.
fn desktop_files(shortcuts) {
    let programs = shortcuts.map(|shortcut| path::name(shortcut.exec.split(" ", 2)[0]));
    let applications = path::join(path::data(), "applications");
    let desktop_files = [];
    for (program, index) in programs {
        let id = if programs.filter(|other| other == program).len() > 1 {
            let number = programs.extract(0, index + 1).filter(|other| other == program).len();
            `${program}-${number}`
        } else {
            program
        };
        desktop_files.push(path::join(applications, `net.local.dotfiles.${id}.desktop`));
    }
    desktop_files
}

fn write_desktop_file(desktop_file, shortcut) {
    directory::create(path::parent(desktop_file));
    files::write(desktop_file, `[Desktop Entry]
Exec=${shortcut.exec}
Name=${shortcut.name}
NoDisplay=true
StartupNotify=false
Type=Application
X-KDE-GlobalAccel-CommandShortcut=true
`);
}

fn warn_if_logout_needed() {
    let runtime = "";
    try {
        runtime = path::runtime();
    } catch {
        runtime = `/run/user/${user::current().uid}`;
    }
    let pid_file = path::join(runtime, "kde-shortcuts-kwin-pid");

    let current_pid = "";
    if process::find("pgrep") != () {
        let found = process::command("pgrep", ["-x", "kwin_wayland"]).allow_failure().capture();
        current_pid = text::trimmed(found.stdout);
    }
    let stored_pid = if path::kind(pid_file) != () { text::trimmed(files::read(pid_file)) } else { "" };
    if current_pid == "" {
        return;
    }
    if current_pid != stored_pid {
        files::write(pid_file, current_pid);
    }
    if current_pid == stored_pid || stored_pid == "" {
        log::log(log::WARN, "Logout required to load updated shortcuts.");
    }
}

fn configure_kde(hostname, dotfiles) {
    // Each setting is [file, groups, key, value].
    for setting in [
        ["kwinrc", ["org.kde.kdecoration2"], "ButtonsOnLeft", "FS"],
        ["kwinrc", ["org.kde.kdecoration2"], "ShowToolTips", "false"],
        ["kwinrc", ["Plugins"], "dialogparentEnabled", "false"],
        ["kdesurc", ["super-user-command"], "super-user-command", "sudo"],
        ["kuriikwsfilterrc", ["General"], "DefaultWebShortcut", "google"],
        ["kuriikwsfilterrc", ["General"], "EnableWebShortcuts", "true"],
        ["kuriikwsfilterrc", ["General"], "KeywordDelimiter", ":"],
        ["kuriikwsfilterrc", ["General"], "PreferredWebShortcuts", "google,youtube,wikit,yahoo,wikipedia"],
        ["kuriikwsfilterrc", ["General"], "UsePreferredWebShortcutsOnly", "false"],
        ["dolphinrc", ["KDE"], "AnimationDurationFactor", "0"],
        ["dolphinrc", ["MainWindow"], "MenuBar", "Disabled"],
        ["dolphinrc", ["General"], "OpenNewTabAfterLastTab", "true"],
        ["dolphinrc", ["General"], "ShowFullPath", "true"],
        ["kglobalshortcutsrc", ["kwin"], "Window Above Other Windows", "Meta+A,,Keep Window Above Others"],
        ["kglobalshortcutsrc", ["kwin"], "Window Fullscreen", "Meta+Shift+F,,Make Window Fullscreen"],
        ["kglobalshortcutsrc", ["kwin"], "Window Maximize", "Meta+PgUp\tMeta+F,Meta+PgUp,Maximize Window"],
        ["kglobalshortcutsrc", ["kwin"], "Window Move Center", "Meta+C,,Move Window to the Center"],
        ["kglobalshortcutsrc", ["plasmashell"], "activate application launcher", "Alt+F1,Meta\tAlt+F1,Activate Application Launcher"],
        ["kglobalshortcutsrc", ["services", "org.kde.krunner.desktop"], "_launch", "Search\tAlt+F2\tMeta+Space"],
    ] {
        kconfig::kwriteconfig6(setting[0], setting[1], setting[2], setting[3]);
    }

    let shortcuts = global_shortcuts(hostname, dotfiles);
    let wanted = desktop_files(shortcuts);
    for (shortcut, index) in shortcuts {
        write_desktop_file(wanted[index], shortcut);
    }
    for (shortcut, index) in shortcuts {
        let service = path::name(wanted[index]);
        kconfig::kwriteconfig6("kglobalshortcutsrc", ["services", service], "_launch", shortcut.shortcut);
    }

    warn_if_logout_needed();

    for installed in directory::glob(path::join(path::data(), "applications/net.local.dotfiles.*.desktop")) {
        if !(installed in wanted) {
            files::delete(installed);
        }
    }
}

fn command(name) {
    cli::command(name).about("Configure KDE Plasma")
}

fn prepare(repo, matches) {
    if process::find("plasmashell") == () {
        return;
    }
    repo
}

fn run(repo) {
    let hostname = machine::name();
    let source = path::join(repo, `kde/applications_host/${hostname}`);
    let user_applications = path::join(path::data(), "applications");
    let target = path::join(user_applications, "dotfiles-localhost");
    if path::kind(source) != () {
        directory::create(target);
        process::command("rsync", ["-avq", "--delete", `${source}/`, target]).run();
    } else {
        fs::delete(target);
    }
    directory::create(user_applications);
    process::command("update-desktop-database", [user_applications]).run();
    configure_kde(hostname, repo);
}
