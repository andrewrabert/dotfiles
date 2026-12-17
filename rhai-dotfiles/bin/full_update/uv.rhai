//! Update uv's tools, and the dotfiles' uv scripts.

const UV_URL = "https://astral.sh/uv/install.sh";

fn install_uv_sh() {
    print(`Installing uv from ${global::UV_URL}`);
    let scratch = temp::file();
    process::command("curl", ["-LsSf", "-o", scratch.path, global::UV_URL]).run();
    files::set_mode(scratch.path, 0o755);
    process::command(scratch.path, []).env("INSTALLER_NO_MODIFY_PATH", "1").run();
    print("Successfully installed uv");
    let directories = env::get("PATH") ?? "";
    env::set("PATH", `${path::home()}/.local/bin:${directories}`);
}

fn prepare(repo, args) {
    let matches = cli::command("35-uv")
        .about("Update uv's tools")
        .arg(cli::arg("force").long("force").short('f').help("Force installation").action(cli::SET_TRUE))
        .arg(cli::arg("uv-sh").long("uv-sh").help("Install uv via astral.sh even if pacman or brew is present").action(cli::SET_TRUE))
        .try_get_matches_from(args);
    if !matches.get_flag("force") && process::find("uv") == () {
        return;
    }
    #{ repo: repo, uv_sh: matches.get_flag("uv-sh") }
}

fn run(plan) {
    let repo = plan.repo;
    let uv_sh = plan.uv_sh;

    if process::find("uv") == () {
        if !uv_sh && process::find("pacman") != () {
            print("Installing uv via pacman");
            process::command("sudo", ["pacman", "-S", "--needed", "--noconfirm", "uv"]).run();
        } else if !uv_sh && process::find("brew") != () {
            print("Installing uv via brew");
            process::command("brew", ["install", "--no-ask", "uv"]).run();
        } else {
            install_uv_sh();
        }
    }

    print("Upgrading all uv tool installs...");
    process::command("uv", ["tool", "upgrade", "--all"]).run();

    print("Updating uv PEP 723 scripts in dotfiles...");
    process::command("uv-update-all", [path::join(repo, ".local/bin")]).allow_failure().run();
}
