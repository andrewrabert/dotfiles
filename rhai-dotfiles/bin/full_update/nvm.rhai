//! Update nvm, and node with it.

private fn nvm_script() {
    `set -e
. ./nvm.sh
nvm install node --latest-npm
npm install -g npm@latest
NVM_SYMLINK_CURRENT=true nvm use node
`
}

fn prepare(repo, args) {
    let matches = cli::command("30-nvm")
        .about("Update nvm and node")
        .arg(cli::arg("force").long("force").short('f').help("Force installation").action(cli::SET_TRUE))
        .try_get_matches_from(args);
    let data = env::get("XDG_DATA_DIR") ?? path::join(path::home(), ".local/share");
    let install_dir = path::join(data, "nvm");
    if !matches.get_flag("force") && path::kind(install_dir) == () {
        return;
    }
    #{ data: data, install_dir: install_dir }
}

fn run(plan) {
    let data = plan.data;
    let install_dir = plan.install_dir;

    if path::kind(install_dir) == () {
        directory::create(data);
        process::command("git", ["clone", "https://github.com/creationix/nvm", install_dir])
            .stdout(process::DISCARD)
            .run();
    } else {
        process::command("git", ["clean", "-fd"]).cwd(install_dir).run();
        process::command("git", ["pull"]).cwd(install_dir).run();
    }
    process::command("sh", ["-c", nvm_script()]).cwd(install_dir).run();
}
