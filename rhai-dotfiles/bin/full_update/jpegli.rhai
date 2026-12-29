//! Build cjpegli from source.

import "fs" as fs;
import "log" as log;
import "text" as text;

private fn repo_url() { "https://github.com/google/jpegli.git" }
private fn brew_deps() { ["giflib", "jpeg-turbo", "libpng", "openexr", "zlib"] }
private fn prefix_deps() { ["giflib", "jpeg-turbo", "libpng", "zlib"] }

/// The checkout of jpegli that cjpegli is built in.
private fn checkout() { path::join(fs::dotfiles_local(), "jpegli") }

private fn build_dir() { path::join(checkout(), "build") }

/// The cjpegli that was built, or () when there is none.
fn built_cjpegli() {
    let cjpegli = path::join(build_dir(), "tools/cjpegli");
    if path::kind(cjpegli) == () { () } else { cjpegli }
}

fn cpu_count() {
    if process::find("nproc") != () {
        return text::trimmed(process::command("nproc", []).capture().stdout);
    }
    let counted = process::command("sysctl", ["-n", "hw.logicalcpu"])
        .stderr(process::DISCARD)
        .allow_failure()
        .capture();
    if counted.exit_code == 0 { text::trimmed(counted.stdout) } else { "4" }
}

fn command(name) {
    cli::command(name).about("Build cjpegli from source")
}

fn prepare(repo, matches) {
    if host::os() != "macos" {
        return;
    }
    #{}
}

fn run(plan) {
    let install_dir = checkout();
    let build_dir = build_dir();
    let built_commit_file = path::join(build_dir, ".built-commit");

    if path::kind(path::join(install_dir, ".git")) == () {
        log::log(log::INFO, "Cloning jpegli...");
        process::command("git", [
            "clone",
            "--depth",
            "1",
            "--recurse-submodules",
            "--shallow-submodules",
            repo_url(),
            install_dir,
        ]).run();
    } else {
        let remote = process::command("git", ["-C", install_dir, "ls-remote", "origin", "main"])
            .allow_failure()
            .capture();
        let fields = remote.stdout.split("\t", 2);
        let remote_commit = if fields.len() == 2 { fields[0] } else { "" };
        if path::kind(built_commit_file) != () && text::trimmed(files::read(built_commit_file)) == remote_commit {
            log::log(log::INFO, `jpegli: already up to date (${remote_commit})`);
            return;
        }
        log::log(log::INFO, "Updating jpegli...");
        for arguments in [
            ["fetch", "--depth", "1", "origin", "main"],
            ["reset", "--hard", "origin/main"],
            ["submodule", "update", "--init", "--recursive", "--depth", "1", "--force"],
        ] {
            process::command("git", arguments).cwd(install_dir).run();
        }
    }

    let head = process::command("git", ["-C", install_dir, "rev-parse", "HEAD"]).capture();
    let current_commit = text::trimmed(head.stdout);

    let arguments = ["install", "--no-ask"];
    arguments += brew_deps();
    process::command("brew", arguments).run();

    let prefixes = "";
    for dependency in prefix_deps() {
        let prefix = text::trimmed(process::command("brew", ["--prefix", dependency]).capture().stdout);
        prefixes = if prefixes == "" { prefix } else { `${prefixes}:${prefix}` };
    }

    log::log(log::INFO, `Building jpegli (${current_commit})...`);
    fs::delete(build_dir);
    directory::create(build_dir);
    process::command("cmake", ["-S", install_dir, "-B", build_dir, "-DCMAKE_BUILD_TYPE=Release", "-DBUILD_TESTING=OFF"])
        .env("CMAKE_PREFIX_PATH", prefixes)
        .run();
    process::command("cmake", ["--build", build_dir, "-j", cpu_count()])
        .env("CMAKE_PREFIX_PATH", prefixes)
        .run();

    fs::link(path::join(fs::dotfiles_local_bin(), "cjpegli"), built_cjpegli());
    files::write(built_commit_file, current_commit + "\n");
    log::log(log::INFO, `jpegli: built and installed cjpegli (${current_commit})`);
}
