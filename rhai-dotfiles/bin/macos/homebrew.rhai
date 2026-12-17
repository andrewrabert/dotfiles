//! Homebrew.

/// The full names of the installed formulae and casks.
fn get_installed() {
    let described = process::command("brew", ["info", "--json=v2", "--installed"]).capture();
    let info = parse_json(described.stdout);
    let names = info.formulae.map(|formula| formula.full_name);
    names += info.casks.map(|cask| cask.full_token);
    let installed = #{};
    for name in names {
        if name in installed {
            throw `duplicate full_name ${name}`;
        }
        installed[name] = true;
    }
    installed.keys()
}

fn install(packages) {
    let arguments = ["install", "--no-ask", "--"];
    arguments += packages;
    process::command("brew", arguments).run();
}
