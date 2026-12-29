//! The AppImages the dotfiles keep, each run as its app's name from the dotfiles bin.

import "fs" as fs;
import "log" as log;

/// The AppImage of each app the dotfiles keep, by the app's name.
fn installed() {
    let installed = #{};
    if path::kind(fs::appimages()) != "directory" {
        return installed;
    }
    for kept in directory::list(fs::appimages()) {
        let appimages = directory::glob(path::join(kept, "*.AppImage"));
        if !appimages.is_empty() {
            installed[path::name(kept)] = appimages[appimages.len() - 1];
        }
    }
    installed
}

/// Have the app's AppImage be the release of that file name, downloaded from the URL when missing.
fn ensure(app, name, url) {
    let kept = path::join(fs::appimages(), app);
    let appimage = path::join(kept, name);
    if path::kind(appimage) == () {
        log::log(log::INFO, `Installing AppImage ${name}`);
        let download = temp::directory();
        let downloaded = path::join(download.path, name);
        process::command("curl", ["--fail", "--silent", "--show-error", "--location", "--output", downloaded, url]).run();
        directory::create(kept);
        files::copy(downloaded, appimage);
        files::set_mode(appimage, 0o755);
    }
    for other in directory::list(kept) {
        if other != appimage {
            fs::delete(other);
        }
    }
    fs::link(path::join(fs::dotfiles_local_bin(), app), appimage);
}
