//! Lines logged to stderr as `LEVEL: message`, the level colored on a terminal.

export const DEBUG = 0;
export const INFO = 1;
export const WARN = 2;
export const ERROR = 3;

private fn lowest_shown_variable() { "DOTFILES_LOG_LEVEL" }

/// The names of the levels, lowest first.
fn names() { ["debug", "info", "warn", "error"] }

/// Shows only messages of the named level and above, in this process and those it starts.
fn show_from(name) {
    let level = names().index_of(name);
    if level < 0 {
        throw `${name} is not a log level: ${names()}`;
    }
    env::set(lowest_shown_variable(), `${level}`);
}

/// Logs the message at the level, one of the constants of this module, without exiting or throwing.
fn log(level, message) {
    if level < parse_int(env::get(lowest_shown_variable()) ?? `${global::INFO}`) {
        return;
    }
    let colors = [terminal::BLUE, terminal::GREEN, terminal::YELLOW, terminal::RED];
    stderr.writeln(`${terminal::colored(names()[level].to_upper(), colors[level])}: ${message}`);
}
