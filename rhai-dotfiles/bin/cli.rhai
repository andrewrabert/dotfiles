//! Commands of the dotfiles.

import "commands/link_bin" as link_bin;
import "core" as core;
import "extras" as extras;
import "fs" as fs;
import "log" as log;
import "update" as update;

/// Runs one public update by itself, with no flags, unless it is not for this machine.
fn run_update(name) {
    let module_path = core::updates().updates[name];
    import module_path as update;
    let plan = update::prepare(fs::dotfiles(), update::command(name).try_get_matches_from([]));
    if plan != () {
        update::run(plan);
    }
}

fn update_command(matches) {
    let pattern = matches.get_one("pattern");
    let named = matches.subcommand();
    let skip = (matches.get_many("skip") ?? []).map(|skipped| regex::compile(skipped));
    if named != () && (pattern != () || !skip.is_empty() || matches.get_flag("list")) {
        throw `${named[0]} runs by itself: it takes no PATTERN, --skip nor --list`;
    }
    if !matches.get_flag("list") {
        return update::main(skip, pattern, named);
    }
    if pattern != () {
        throw "--list takes no PATTERN";
    }
    update::list_steps(skip);
}

/// The update command: every update, those a pattern matches, or one by name with the flags it alone takes.
fn update_declaration() {
    let declaration = cli::command("update")
        .about("Run every update, or the one named with its own flags")
        .arg(cli::arg("skip")
            .long("skip")
            .value_name("REGEX")
            .help("Skip updates whose path matches, e.g. '^private/'")
            .action(cli::APPEND))
        .arg(cli::arg("list")
            .long("list")
            .short('l')
            .help("List the path of each update that would run, in order")
            .action(cli::SET_TRUE))
        .arg(cli::arg("pattern")
            .value_name("PATTERN")
            .help("Run only updates whose path matches this regex, e.g. '^public/60-'"));
    for named in update::commands() {
        declaration = declaration.subcommand(named);
    }
    declaration
}

/// The dotfiles command line.
fn command() {
    cli::command("dotfiles")
        .about("Set up this machine from the dotfiles")
        .subcommand_required(true)
        .arg_required_else_help(true)
        .arg(cli::arg("log-level")
            .long("log-level")
            .value_name("LEVEL")
            .help("Show only log messages of this level and above: debug, info, warn or error [default: info]"))
        .subcommand(cli::command("kde").about("Configure KDE Plasma"))
        .subcommand(cli::command("kde-color-schemes").about("Generate per-app titlebar colors"))
        .subcommand(cli::command("krita").about("Launch krita without splash"))
        .subcommand(cli::command("link-bin").about("Link dotfiles scripts into the dotfiles bin"))
        .subcommand(cli::command("macos").about("Install expected homebrew packages"))
        .subcommand(cli::command("syncthing").about("Write .stignore includes"))
        .subcommand(cli::command("add-extra")
            .about("Link a repo's rhai-dotfiles directory, so update runs its updates too")
            .arg(cli::arg("name")
                .value_name("NAME")
                .help("What to call the repo, such as private")
                .required(true))
            .arg(cli::arg("path")
                .value_name("PATH")
                .help("Its rhai-dotfiles directory")
                .required(true)))
        .subcommand(update_declaration())
}

fn main(args) {
    let parsed = command().try_get_matches_from(args);

    let lowest_shown = parsed.get_one("log-level");
    if lowest_shown != () {
        log::show_from(lowest_shown);
    }

    let chosen = parsed.subcommand();
    let command = chosen[0];
    let matches = chosen[1];
    switch command {
        "kde" => run_update("60-kde"),
        "kde-color-schemes" => run_update("65-kde-color-schemes"),
        "krita" => run_update("60-krita"),
        "link-bin" => link_bin::main(),
        "macos" => run_update("99-macos"),
        "syncthing" => run_update("99-syncthing"),
        "add-extra" => extras::add(matches.get_one("name"), matches.get_one("path")),
        _ => update_command(matches),
    }
}
