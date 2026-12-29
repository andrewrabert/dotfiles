//! Give the titlebars of some applications the colors of their windows.
//!
//! Each gets a KDE color scheme per mode, and a KWin rule that applies the one for the current mode.

import "log" as log;
import "text" as text;

// #fcfcfc, dimmed to 40%.
private fn dark_inactive() { "#646464" }

fn titlebars() {
    let terminal_colors = #{
        Dark: #{
            active: #{ background: "#181818", foreground: "#7e7e7e" },
            inactive: #{ background: "#181818", foreground: "#7e7e7e" },
        },
        Light: #{
            active: #{ background: "#ffffff" },
            inactive: #{ background: "#ffffff" },
        },
    };
    [
        #{
            name: "Element",
            windows: [
                #{ description: "Element", wmclass: "element" },
                #{ description: "Element", wmclass: "im.riot.Riot" },
            ],
            colors: #{
                Dark: #{
                    active: #{ background: "#181a1d" },
                    inactive: #{ background: "#181a1d", foreground: dark_inactive() },
                },
                Light: #{
                    active: #{ background: "#ffffff" },
                    inactive: #{ background: "#ffffff" },
                },
            },
        },
        #{
            name: "Terminal",
            windows: [
                #{ description: "ghostty", wmclass: "ghostty" },
                #{ description: "tmux-scratchpad", wmclass: "dotfiles.andrewrabert.tmux-scratchpad" },
            ],
            colors: terminal_colors,
        },
        #{
            name: "Ghostty",
            windows: [
                #{
                    description: "com.mitchellh.ghostty",
                    wmclass: "ghostty com.mitchellh.ghostty",
                    wmclasscomplete: "true",
                },
            ],
            colors: terminal_colors,
        },
        #{
            name: "Obsidian",
            windows: [#{ description: "Obsidian", wmclass: "obsidian" }],
            colors: #{
                Dark: #{
                    active: #{ background: "#393939" },
                    inactive: #{ background: "#2a2a2a", foreground: dark_inactive() },
                },
            },
        },
        #{
            name: "Signal",
            windows: [
                #{ description: "Signal", wmclass: "signal" },
                #{ description: "Signal", wmclass: "org.signal.Signal" },
            ],
            colors: #{
                Dark: #{
                    active: #{ background: "#191919" },
                    inactive: #{ background: "#191919", foreground: dark_inactive() },
                },
            },
        },
        #{
            name: "Lemonade",
            windows: [#{ description: "Lemonade App", wmclass: "chrome-localhost__lemonade-Default" }],
            colors: #{
                Dark: #{
                    active: #{ background: "#000000" },
                    inactive: #{ background: "#000000", foreground: dark_inactive() },
                },
            },
        },
        #{
            name: "Firefox",
            windows: [#{ description: "Mozilla Firefox", wmclass: "firefox" }],
            colors: #{
                Dark: #{
                    active: #{ background: "#2e2e32" },
                    inactive: #{ background: "#222226", foreground: dark_inactive() },
                },
            },
        },
    ]
}

fn kde_format() {
    ini::format().separators(["="]).comments(["#"]).inline_comments(false).blank_lines_between_sections(1)
}

/// "#181a1d" as KDE writes it: "24,26,29".
fn kde_color(color) {
    let channels = [1, 3, 5].map(|start| parse_int(color.sub_string(start, 2), 16));
    `${channels[0]},${channels[1]},${channels[2]}`
}

/// Breeze, with the titlebar's colors in its header.
fn color_scheme(titlebar, mode) {
    let scheme = kde_format().parse(files::read(`/usr/share/color-schemes/Breeze${mode}.colors`));
    let colors = titlebar.colors[mode];
    for header in [
        #{ section: "Colors:Header", colors: colors.active },
        #{ section: "Colors:Header][Inactive", colors: colors.inactive },
    ] {
        if header.colors.background != () {
            scheme.set(header.section, "BackgroundNormal", kde_color(header.colors.background));
        }
        if header.colors.foreground != () {
            scheme.set(header.section, "ForegroundNormal", kde_color(header.colors.foreground));
        }
    }
    scheme.remove_section("General");
    scheme.set("General", "ColorScheme", `Application${titlebar.name}`);
    scheme.set("General", "Name", `Application - ${titlebar.name}`);
    kde_format().text(scheme)
}

/// Whether the file had to change.
fn write_if_changed(path, contents) {
    if path::kind(path) != () && files::read(path) == contents {
        return false;
    }
    files::write_atomic(path, contents);
    true
}

/// Dark, unless the desktop says otherwise.
fn current_mode() {
    if process::find("dbus-send") == () {
        return "Dark";
    }
    let reply = process::command("dbus-send", [
        "--session",
        "--print-reply",
        "--dest=org.freedesktop.portal.Desktop",
        "/org/freedesktop/portal/desktop",
        "org.freedesktop.portal.Settings.Read",
        "string:org.freedesktop.appearance",
        "string:color-scheme",
    ]).stderr(process::DISCARD).allow_failure().capture();
    let preference = regex::compile("uint32 (\\d+)").captures(reply.stdout);
    if preference != () && preference.group(1) != "1" { "Light" } else { "Dark" }
}

