# yaretsuo-monochrome-rice

A minimalist, black-and-white Hyprland setup for Arch Linux with a CLI-first workflow.

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/3c234c2b-5f65-4578-9164-607fa438bd80" />

# Getting started

Use an existing Arch Linux installation with working graphics. By default, the installer requests all [62 original packages](packages/all) from commit `a0b8b7b` and deploys the user configuration and assets. The named profiles below are available for selective package installation.

| Package profile | Contents |
|---|---|
| `all` | All 62 original packages in their original order |
| `core` | Hyprland, Kitty, Waybar, Rofi, Mako, portals, themes, fonts and session utilities |
| `desktop` | Yazi, file utilities, btop, udiskie, Qt appearance tools and NetworkManager CLI |
| `media` | MPV, Swayimg and preview tools |
| `audio` | PipeWire with PulseAudio compatibility and pulsemixer |
| `sddm` | SDDM and the Qt 5 modules required by the bundled theme |
| `optional` | Extra CLI utilities, fonts and PipeWire JACK compatibility |

Review the `audio` and `optional` profiles before applying them to a system with an existing PulseAudio or JACK setup. Pacman handles package conflicts and prompts. The file rollback described below covers deployment only.

# Hyprland

| App | Bind |
|----------|----------|
| Terminal | SUPER + Q |
| File Manager | SUPER + E |
| Process viewer | SUPER + Z |
| Close app | SUPER + C |
| Screenshot | SUPER + S |
| Fullscreen | SUPER + F |
| Clipboard history | SUPER + V |
| Wallpaper selector | SUPER + W |
| App launcher | SUPER |

