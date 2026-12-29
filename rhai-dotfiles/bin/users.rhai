//! The groups users are in.

/// Whether the user is in the group: the group lists them, or it is their primary group.
fn is_in_group(user, group) {
    let found = user::group(group);
    found != () && found.has_user(user)
}

fn add_to_group(user, group) {
    log::info(`Adding user ${user} to group ${group}`);
    process::command("sudo", ["gpasswd", "-a", user, group]).stdout(process::DISCARD).run();
}
