//! The machine's name in the dotfiles.

fn name() {
    let override_name = env::get("HOST_DOTFILES") ?? "";
    if override_name != "" { override_name } else { host::name() }
}
