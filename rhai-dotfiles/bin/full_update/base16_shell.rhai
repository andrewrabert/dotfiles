//! Update the base16 shell themes.

import "fs" as fs;

private fn repos() { ["tinted-shell"] }

fn command(name) {
    cli::command(name).about("Update the base16 shell themes")
}

fn prepare(repo, matches) {
    #{}
}

fn run(plan) {
    let data = env::get("XDG_DATA_DIR") ?? path::join(path::home(), ".local/share");
    let base_dir = path::join(data, "tinted-theming");
    directory::create(base_dir);

    for theme_repo in repos() {
        let repo_dir = path::join(base_dir, theme_repo);
        if path::kind(repo_dir) == () {
            process::command("git", ["clone", `https://github.com/tinted-theming/${theme_repo}`, repo_dir])
                .stdout(process::DISCARD)
                .run();
        } else {
            for arguments in [["clean", "-xdff"], ["reset", "--hard", "-q"], ["pull", "-q"]] {
                process::command("git", arguments).cwd(repo_dir).run();
            }
        }
    }

    let shell_dir = path::join(base_dir, "tinted-shell");
    let base16_dir = path::join(data, "base16-shell");
    if fs::realpath(base16_dir) != shell_dir {
        fs::link(base16_dir, shell_dir);
    }
}
