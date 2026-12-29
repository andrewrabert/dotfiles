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

private fn newest_release_url(app) { `https://api.github.com/repos/storytold/${app}/releases?per_page=1` }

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

/// The version a release is tagged as, such as "0.24.6" for "v0.24.6"; () for what is no release tag.
private fn tagged_version(tag) {
    if tag.starts_with("v") { tag.sub_string(1) } else { () }
}

/// The version of the app's latest stable release, such as "0.24.6"; () while it has only nightlies.
private fn latest_stable_version(app) {
    let latest = process::command("curl", [
        "--fail", "--silent", "--show-error", "--location", "--head",
        "--output", "/dev/null",
        "--write-out", "%{url_effective}",
        `${releases_url(app)}/latest`,
    ]).capture();
    tagged_version(path::name(text::trimmed(latest.stdout)))
}

/// The version of the app's newest nightly, such as "0.1.1-nightly.20261229.52464321107.1.g091f12543ccf".
///
/// Asked only of an app with no stable release, whose newest release is therefore a nightly.
private fn newest_nightly_version(app) {
    let newest = process::command("curl", [
        "--fail", "--silent", "--show-error", "--location",
        newest_release_url(app),
    ]).capture();
    // GitHub answers in JSON, which YAML takes in.
    let releases = yaml::parse(newest.stdout);
    if releases.is_empty() {
        throw `${app} has no release, stable or nightly`;
    }
    let version = tagged_version(releases[0].tag_name);
    if version == () {
        throw `${app}'s newest release is not tagged as a version: ${releases[0].tag_name}`;
    }
    version
}

/// The version of the app to have: its latest stable release, or its newest nightly while it has only nightlies.
fn latest_version(app) {
    latest_stable_version(app) ?? newest_nightly_version(app)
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