Cursor: [Bibata-Modern-Ice](https://github.com/ful1e5/Bibata_Cursor)

GTK theme: [Orchis](https://github.com/vinceliuice/Orchis-theme)

Icon theme: [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme)

# Waybar

There are 5 workspaces in the left module, the clock is in the middle and the tray is in the right:

<img width="1914" height="26" alt="image" src="https://github.com/user-attachments/assets/3504d0ac-e6db-4021-9a55-fc527c02abde" />

# Rofi

<img width="621" height="413" alt="image" src="https://github.com/user-attachments/assets/229666c5-6a13-4480-9909-4e50ad6afeaf" />

# Yazi

<img width="1920" height="1044" alt="image" src="https://github.com/user-attachments/assets/6b247af8-0403-45e7-9fcb-dd6008045441" />

| Action | Bind |
|----------|----------|
| Moving between folders | ← → |
| Unzip an archive | Enter |
| Trash file | D |
| Delete file permanently | SHIFT + D |
| Select multiple files | V |
| Global search | S |

# MPV

<img width="1253" height="744" alt="image" src="https://github.com/user-attachments/assets/bb1b4fce-ee60-4ae3-80aa-22ab06701026" />

# Mako

<img width="320" height="98" alt="image_2026-06-25_18-30-33" src="https://github.com/user-attachments/assets/885b1e73-e144-440b-b53f-d9a66b0088f2" />

# AWWW

Press SUPER + W to choose a bundled wallpaper or an image from `~/Pictures`. If both folders contain a file with the same name, the copy in `~/Pictures` takes precedence.

<img width="631" height="421" alt="image" src="https://github.com/user-attachments/assets/bff07871-904a-402b-913e-4451bf1c85d1" />

# SDDM login theme

<img width="1914" height="1074" alt="image" src="https://github.com/user-attachments/assets/e3930afb-5ad7-46cd-9720-bad6dfd3a090" />

# Firefox theme

<img width="1914" height="1038" alt="image" src="https://github.com/user-attachments/assets/e0f08d0f-38a6-42e4-9ba1-111ad291c43e" />

Beautiful animated [theme](https://addons.mozilla.org/en-US/firefox/addon/nicothin-space/) for firefox

# Installation

```bash
git clone https://github.com/yaretsuo/yaretsuo-monochrome-rice.git
cd yaretsuo-monochrome-rice
./install.sh --dry-run
./install.sh
```

Run these commands as your normal user. The installer checks deployment conflicts and resolves the original package list through pacman before invoking `sudo pacman -S --needed`. After pacman succeeds, it deploys the configuration and assets. The dry run prints both plans without writing files or invoking pacman or sudo. The installer leaves shell startup files, login services and existing personal wallpapers alone.

The original list includes `linux`, `linux-firmware`, `grub` and `efibootmgr`. Pacman installs them as packages and runs its normal hooks. The installer does not run `grub-install`, regenerate the GRUB configuration, or change firmware boot entries. Package changes are outside the file rollback.

To install configuration and assets without pacman or sudo, or install packages separately:

```bash
./install.sh --configs-only --dry-run
./install.sh --configs-only
./install.sh --packages core,desktop,media --dry-run
./install.sh --packages core,desktop,media
./install.sh --packages all
```

The selective profiles retain their previous package lists. Package-only commands leave the user configuration and assets alone. Network and audio service activation remain under your control.

### Optional system profile

The full installation includes the SDDM packages. To deploy the theme and system drop-in separately, run these commands from a trusted checkout:

```bash
sudo ./install.sh --system --dry-run
sudo ./install.sh --system
```

This profile installs the SDDM theme under `/usr/share/sddm/themes/` and a project-specific drop-in under `/etc/sddm.conf.d/`. It leaves existing unmanaged and package-owned files in place. Service activation and restarts are manual. Another SDDM configuration file may take precedence over the drop-in. The system profile has its own state under `/var/lib/yaretsuo-monochrome-rice`.

### Paths and backups

| Purpose | Location | Default base directory |
|---|---|---|
| Application configuration | `$XDG_CONFIG_HOME` | `~/.config` |
| Bundled wallpapers and cursor files | `$XDG_DATA_HOME/yaretsuo-monochrome-rice` | `~/.local/share` |
| Manifest, journal and backups | `$XDG_STATE_HOME/yaretsuo-monochrome-rice` | `~/.local/state` |

Unset, empty and relative XDG values use the defaults. Use real directories for the deployment roots. The scripts reject symlinks in managed paths and their parent directories. The project state directory is private and must have mode `0700`. Keep the same effective XDG paths for installation, upgrades and removal. For cursor discovery by XCursor clients, choose a data path without a colon, which XCursor treats as a list separator.

Installation checks file conflicts before applying changes. A different, pre-existing regular file is backed up under `backups/` in a unique directory before it is replaced. Identical unmanaged files stay unmanaged. The manifest records SHA-256 digests and permission modes. Re-running the same deployment leaves matching files and earlier backups alone. An upgrade stops before changing files if a managed file has local edits. Move your edited copy aside before retrying, then merge the changes you want to keep.

The journal is `journal.log` in the state directory. File changes roll back on command errors and catchable termination signals before the manifest is committed. An abrupt kill or power loss can leave a `.transaction.*` directory. Review the journal and the `before/` copies in that directory before moving it aside and retrying. Backups and the journal are retained after uninstallation. They may contain private configuration data. An altered inventory that removes a tracked path may require the checkout that installed it to perform removal.

# Uninstallation

```bash
./uninstall.sh --dry-run
./uninstall.sh
```

Uninstallation removes only unchanged files recorded in the manifest and restores their originals where present. It keeps edited files and symlink conflicts, reports them with a nonzero exit status and proceeds with independent files. Move an edited file to a safe location and rerun the uninstaller to restore its original backup. Application directories, personal files and packages are kept.

Remove the optional SDDM profile separately with `sudo ./uninstall.sh --system --dry-run` and then `sudo ./uninstall.sh --system`.

### Migrate a legacy installation

If there is no manifest, the new uninstaller exits without deleting files. To migrate:

1. Copy your current configuration, relevant assets and `~/.config-backup` somewhere safe. The old installer used `~/.config-backup/backup_*` for configuration directories it moved.
2. Compare individual files with your saved originals and the revision you installed. Restore the originals you can verify. Retain anything whose ownership is uncertain. Review `~/.bashrc`, `~/Pictures`, `~/.icons/default` and any old SDDM or cursor deployment individually. Check pacman ownership before touching system files.
3. Run `./install.sh --dry-run`, review the plan, then install. The new manifest covers files deployed by this run. Keep your legacy copies until you have verified the result.

Run `./tests/install.sh` as a normal user to exercise deployment in isolated temporary directories. The package tests use stand-ins for pacman and sudo to verify the exact package list and operation order.

# Troubleshooting background issues

Q: My background didn't apply, what should I do?

A: Press SUPER + Q and paste:
```bash
awww img "${XDG_DATA_HOME:-$HOME/.local/share}/yaretsuo-monochrome-rice/wallpapers/archlinux.png"
```
Reboot a computer

# Troubleshooting resolution issues

Q: How to set my resolution and refresh rate?

A: Press SUPER + Q and write:
```bash
hyprctl monitors
```
The terminal will print DP-1, HDMI-1 etc.

```bash
vim .config/hypr/hyprland.lua
```
You need to modify the first line of this file. If you got 1920x1080 resolution with 144 refresh rate connected via DisplayPort, paste this:
```bash
hl.monitor({ output = "DP-1", mode = "1920x1080@144", position = "auto", scale = 1 })
```