/// The name of the rule for a window class.
fn rule_for(rules, wmclass) {
    for rule in rules.sections() {
        if rule != "General" && rules.get(rule, "wmclass") == wmclass {
            return rule;
        }
    }
    ()
}

/// Points the rules of a titlebar's windows at its color scheme, giving their names.
///
/// Called on the rules, as rules.set_rules(titlebar, mode), so that it changes them.
fn set_rules(titlebar, mode) {
    let names = [];
    for window in titlebar.windows {
        // Each setting is [key, value].
        let settings = [
            ["Description", `Application settings for ${window.description}`],
            ["decocolor", `Titlebar - ${titlebar.name} (${mode})`],
            ["decocolorrule", "2"],
            ["wmclass", window.wmclass],
            ["wmclassmatch", "1"],
        ];
        if window.wmclasscomplete != () {
            settings.push(["wmclasscomplete", window.wmclasscomplete]);
        }

        let name = rule_for(this, window.wmclass);
        if name != () {
            let existing = this.keys(name);
            let wanted = settings.map(|setting| setting[0]);
            existing.sort();
            wanted.sort();
            if existing != wanted {
                log::log(log::WARN, `Rule for ${window.wmclass} has different keys, so it is not updated: it has ${existing}, not ${wanted}`);
                names.push(name);
                continue;
            }
        } else {
            name = uuid::random();
        }
        names.push(name);
        for setting in settings {
            this.set(name, setting[0], setting[1]);
        }
    }

    let other_mode = if mode == "Dark" { "Light" } else { "Dark" };
    if other_mode in titlebar.colors {
        let outdated = `Titlebar - ${titlebar.name} (${other_mode})`;
        for rule in this.sections() {
            if rule != "General" && this.get(rule, "decocolor") == outdated {
                this.remove_section(rule);
            }
        }
    }
    names
}

/// The number of rules the titlebars need, if the file had to change.
fn sync_rules(path, titlebars, mode) {
    let before = if path::kind(path) != () { files::read(path) } else { "" };
    let rules = kde_format().parse(before);
    let listed = rules.get("General", "rules") ?? "";
    rules.set("General", "rules", listed);

    let managed = [];
    for titlebar in titlebars {
        if mode in titlebar.colors {
            managed += rules.set_rules(titlebar, mode);
        }
    }

    let sections = rules.sections();
    let candidates = listed.split(",").map(|name| text::trimmed(name));
    candidates += managed;
    let names = [];
    for name in candidates {
        if name in sections && !(name in names) {
            names.push(name);
        }
    }
    let list = "";
    for name in names {
        list = if list == "" { name } else { `${list},${name}` };
    }
    rules.set("General", "rules", list);
    rules.set("General", "count", `${names.len()}`);

    if write_if_changed(path, kde_format().text(rules)) { managed.len() } else { () }
}

fn command(name) {
    cli::command(name).about("Give the titlebars of some applications the colors of their windows")
}

fn prepare(repo, matches) {
    if process::find("plasmashell") == () {
        return;
    }
    repo
}

fn run(repo) {
    let mode = current_mode();
    let schemes = path::join(path::data(), "color-schemes");
    directory::create(schemes);

    let wanted = [];
    let schemes_changed = false;
    for titlebar in titlebars() {
        for scheme_mode in ["Dark", "Light"] {
            if scheme_mode in titlebar.colors {
                let scheme = path::join(schemes, `Titlebar - ${titlebar.name} (${scheme_mode}).colors`);
                wanted.push(scheme);
                if write_if_changed(scheme, color_scheme(titlebar, scheme_mode)) {
                    schemes_changed = true;
                }
            }
        }
    }
    for source in directory::glob(path::join(repo, "kde/color-schemes/Dotfiles - *.colors")) {
        let scheme = path::join(schemes, path::name(source));
        wanted.push(scheme);
        if write_if_changed(scheme, files::read(source)) {
            schemes_changed = true;
        }
    }
    for pattern in ["Titlebar - *.colors", "Dotfiles - *.colors"] {
        for scheme in directory::glob(path::join(schemes, pattern)) {
            if !(scheme in wanted) {
                files::delete(scheme);
                log::log(log::INFO, `Removed ${scheme}`);
                schemes_changed = true;
            }
        }
    }
    if schemes_changed {
        process::command("dbus-send", [
            "--type=signal",
            "/KGlobalSettings",
            "org.kde.KGlobalSettings.notifyChange",
            "int32:2",
            "int32:0",
        ]).allow_failure().run();
    }

    let rules = path::join(path::config(), "kwinrulesrc");
    let count = sync_rules(rules, titlebars(), mode);
    if count != () {
        process::command("kwriteconfig6", [
            "--notify",
            "--file",
            "kwinrulesrc",
            "--group",
            "General",
            "--key",
            "count",
            `${count}`,
        ]).allow_failure().run();
    }
    process::command("dbus-send", [
        "--type=method_call",
        "--dest=org.kde.KWin",
        "/KWin",
        "org.kde.KWin.reconfigure",
    ]).allow_failure().run();
}
