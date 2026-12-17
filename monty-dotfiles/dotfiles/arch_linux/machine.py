"""What an Arch Linux machine is expected to have."""

import grp
import pathlib
import shutil

from bertbox import cli

from dotfiles import errors, flatpak, fs, host, sudo, systemd, users
from dotfiles.arch_linux import pacman

COMMAND = cli.command(
    "99-arch-linux",
    "Have what this machine is expected to",
    parameters=[
        cli.flag("as_root", "Only set up resolv.conf and the EFI shell")
    ],
)
EFI_SHELL_HOSTS = ("mars", "phobos", "lounge-htpc", "sol")

# The sockets each app may use.
EXPECTED_FLATPAK_SOCKETS = {
    "md.obsidian.Obsidian": {"wayland"},
}


def expected_packages(hostname):
    packages = {
        "logrotate",
    }
    if hostname in ("sol", "mars", "phobos"):
        packages.update(
            {
                "7zip",
                "aria2",
                "aweber-cli",
                "base",
                "base-devel",
                "bat",
                "bind",  # dig
                "busybox",
                "cabextract",
                "cargo-outdated",
                "cdemu-client",
                "clang",  # for clang-format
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
                "hdparm",
                "htop",
                "hyperfine",
                "iftop",
                "imagemagick",
                "inetutils",  # hostname command
                "innoextract",
                "iperf3",
                "iw",
                "jpegoptim",
                "jq",
                "just",
                "less",
                "libva-utils",  # vainfo command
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
                "tree-sitter-cli",  # for neovim plugins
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
            }
        )
    if hostname == "sol":
        packages.add("iptables-nft")
    else:
        packages.add("iptables")
    if hostname in ("mars", "phobos", "lounge-htpc"):
        packages.update(
            {
                "firefox",
                "gamescope",
                "gwenview",
                "jellium-desktop-git",
                "kwalletmanager",
                "noto-fonts",
                "steam",
                "ttf-hack",
            }
        )
    if hostname == "phobos":
        packages.update(
            {
                "fastflowlm",
                "fprintd",
                "lemonade-server",
            }
        )
    if hostname in ("mars", "phobos"):
        packages.update(
            {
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
                "inkscape",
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
                "vulkan-radeon",  # amdgpu
                "vulkan-virtio",
                "wine",
                "wireshark-qt",
                "xboxdrv",
                "paru",
            }
        )
    if hostname in EFI_SHELL_HOSTS:
        packages.add("edk2-shell")
    if hostname in ("lounge-htpc", "mars"):
        packages.update(
            {
                "linux",
                "linux-headers",
            }
        )
    if hostname in ("lounge-htpc", "mars", "phobos"):
        packages.update(
            {
                "plymouth",
                "plymouth-kcm",
            }
        )
    if hostname == "mars":
        packages.update(
            {
                "digikam",
            }
        )
    if hostname in ("lounge-htpc", "phobos", "sol"):
        packages.update(
            {
                "linux-lts",
                "linux-lts-headers",
            }
        )
    return packages


