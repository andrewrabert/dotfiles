//! Run every update: the public repo's, then those of each extra repo.

import "core" as core;
import "extras" as extras;
import "machine" as machine;
import "text" as text;

private fn brew_gnubin() { "/opt/homebrew/opt/coreutils/libexec/gnubin" }
private fn pikvm() { "pikvm" }
private fn pikvm_scripts() { ["00-dotfiles", "10-pikvm", "60-tmux", "60-zsh"] }
private fn zsh_override() { "if [ -f ~/.zshenv.local ]; then . ~/.zshenv.local; fi && echo \"$HOST_DOTFILES\"" }

fn announce(message) {
    terminal::println(terminal::colored(message, terminal::YELLOW));
}

fn resolve_host() {
    let name = machine::name();
    if process::find("zsh") != () {
        let zsh = process::command("zsh", ["-lic", zsh_override()]).env("HOST_DOTFILES", name).capture();
        name = text::trimmed(zsh.stdout);
    }
    if process::find("hostnamectl") != () {
        let hostnamectl = process::command("hostnamectl", ["hostname"]).capture();
        name = text::trimmed(hostnamectl.stdout);
    }
    if name == "" {
        throw "cannot determine hostname";
    }
    name
}

fn setup_environment(hostname) {
    env::set("HOST_DOTFILES", hostname);
    if path::kind(brew_gnubin()) != () {
        let directories = env::get("PATH") ?? "";
        env::set("PATH", `${brew_gnubin()}:${directories}`);
    }
}

/// Each repo's updates: public first, then each extra repo by name.
fn all_updates() {
    let public_repo = core::updates();
    let repos = [#{ source: "public", repo: public_repo.repo, updates: public_repo.updates }];
    for extra in extras::roots() {
        let found = extras::updates(extra);
        repos.push(#{ source: extra.name, repo: found.repo, updates: found.updates });
    }
    repos
}

/// Every update, in the order they run.
fn all_steps(hostname) {
    let steps = [];
    for repo in all_updates() {
        let names = repo.updates.keys();
        names.sort();
        for name in names {
            if hostname == pikvm() && !(name in pikvm_scripts()) {
                continue;
            }
            steps.push(#{ path: `${repo.source}/${name}`, name: name, repo: repo.repo, update_module: repo.updates[name] });
        }
    }
    steps
}

fn run_step(step, args) {
    let module_path = step.update_module;
    import module_path as update;
    let plan = update::prepare(step.repo, args);
    if plan == () {
        return;
    }
    announce(`Running ${step.path} ...`);
    update::run(plan);
}

fn run_steps(steps, hostname, skip, pattern, args) {
    for step in steps {
        if skip.some(|skipped| skipped.is_match(step.path)) {
            announce(`Skipping ${step.path}`);
            continue;
        }
        let step_args = if pattern != () {
            args
        } else if step.path == "public/00-dotfiles" && hostname != pikvm() {
            ["--system"]
        } else {
            []
        };
        run_step(step, step_args);
    }
}

fn is_read_only_root() {
    for line in files::read("/proc/mounts").split("\n") {
        let fields = line.split(" ");
        if fields.len() > 3 && fields[1] == "/" && "ro" in fields[3].split(",") {
            return true;
        }
    }
    false
}

/// The path of each update that would run, in order.
fn step_paths(skip) {
    all_steps(resolve_host())
        .map(|step| step.path)
        .filter(|path| !skip.some(|skipped| skipped.is_match(path)))
}

/// What a pattern completes to: the path of each update, then the name of each, which matches it in every repo.
fn pattern_candidates() {
    let steps = all_steps(resolve_host());
    let candidates = steps.map(|step| step.path);
    for step in steps {
        if !(step.name in candidates) {
            candidates.push(step.name);
        }
    }
    candidates
}

/// Print the path of each update that would run, in order.
fn list_steps(skip) {
    for path in step_paths(skip) {
        stdout.writeln(path);
    }
}

fn main(skip, pattern, args) {
    let hostname = resolve_host();
    setup_environment(hostname);
    let steps = all_steps(hostname);
    if pattern != () {
        let wanted = regex::compile(pattern);
        steps = steps.filter(|step| wanted.is_match(step.path));
        if steps.is_empty() {
            throw `no update step matches ${pattern}`;
        }
    }
    if hostname == pikvm() && is_read_only_root() {
        process::command("rw", []).run();
        try {
            run_steps(steps, hostname, skip, pattern, args);
        } catch (error) {
            process::command("ro", []).run();
            throw error;
        }
        process::command("ro", []).run();
        return;
    }
    run_steps(steps, hostname, skip, pattern, args);
}
