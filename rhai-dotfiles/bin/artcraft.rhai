//! ArtCraft's apps, as flatpaks from its remote or as AppImages from its releases.
//!
//! An app goes by its name, such as "photocraft".

import "appimage" as appimage;
import "flatpak" as flatpak;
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
            print(`Installing missing flatpak ${id} from ${remote()}`);
            flatpak::install(remote(), id);
        }
    }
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