def expected_package_dependencies(hostname):
    """The dependencies to have along with each package, if it is installed."""
    dependencies = {
        "86box": {
            "86box-roms",
        },
        "android-tools": {
            "android-udev",
        },
        "ark": {
            "7zip",
            "arj",
            "lrzip",
            "lzop",
            "unarchiver",
            "unrar",
        },
        "asusctl": {
            "supergfxctl",
        },
        "breeze": {
            "breeze-gtk",
        },
        "cdemu-daemon": {
            "pulse-native-provider",
            "vhba-module-dkms" if hostname == "sol" else "vhba-module",
        },
        "cmake": {
            "ninja",
        },
        "devtools": {
            "bat",
            "btrfs-progs",
            "nvchecker",
        },
        "digikam": {
            "hugin",
            "qt6-imageformats",
        },
        "dolphin": {
            "ffmpegthumbs",
            "kde-cli-tools",
            "kdegraphics-thumbnailers",
            "kio-admin",
            "konsole",
            "purpose",
        },
        "gimp": {
            "alsa-lib",
            "cfitsio",
            "ghostscript",
            "gjs",
            "gutenprint",
            "gvfs",
        },
        "gwenview": {
            "kimageformats",
            "qt6-imageformats",
        },
        "gparted": {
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
        },
        "libvips": {
            "imagemagick",
            "libheif",
            "libjxl",
            "openslide",
            "poppler-glib",
            "python",
        },
        "neovim": {
            "wl-clipboard",
        },
        "networkmanager": {
            "bluez",
            "dhcpcd",
            "dnsmasq",
            "iptables",
            "iwd",
            "nftables",
            "systemd-resolvconf",
        },
        "libvirt": {
            "dmidecode",
            "dnsmasq",
            "gettext",
            "iptables",
            "lvm2",
            "qemu-desktop",
            "swtpm",
        },
        "kcrash": {
            "drkonqi",
        },
        "krita": {
            "kimageformats",
            "krita-plugin-gmic",
            "kseexpr",
            "libheif",
            "libjxl",
            "libmypaint",
            "poppler-qt6",
            "python-pyqt6",
        },
        "lutris": {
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
        },
        "noto-fonts": {
            "noto-fonts-cjk",
            "noto-fonts-emoji",
            "noto-fonts-extra",
        },
        "okular": {
            "ebook-tools",
            "kdegraphics-mobipocket",
            "unrar",
        },
        "perl-image-exiftool": {
            "perl-archive-zip",
            "perl-io-compress-brotli",
        },
        "pipewire": {
            "pipewire-alsa",
            "pipewire-jack",
            "pipewire-pulse",
        },
        "plasma-desktop": {
            "bluedevil",
            "kscreen",
            "packagekit-qt6",
            "plasma-nm",
            "plasma-pa",
        },
        "plasma-workspace": {
            "xdg-desktop-portal-gtk",
        },
        "print-manager": {
            "system-config-printer",
        },
        "powerdevil": {
            "power-profiles-daemon",
        },
        "python": {
            "python-setuptools",
            "python-pip",
            "sqlite",
            "xz",
            "tk",
        },
        "python-aiohttp": {
            "python-aiodns",
        },
        "udiskie": {
            "libappindicator",
        },
        "vulkan-radeon": {
            "lib32-vulkan-radeon",
        },
        "wine": {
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
        },
        "xdg-utils": {
            # needed to correctly identify .cbz as application/vnd.comicbook+zip
            "perl-file-mimeinfo",
        },
        "yazi": {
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
        },
        "yt-dlp": {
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
        },
    }
    if hostname in ("mars", "phobos"):
        dependencies["podman"] = {
            "apparmor",
            "btrfs-progs",
            "fuse-overlayfs",
            "podman-compose",
            "slirp4netns",
        }
        dependencies["docker"] = {
            "btrfs-progs",
            "docker-buildx",
            "pigz",
        }
    return dependencies


def expected_flatpaks(hostname):
    """The apps to have from each remote."""
    flatpaks = {
        "flathub": set(),
    }
    if hostname in ("mars", "phobos"):
        flatpaks["flathub"].update(
            {
                "com.bitwarden.desktop",
                "com.bitwig.BitwigStudio",
                "com.valvesoftware.Steam.CompatibilityTool.Proton-GE",
                "im.riot.Riot",
                "md.obsidian.Obsidian",
                "org.equeim.Tremotesf",
                "org.fooyin.fooyin",
                "org.prismlauncher.PrismLauncher",
                "org.signal.Signal",
            }
        )
    return flatpaks


def expected_flatpak_filesystems(hostname):
    """The paths each app may use."""
    # Note: using :ro will always result in a portal path like /run/user/1000/doc/74ae3507/Library
    match hostname:
        case "mars":
            # portal paths are not consistent,
            # likely due to /storage being an NFS mount.
            # eg. it could initially be /run/user/1000/doc/74ae3507/Library, but change to /run/user/1000/doc/efd6054f after a reboot
            return {"org.fooyin.fooyin": ["/storage/Audio/Library"]}
        case "phobos":
            return {"org.fooyin.fooyin": [f"{user.home()}/Audio/Library/:ro"]}
        case _:
            return {}


def expected_groups(hostname):
    """The groups each user is in."""
    groups = {}
    if hostname == "lounge-htpc":
        groups["lounge-htpc"] = {
            "audio",
            "games",
            "nopasswdlogin",
            #            "realtime",
            "video",
            "wheel",
        }
    if hostname in ("mars", "phobos"):
        groups["ar"] = {
            "audio",
            "cdemu",
            "docker",
            "games",  # for proton to automatically set niceness
            "realtime",
            "libvirt",
            "libvirt-qemu",
            "storage",
            "video",
            "wheel",
        }
    return groups


