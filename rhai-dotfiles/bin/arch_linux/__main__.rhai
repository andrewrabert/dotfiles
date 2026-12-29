//! What an Arch Linux machine is expected to have.

import "arch_linux/pacman" as pacman;
import "flatpak" as flatpak;
import "fs" as fs;
import "log" as log;
import "machine" as machine;
import "systemd" as systemd;
import "users" as users;

fn expected_packages(hostname) {
    let packages = ["logrotate"];
    if hostname in ["sol", "mars", "phobos"] {
        packages += [
            "7zip",
            "arch-wiki-docs",
            "aria2",
            "aweber-cli",
            "base",
            "base-devel",
            "bat",
            "bind", // dig
            "busybox",
            "cabextract",
            "cargo-llvm-cov",
            "cargo-machete",
            "cargo-outdated",
            "cdemu-client",
            "clang", // for clang-format
            "claude-code",
            "crun",
            "cuetools",
            "curlie",
            "devtools",
            "dolphin-emu-tool",
            "dosfstools",
            "e2fsprogs",
            "efibootmgr",
            "efivar",
            "epub-tools-bin",
            "exfatprogs",
            "fd",
            "ffmpeg",
            "fzf",
            "gifsicle",
            "git",
            "git-lfs",
            "github-cli",
            "guestfs-tools",
            "harmonize-git",
            "hdparm",
            "htop",
            "hyperfine",
            "iftop",
            "imagemagick",
            "inetutils", // hostname command
            "innoextract",
            "iperf3",
            "iw",
            "jpegoptim",
            "jq",
            "just",
            "less",
            "libva-utils", // vainfo command
            "libvips",
            "mac",
            "man-db",
            "mediainfo",
            "moreutils",
            "mp3val",
            "mpv",
            "neovim",
            "nfs-utils",
            "nmap",
            "nsz",
            "ntfs-3g",
            "openbsd-netcat",
            "openssh",
            "opus-tools",
            "oxipng",
            "pacman-contrib",
            "pbzip2",
            "perl-image-exiftool",
            "pi",
            "pigz",
            "pixz",
            "pkgfile",
            "prek",
            "prettier",
            "pwgen",
            "python",
            "rclone",
            "reflector",
            "ripgrep",
            "rsync",
            "ruff",
            "rustup",
            "speedtest-go",
            "sshfs",
            "sshuttle",
            "stylua",
            "svgo",
            "syncthing",
            "tcpdump",
            "time",
            "tmux",
            "tokei",
            "traceroute",
            "transmission-cli",
            "tree-sitter-cli", // for neovim plugins
            "ty",
            "typescript-language-server",
            "unace",
            "unrar",
            "unshield",
            "unzip",
            "usbutils",
            "uv",
            "vorbis-tools",
            "which",
            "wl-clipboard",
            "xsel",
            "yazi",
            "yt-dlp",
            "zip",
            "zola",
            "zsh",
        ];
    }
    packages.push(if hostname == "sol" { "iptables-nft" } else { "iptables" });
    if hostname in ["mars", "phobos", "lounge-htpc"] {
        packages += [
            "firefox",
            "gamescope",
            "gwenview",
            "jellium-desktop-git",
            "kwalletmanager",
            "noto-fonts",
            "steam",
            "ttf-hack",
        ];
    }
    if hostname == "phobos" {
        packages += [
            "blender",
            "fastflowlm",
            "fprintd",
            "lemonade-server",
            "rust-blender-mcp",
        ];
    }
    if hostname in ["mars", "phobos"] {
        packages += [
            "86box",
            "amd-ucode",
            "android-tools",
            "ark",
            "audacity",
            "avidemux-qt",
            "chromium",
            "discimagecreator",
            "discover",
            "docker",
            "docker-compose",
            "dolphin",
            "dosbox-staging",
            "dvd+rw-tools",
            "evtest",
            "flatpak-builder",
            "flatpak-kcm",
            "ghidra",
            "ghostty",
            "gifski",
            "gimp",
            "google-chrome",
            "gparted",
            "kcolorchooser",
            "kdeconnect",
            "kid3",
            "krdc",
            "krfb",
            "kwinctrl",
            "litra",
            "lsdvd",
            "makemkv",
            "meson",
            "mkvalidator",
            "mkvtoolnix-gui",
            "mpv-mpris",
            "nvme-cli",
            "obs-studio",
            "okular",
            "ollama-vulkan",
            "plasma-keyboard",
            "plasma-login-manager",
            "plasma6-runners-emojirunner",
            "plasma6-runners-markdown-bookmarks-git",
            "podman",
            "powertop",
            "print-manager",
            "radeontop",
            "rawtherapee",
            "realtime-privileges",
            "rife-ncnn-vulkan-bin",
            "rocm-hip-sdk",
            "rocm-opencl-runtime",
            "rz-ghidra",
            "spectacle",
            "thunderbird",
            "typst",
            "udiskie",
            "upx",
            "virt-manager",
            "vlc",
            "vulkan-radeon", // amdgpu
            "vulkan-virtio",
            "wine",
            "wireshark-qt",
            "xboxdrv",
            "paru",
        ];
    }
    if has_efi_shell(hostname) {
        packages.push("edk2-shell");
    }
    if hostname in ["lounge-htpc", "mars"] {
        packages += ["linux", "linux-headers"];
    }
    if hostname in ["lounge-htpc", "mars", "phobos"] {
        packages += ["plymouth", "plymouth-kcm"];
    }
    if hostname == "mars" {
        packages.push("digikam");
    }
    if hostname in ["lounge-htpc", "phobos", "sol"] {
        packages += ["linux-lts", "linux-lts-headers"];
    }
    let unique = #{};
    for wanted in packages {
        unique[wanted] = true;
    }
    unique.keys()
}

