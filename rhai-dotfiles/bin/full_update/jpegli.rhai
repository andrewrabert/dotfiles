//! Build cjpegli from source.

import "fs" as fs;
import "text" as text;

const REPO_URL = "https://github.com/google/jpegli.git";
const BREW_DEPS = ["giflib", "jpeg-turbo", "libpng", "openexr", "zlib"];
const PREFIX_DEPS = ["giflib", "jpeg-turbo", "libpng", "zlib"];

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

fn prepare(repo, args) {
    if host::os() != "macos" {
        return;
    }
    #{}
}

fn run(plan) {
    let home = path::home();
    let install_dir = path::join(home, ".local/share/jpegli");
    let build_dir = path::join(install_dir, "build");
    let built_commit_file = path::join(build_dir, ".built-commit");

    if path::kind(path::join(install_dir, ".git")) == () {
        print("Cloning jpegli...");
        process::command("git", [
            "clone",
            "--depth",
            "1",
            "--recurse-submodules",
            "--shallow-submodules",
            global::REPO_URL,
            install_dir,
        ]).run();
    } else {
        let remote = process::command("git", ["-C", install_dir, "ls-remote", "origin", "main"])
            .allow_failure()
            .capture();
        let fields = remote.stdout.split("\t", 2);
        let remote_commit = if fields.len() == 2 { fields[0] } else { "" };
        if path::kind(built_commit_file) != () && text::trimmed(files::read(built_commit_file)) == remote_commit {
            print(`jpegli: already up to date (${remote_commit})`);
            return;
        }
        print("Updating jpegli...");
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
    arguments += global::BREW_DEPS;
    process::command("brew", arguments).run();

    let prefixes = "";
    for dependency in global::PREFIX_DEPS {
        let prefix = text::trimmed(process::command("brew", ["--prefix", dependency]).capture().stdout);
        prefixes = if prefixes == "" { prefix } else { `${prefixes}:${prefix}` };
    }

    print(`Building jpegli (${current_commit})...`);
    fs::delete(build_dir);
    directory::create(build_dir);
    process::command("cmake", ["-S", install_dir, "-B", build_dir, "-DCMAKE_BUILD_TYPE=Release", "-DBUILD_TESTING=OFF"])
        .env("CMAKE_PREFIX_PATH", prefixes)
        .run();
    process::command("cmake", ["--build", build_dir, "-j", cpu_count()])
        .env("CMAKE_PREFIX_PATH", prefixes)
        .run();

    fs::link(path::join(home, ".local/bin/cjpegli"), path::join(build_dir, "tools/cjpegli"));
    files::write(built_commit_file, current_commit + "\n");
    print(`jpegli: built and installed cjpegli (${current_commit})`);
}
