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

/// Every update of every repo, in the order they run; a name is one update's alone, whichever repo has it.
fn every_step() {
    let steps = [];
    let sources = #{};
    for repo in all_updates() {
        let names = repo.updates.keys();
        names.sort();
        for name in names {
            if name in sources {
                throw `${name} is an update of both ${sources[name]} and ${repo.source}`;
            }
            sources[name] = repo.source;
            steps.push(#{ path: `${repo.source}/${name}`, name: name, repo: repo.repo, update_module: repo.updates[name] });
        }
    }
    steps
}

/// The updates of the machine of that hostname, in the order they run.
fn all_steps(hostname) {
    every_step().filter(|step| hostname != pikvm() || step.name in pikvm_scripts())
}

/// The update's command line: its name, and the flags it alone takes.
fn step_command(step) {
    let module_path = step.update_module;
    import module_path as update;
    update::command(step.name)
}

/// The command line of every update, whatever the machine.
fn commands() {
    every_step().map(|step| step_command(step))
}

/// Runs the update with the flags it was given, unless it is not for this machine.
fn run_step(step, matches) {
    let module_path = step.update_module;
    import module_path as update;
    let plan = update::prepare(step.repo, matches);
    if plan == () {
        return;
    }
    announce(`Running ${step.path} ...`);
    update::run(plan);
}

/// The flags an update gets when no one named it: system files too, when every update runs.
fn unnamed_flags(step, hostname, pattern) {
    if pattern == () && step.path == "public/00-dotfiles" && hostname != pikvm() {
        ["--system"]
    } else {
        []
    }
}

/// Runs the steps: the named one with the flags it was given, the others with those of an unnamed update.
fn run_steps(steps, hostname, skip, pattern, named) {
    for step in steps {
        if skip.some(|skipped| skipped.is_match(step.path)) {
            announce(`Skipping ${step.path}`);
            continue;
        }
        let matches = if named != () {
            named[1]
        } else {
            step_command(step).try_get_matches_from(unnamed_flags(step, hostname, pattern))
        };
        run_step(step, matches);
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

/// Print the path of each update that would run, in order.
fn list_steps(skip) {
    for path in step_paths(skip) {
        stdout.writeln(path);
    }
}

/// Runs every update, those whose path matches the pattern, or the named one: [name, the flags it was given].
fn main(skip, pattern, named) {
    let hostname = resolve_host();
    setup_environment(hostname);
    let steps = all_steps(hostname);
    if named != () {
        steps = steps.filter(|step| step.name == named[0]);
        if steps.is_empty() {
            throw `${named[0]} is not an update of ${hostname}`;
        }
    } else if pattern != () {
        let wanted = regex::compile(pattern);
        steps = steps.filter(|step| wanted.is_match(step.path));
        if steps.is_empty() {
            throw `no update step matches ${pattern}`;
        }
    }
    if hostname == pikvm() && is_read_only_root() {
        process::command("rw", []).run();
        try {
            run_steps(steps, hostname, skip, pattern, named);
        } catch (error) {
            process::command("ro", []).run();
            throw error;
        }
        process::command("ro", []).run();
        return;
    }
    run_steps(steps, hostname, skip, pattern, named);
}
