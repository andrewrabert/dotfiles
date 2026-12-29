//! ArtCraft's apps, as flatpaks from its remote or as AppImages from its releases.
//!
//! An app goes by its name, such as "photocraft".

import "appimage" as appimage;
import "flatpak" as flatpak;
import "log" as log;
import "text" as text;

private fn remote() { "artcraft-oci" }

private fn remote_url() { "https://getartcraft.com/artcraft-oci.flatpakrepo" }

private fn flatpak_id(app) { `ai.storyteller.${app}` }

private fn releases_url(app) { `https://github.com/storytold/${app}/releases` }

/// Have the apps as flatpaks from ArtCraft's remote, adding the remote when it is missing.
fn ensure_flatpaks(apps) {
    flatpak::add_remote(remote(), remote_url());
    let installed = flatpak::list_installed();
    for app in apps {
        let id = flatpak_id(app);
        if !(id in installed) {
            log::log(log::INFO, `Installing missing flatpak ${id} from ${remote()}`);
            flatpak::install(remote(), id);
        }
    }
}

/// Have the CADCraft flatpak let AI agents connect, over MCP, whenever it is open.
fn ensure_agents_can_connect_to_cadcraft() {
    let cadcraft = flatpak_id("cadcraft");
    let port = "7979";
    if flatpak::overridden_environment(cadcraft, "CADCRAFT_CONTROL_PORT") == port {
        return;
    }
    log::log(log::INFO, `Letting agents connect to CADCraft on port ${port} from the next time it opens`);
    flatpak::override_environment(cadcraft, "CADCRAFT_CONTROL_PORT", port);
}

/// Let AI agents connect to the open PhotoCraft flatpak, on the port chosen in its preferences.
///
/// PhotoCraft 0.24.6 has the setting, but nothing in its preferences window to change it.
fn connect_agents_to_photocraft() {
    let photocraft = flatpak_id("photocraft");
    let preferences_file = path::join(flatpak::settings(photocraft), "photocraft/config.toml");
    if path::kind(preferences_file) == () {
        log::log(log::ERROR, "PhotoCraft has no preferences yet: open it once, quit it, then try again");
        process::exit(1);
    }
    let preferences = toml::parse(files::read(preferences_file));
    let integrations = preferences.integrations ?? #{};
    if integrations.connectAgents == true {
        log::log(log::INFO, "Agents may already connect to PhotoCraft");
        return;
    }
    // An open PhotoCraft would not see the change, and could save its own preferences over it.
    if flatpak::is_running(photocraft) {
        log::log(log::ERROR, "PhotoCraft is open: quit it, then try again");
        process::exit(1);
    }
    integrations.connectAgents = true;
    preferences.integrations = integrations;
    let mode = files::mode(preferences_file);
    files::write_atomic(preferences_file, toml::text(preferences));
    files::set_mode(preferences_file, mode);
    log::log(log::INFO, "Agents may connect to PhotoCraft the next time it opens");
}

/// The version of the app's latest release, such as "0.24.6".
fn latest_version(app) {
    let latest = process::command("curl", [
        "--fail", "--silent", "--show-error", "--location", "--head",
        "--output", "/dev/null",
        "--write-out", "%{url_effective}",
        `${releases_url(app)}/latest`,
    ]).capture();
    let tag = path::name(text::trimmed(latest.stdout));
    if !tag.starts_with("v") {
        throw `${app} has no latest release: ${latest.stdout}`;
    }
    tag.sub_string(1)
}

/// The file an AppImage of the app's version is released as for this machine.
fn appimage_name(app, version) {
    `${app}-${version}-linux-${host::architecture()}.AppImage`
}

/// Have the latest AppImage of each app.
fn ensure_appimages(apps) {
    for app in apps {
        let version = latest_version(app);
        let name = appimage_name(app, version);
        appimage::ensure(app, name, `${releases_url(app)}/download/v${version}/${name}`);
    }
}