def expected_services(hostname):
    services = {
        "fstrim.timer",
        "logrotate.timer",
        "systemd-timesyncd.service",
    }
    if hostname in ("mars", "phobos"):
        services.update(
            {
                "avahi-daemon.service",
                "cups.service",
                "plasmalogin.service",
            }
        )
    if hostname in EFI_SHELL_HOSTS:
        services.add("systemd-boot-update.service")
    if hostname in ("lounge-htpc", "phobos", "sol"):
        services.update(
            {
                "smb.service",
            }
        )
    return services


async def ensure_packages(hostname):
    expected = expected_packages(hostname)
    installed = await pacman.installed()

    missing = expected - installed
    if missing:
        print("Installing missing packages ...")
        await pacman.install(sorted(missing))

    wrong_reason = (expected & installed) - await pacman.explicitly_installed()
    if wrong_reason:
        print("Marking packages as explicitly installed ...")
        await pacman.mark_explicit(sorted(wrong_reason))


async def ensure_package_dependencies(hostname):
    installed = await pacman.installed()
    expected = set()
    for package, dependencies in expected_package_dependencies(
        hostname
    ).items():
        if package in installed:
            expected.update(dependencies)

    missing = await pacman.unsatisfied(sorted(expected))
    if missing:
        print("Installing missing dependencies ...")
        await pacman.install(sorted(missing), asdeps=True)


async def ensure_flatpak_permissions(hostname, installed):
    for app, paths in expected_flatpak_filesystems(hostname).items():
        if app not in installed:
            continue
        current = await flatpak.permissions(app, "filesystems")
        for path in paths:
            # Flatpak leaves out the slash before a :ro or :rw suffix.
            if path.replace("/:", ":") not in current:
                print(f"Granting {app} access to {path}")
                await flatpak.override_filesystem(app, path)

    for app, sockets in EXPECTED_FLATPAK_SOCKETS.items():
        if app not in installed:
            continue
        for socket in sockets - await flatpak.permissions(app, "sockets"):
            print(f"Granting {app} socket {socket}")
            await flatpak.override_socket(app, socket)


async def ensure_flatpaks(hostname):
    if not shutil.which("flatpak"):
        return
    installed = await flatpak.list_installed()
    for remote, expected in expected_flatpaks(hostname).items():
        missing = expected - installed
        if missing:
            print(f"Installing missing flatpaks from {remote} ...")
            for app in sorted(missing):
                print(f"  Installing {app}")
                await flatpak.install(remote, app)
    await ensure_flatpak_permissions(hostname, installed)


async def ensure_users_in_expected_groups(hostname):
    for name, expected in expected_groups(hostname).items():
        current = {
            group.gr_name for group in grp.getgrall() if name in group.gr_mem
        }
        for group in sorted(expected - current):
            await users.add_to_group(name, group)


async def ensure_services(hostname):
    services = expected_services(hostname)
    if "power-profiles-daemon" in await pacman.installed():
        services.add("power-profiles-daemon.service")
    for service in sorted(services):
        await systemd.enable_now(service)


def ensure_using_systemd_resolved():
    source = pathlib.Path("/run/systemd/resolve/stub-resolv.conf")
    target = pathlib.Path("/etc/resolv.conf")
    if target.resolve() != source:
        print(f"Linking {target} to {source}")
        fs.link(target, source)


def install_efi_shell():
    source = pathlib.Path("/usr/share/edk2-shell/x64/Shell_Full.efi")
    target = pathlib.Path("/boot/shellx64.efi")
    if not fs.is_same(source, target):
        print("Installing", target)
        # Without its mode, which the boot partition cannot hold.
        shutil.copyfile(source, target)


def new(repo, args):
    args = cli.parse(COMMAND, args)
    if not pathlib.Path("/etc/arch-release").is_file():
        return errors.UnsupportedUpdate()
    hostname = host.name()

    async def run_as_root():
        if hostname in ("mars", "phobos"):
            ensure_using_systemd_resolved()
        if hostname in EFI_SHELL_HOSTS:
            install_efi_shell()

    async def run():
        await ensure_packages(hostname)
        await ensure_package_dependencies(hostname)
        await ensure_flatpaks(hostname)
        await ensure_users_in_expected_groups(hostname)
        await ensure_services(hostname)
        await sudo.run_update("public/99-arch-linux", "--as-root")

    return run_as_root if args.as_root else run
