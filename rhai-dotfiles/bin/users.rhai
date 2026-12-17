//! The groups users are in.

/// Whether the group lists the user.
fn is_in_group(user, group) {
    let found = user::group(group);
    found != () && user in found.members
}

fn add_to_group(user, group) {
    print(`Adding user ${user} to group ${group}`);
    process::command("sudo", ["gpasswd", "-a", user, group]).stdout(process::DISCARD).run();
}
