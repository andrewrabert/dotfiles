//! Update the pi coding agent.

import "log" as log;

fn prepare(repo, args) {
    let matches = cli::command("60-pi")
        .about("Update the pi coding agent")
        .arg(cli::arg("force").long("force").short('f').help("Install or update it with npm").action(cli::SET_TRUE))
        .try_get_matches_from(args);
    let force = matches.get_flag("force");
    if !force && process::find("pi") == () {
        return;
    }
    #{ force: force }
}

fn run(plan) {
    let force = plan.force;

    if force {
        log::log(log::INFO, "Updating pi coding agent...");
        process::command("npm", ["install", "-g", "--ignore-scripts", "@earendil-works/pi-coding-agent"]).run();
    }
    if process::find("pi") != () {
        process::command("pi", ["update", "--self"]).allow_failure().run();
        process::command("pi", ["update", "--extensions"]).run();
        process::command("pi", ["update", "--models"]).run();
    }
}
