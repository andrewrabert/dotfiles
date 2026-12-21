//! Zsh, and the completions the dotfiles give it.

import "fs" as fs;

/// The completions of a command, where zsh's fpath has them.
fn completions(command) {
    path::join(fs::dotfiles_local(), `zcomp/_${command}`)
}

/// Has zsh find its completions anew, which new shells then use.
fn reload_completions() {
    process::command("zsh", ["-fc", `
        zmodload zsh/files
        zf_rm -f ~/.zcompdump
        exec zsh -ic 'echo -n'
    `]).run();
}