/// The dependencies to have along with each package, if it is installed.
fn expected_package_dependencies(hostname) {
    let dependencies = #{
        "86box": [
            "86box-roms",
        ],
        "android-tools": [
            "android-udev",
        ],
        "ark": [
            "7zip",
            "arj",
            "lrzip",
            "lzop",
            "unarchiver",
            "unrar",
        ],
        "asusctl": [
            "supergfxctl",
        ],
        "breeze": [
            "breeze-gtk",
        ],
        "cdemu-daemon": [
            "pulse-native-provider",
            if hostname == "sol" { "vhba-module-dkms" } else { "vhba-module" },
        ],
        "cmake": [
            "ninja",
        ],
        "devtools": [
            "bat",
            "btrfs-progs",
            "nvchecker",
        ],
        "digikam": [
            "hugin",
            "qt6-imageformats",
        ],
        "dolphin": [
            "ffmpegthumbs",
            "kde-cli-tools",
            "kdegraphics-thumbnailers",
            "kio-admin",
            "konsole",
            "purpose",
        ],
        "gimp": [
            "alsa-lib",
            "cfitsio",
            "ghostscript",
            "gjs",
            "gutenprint",
            "gvfs",
        ],
        "gwenview": [
            "kimageformats",
            "qt6-imageformats",
        ],
        "gparted": [
            "btrfs-progs",
            "dosfstools",
            "exfatprogs",
            "f2fs-tools",
            "gpart",
            "mtools",
            "ntfs-3g",
            "polkit",
            "udftools",
            "xfsprogs",
            "xorg-xhost",
        ],
        "libvips": [
            "imagemagick",
            "libheif",
            "libjxl",
            "openslide",
            "poppler-glib",
            "python",
        ],
        "neovim": [
            "wl-clipboard",
        ],
        "networkmanager": [
            "bluez",
            "dhcpcd",
            "dnsmasq",
            "iptables",
            "iwd",
            "nftables",
            "systemd-resolvconf",
        ],
        "libvirt": [
            "dmidecode",
            "dnsmasq",
            "gettext",
            "iptables",
            "lvm2",
            "qemu-desktop",
            "swtpm",
        ],
        "kcrash": [
            "drkonqi",
        ],
        "krita": [
            "kimageformats",
            "krita-plugin-gmic",
            "kseexpr",
            "libheif",
            "libjxl",
            "libmypaint",
            "poppler-qt6",
            "python-pyqt6",
        ],
        "lutris": [
            "fluidsynth",
            "gamemode",
            "gvfs",
            "innoextract",
            "lib32-gamemode",
            "lib32-vkd3d",
            "lib32-vulkan-icd-loader",
            "python-protobuf",
            "vkd3d",
            "vulkan-icd-loader",
            "vulkan-tools",
            "wine",
            "xorg-xgamma",
        ],
        "noto-fonts": [
            "noto-fonts-cjk",
            "noto-fonts-emoji",
            "noto-fonts-extra",
        ],
        "okular": [
            "ebook-tools",
            "kdegraphics-mobipocket",
            "unrar",
        ],
        "perl-image-exiftool": [
            "perl-archive-zip",
            "perl-io-compress-brotli",
        ],
        "pipewire": [
            "pipewire-alsa",
            "pipewire-jack",
            "pipewire-pulse",
        ],
        "plasma-desktop": [
            "bluedevil",
            "kscreen",
            "packagekit-qt6",
            "plasma-nm",
            "plasma-pa",
        ],
        "plasma-workspace": [
            "xdg-desktop-portal-gtk",
        ],
        "print-manager": [
            "system-config-printer",
        ],
        "powerdevil": [
            "power-profiles-daemon",
        ],
        "python": [
            "python-setuptools",
            "python-pip",
            "sqlite",
            "xz",
            "tk",
        ],
        "python-aiohttp": [
            "python-aiodns",
        ],
        "udiskie": [
            "libappindicator",
        ],
        "vulkan-radeon": [
            "lib32-vulkan-radeon",
        ],
        "wine": [
            "alsa-plugins",
            "cups",
            "dosbox",
            "gnutls",
            "gst-plugins-bad",
            "gst-plugins-base",
            "gst-plugins-base-libs",
            "gst-plugins-good",
            "gst-plugins-ugly",
            "libgphoto2",
            "libpulse",
            "libxcomposite",
            "libxinerama",
            "opencl-icd-loader",
            "pcsclite",
            "samba",
            "sane",
            "sdl2-compat",
            "unixodbc",
            "v4l-utils",
            "wine-gecko",
            "wine-mono",
        ],
        "xdg-utils": [
            // needed to correctly identify .cbz as application/vnd.comicbook+zip
            "perl-file-mimeinfo",
        ],
        "yazi": [
            "7zip",
            "chafa",
            "fd",
            "ffmpeg",
            "fzf",
            "imagemagick",
            "jq",
            "poppler",
            "ripgrep",
            "wl-clipboard",
            "zoxide",
        ],
        "yt-dlp": [
            "aria2",
            "atomicparsley",
            "ffmpeg",
            "python-brotli",
            "python-brotlicffi",
            "python-pycryptodome",
            "python-pycryptodomex",
            "python-pyxattr",
            "python-secretstorage",
            "python-websockets",
            "python-xattr",
            "rtmpdump",
            "yt-dlp-ejs",
        ],
    };
    if hostname in ["mars", "phobos"] {
        dependencies["podman"] = [
            "apparmor",
            "btrfs-progs",
            "fuse-overlayfs",
            "podman-compose",
        ];
        dependencies["docker"] = [
            "btrfs-progs",
            "docker-buildx",
            "pigz",
        ];
    }
    dependencies
}

