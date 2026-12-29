//! The system's units.

import "log" as log;
import "text" as text;

fn is_enabled(unit) {
    let shown = process::command("systemctl", ["--system", "show", "--property=UnitFileState", "--", unit]).capture();
    let state = text::trimmed(shown.stdout);
    switch state {
        "UnitFileState=enabled" => true,
        "UnitFileState=disabled" => false,
        _ => { throw `Unexpected UnitFileState of ${unit}: ${state}`; }
    }
}

/// Enables and starts the unit, unless it is enabled.
fn enable_now(unit) {
    if is_enabled(unit) {
        return;
    }
    log::log(log::INFO, `Enabling unit ${unit}`);
    process::command("sudo", ["systemctl", "--system", "enable", "--now", "--", unit]).run();
}