/// The apps to have from each remote.
fn expected_flatpaks(hostname) {
    let flatpaks = [];
    if hostname in ["mars", "phobos"] {
        flatpaks.push(#{
            remote: "flathub",
            apps: [
                "com.bitwarden.desktop",
                "com.bitwig.BitwigStudio",
                "com.valvesoftware.Steam.CompatibilityTool.Proton-GE",
                "im.riot.Riot",
                "md.obsidian.Obsidian",
                "org.equeim.Tremotesf",
                "org.fooyin.fooyin",
                "org.prismlauncher.PrismLauncher",
                "org.signal.Signal",
            ],
        });
    }
    flatpaks
}

/// The paths each app may use.
fn expected_flatpak_filesystems(hostname) {
    // Note: using :ro will always result in a portal path like /run/user/1000/doc/74ae3507/Library
    switch hostname {
        // portal paths are not consistent,
        // likely due to /storage being an NFS mount.
        // eg. it could initially be /run/user/1000/doc/74ae3507/Library, but change to /run/user/1000/doc/efd6054f after a reboot
        "mars" => [#{ app: "org.fooyin.fooyin", filesystems: ["/storage/Audio/Library"] }],
        "phobos" => [#{ app: "org.fooyin.fooyin", filesystems: [`${path::home()}/Audio/Library/:ro`] }],
        _ => [],
    }
}

// The sockets each app may use.
private fn expected_flatpak_sockets() { [#{ app: "md.obsidian.Obsidian", sockets: ["wayland"] }] }

/// The groups each user is in.
fn expected_groups(hostname) {
    let groups = [];
    if hostname == "lounge-htpc" {
        groups.push(#{
            user: "lounge-htpc",
            groups: [
                "audio",
                "games",
                "nopasswdlogin",
                // "realtime",
                "video",
                "wheel",
            ],
        });
    }
    if hostname in ["mars", "phobos"] {
        groups.push(#{
            user: "ar",
            groups: [
                "audio",
                "cdemu",
                "docker",
                "games", // for proton to automatically set niceness
                "realtime",
                "libvirt",
                "libvirt-qemu",
                "storage",
                "video",
                "wheel",
            ],
        });
    }
    groups
}

fn expected_services(hostname) {
    let services = ["fstrim.timer", "logrotate.timer", "systemd-timesyncd.service"];
    if hostname in ["mars", "phobos"] {
        services += ["avahi-daemon.service", "cups.service", "plasmalogin.service"];
    }
    if has_efi_shell(hostname) {
        services.push("systemd-boot-update.service");
    }
    if hostname in ["lounge-htpc", "phobos", "sol"] {
        services.push("smb.service");
    }
    services
}

fn has_efi_shell(hostname) {
    hostname in ["mars", "phobos", "lounge-htpc", "sol"]
}

fn ensure_packages(hostname) {
    let installed = pacman::installed();
    let explicit = pacman::explicitly_installed();

    let missing = [];
    let wrong_reason = [];
    for wanted in expected_packages(hostname) {
        if !(wanted in installed) {
            missing.push(wanted);
        } else if !(wanted in explicit) {
            wrong_reason.push(wanted);
        }
    }
    if !missing.is_empty() {
        log::log(log::INFO, "Installing missing packages ...");
        pacman::install(missing, []);
    }
    if !wrong_reason.is_empty() {
        log::log(log::INFO, "Marking packages as explicitly installed ...");
        pacman::set_reason(wrong_reason, "--asexplicit");
    }
}

fn ensure_package_dependencies(hostname) {
    let installed = pacman::installed();
    let dependencies = expected_package_dependencies(hostname);
    let expected = #{};
    for dependent in dependencies.keys() {
        if dependent in installed {
            for dependency in dependencies[dependent] {
                expected[dependency] = true;
            }
        }
    }
    let missing = pacman::unsatisfied(expected.keys());
    if !missing.is_empty() {
        log::log(log::INFO, "Installing missing dependencies ...");
        pacman::install(missing, ["--asdeps"]);
    }
}

fn ensure_flatpak_permissions(hostname) {
    let installed = flatpak::list_installed();
    for expected in expected_flatpak_filesystems(hostname) {
        if !(expected.app in installed) {
            continue;
        }
        let current = flatpak::permissions(expected.app, "filesystems");
        for filesystem in expected.filesystems {
            // Flatpak leaves out the slash before a :ro or :rw suffix.
            let shown = filesystem;
            shown.replace("/:", ":");
            if !(shown in current) {
                log::log(log::INFO, `Granting ${expected.app} access to ${filesystem}`);
                flatpak::override_filesystem(expected.app, filesystem);
            }
        }
    }
    for expected in expected_flatpak_sockets() {
        if !(expected.app in installed) {
            continue;
        }
        let current = flatpak::permissions(expected.app, "sockets");
        for socket in expected.sockets {
            if !(socket in current) {
                log::log(log::INFO, `Granting ${expected.app} socket ${socket}`);
                flatpak::override_socket(expected.app, socket);
            }
        }
    }
}

fn ensure_flatpaks(hostname) {
    if process::find("flatpak") == () {
        return;
    }
    let installed = flatpak::list_installed();
    for expected in expected_flatpaks(hostname) {
        for app in expected.apps {
            if !(app in installed) {
                log::log(log::INFO, `Installing missing flatpak ${app} from ${expected.remote}`);
                flatpak::install(expected.remote, app);
            }
        }
    }
    ensure_flatpak_permissions(hostname);
}

fn ensure_users_in_expected_groups(hostname) {
    for expected in expected_groups(hostname) {
        for group in expected.groups {
            if !users::is_in_group(expected.user, group) {
                users::add_to_group(expected.user, group);
            }
        }
    }
}

fn ensure_services(hostname) {
    let services = expected_services(hostname);
    if "power-profiles-daemon" in pacman::installed() {
        services.push("power-profiles-daemon.service");
    }
    for service in services {
        systemd::enable_now(service);
    }
}

fn ensure_using_systemd_resolved() {
    let source = "/run/systemd/resolve/stub-resolv.conf";
    let target = "/etc/resolv.conf";
    if fs::realpath(target) != source {
        log::log(log::INFO, `Linking ${target} to ${source}`);
        process::command("sudo", ["ln", "-sfn", source, target]).run();
    }
}

fn install_efi_shell() {
    let source = "/usr/share/edk2-shell/x64/Shell_Full.efi";
    let target = "/boot/shellx64.efi";
    // Not 0 either if there is no target yet.
    let compared = process::command("sudo", ["cmp", "--silent", source, target]).allow_failure().run();
    if compared.exit_code != 0 {
        log::log(log::INFO, `Installing ${target}`);
        process::command("sudo", ["cp", source, target]).run();
    }
}

fn command(name) {
    cli::command(name).about("What an Arch Linux machine is expected to have")
}

fn prepare(repo, matches) {
    if path::kind("/etc/arch-release") == () {
        return;
    }
    machine::name()
}

fn run(hostname) {
    ensure_packages(hostname);
    ensure_package_dependencies(hostname);
    ensure_flatpaks(hostname);
    ensure_users_in_expected_groups(hostname);
    ensure_services(hostname);
    if hostname in ["mars", "phobos"] {
        ensure_using_systemd_resolved();
    }
    if has_efi_shell(hostname) {
        install_efi_shell();
    }
}
