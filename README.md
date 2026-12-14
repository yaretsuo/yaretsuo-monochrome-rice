# yaretsuo-monochrome-rice

A minimalist, black-and-white Hyprland setup for Arch Linux with a CLI-first workflow.

![Hyprland desktop with Waybar and the Earth wallpaper](screenshots/desktop.png)

[Installation](#installation) · [Uninstallation](#uninstallation) · [Release notes](RELEASE_NOTES.md)

## Getting started

Use an existing Arch Linux installation with working graphics. By default, the installer requests all [62 original packages](packages/all) from commit `a0b8b7b` and deploys the user configuration and assets. The named profiles below are available for selective package installation.

| Package profile | Contents |
|---|---|
| `all` | All 62 original packages in their original order |
| `core` | Hyprland, Kitty, Waybar, Rofi, Mako, portals, themes, fonts and session utilities |
| `desktop` | Yazi, file utilities, btop, udiskie, Qt appearance tools and NetworkManager CLI |
| `media` | MPV, Swayimg and preview tools |
| `audio` | PipeWire with PulseAudio compatibility and pulsemixer |
| `sddm` | SDDM and the Qt 5 modules required by the bundled theme |
| `optional` | Fastfetch, extra CLI utilities, fonts and PipeWire JACK compatibility |

Review the `audio` and `optional` profiles before applying them to a system with an existing PulseAudio or JACK setup. Pacman handles package conflicts and prompts. The file rollback described below covers deployment only.

## Desktop

### Hyprland

| Action | Bind |
| --- | --- |
| Terminal | SUPER + Q |
| File manager | SUPER + E |
| Process viewer | SUPER + Z |
| Close app | SUPER + C |
| Screenshot | SUPER + S |
| Fullscreen | SUPER + F |
| Clipboard history | SUPER + V |
| Wallpaper selector | SUPER + W |
| App launcher | Left SUPER on release |
| Switch workspace | SUPER + 1–5 |
| Move or resize a window | SUPER + left or right mouse button |

The desktop uses the [Bibata-Modern-Ice cursor](https://github.com/ful1e5/Bibata_Cursor), the [Orchis GTK theme](https://github.com/vinceliuice/Orchis-theme), and [Papirus icons](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme).

### Kitty and Fastfetch

Kitty uses JetBrainsMono Nerd Font and disables saved window dimensions so new terminals tile correctly in Dwindle.

![Fastfetch and btop in side-by-side Kitty windows](screenshots/kitty.png)

The [Fastfetch configuration](fastfetch/config.jsonc) pairs a white-and-gray Arch logo with Nerd Font icons, aligned diamond separators, and grayscale swatches. It detects system, session, hardware, and locale details at runtime.

Use Fastfetch from the `all` or `optional` package profile. Run `fastfetch` manually after installation, or run `fastfetch -c fastfetch/config.jsonc` from the checkout to preview it. The installer deploys the configuration to `$XDG_CONFIG_HOME/fastfetch/config.jsonc`, with `~/.config/fastfetch/config.jsonc` as the default. Terminal startup stays unchanged.

### Waybar

Five workspaces appear on the left, the clock sits in the middle, and the tray, keyboard layout, audio, network and battery modules are on the right.

### Rofi

Release the left Super key to open the application launcher.

![Rofi launcher with a black panel and a white border](screenshots/rofi.png)

### Yazi

The configuration targets Yazi 26.9.1. It uses a monochrome theme, a 1:3:4 pane ratio, natural sorting with directories first, and a size column. Hidden files and directories are hidden at startup.

![Yazi in Kitty with file sizes and an inline preview of the Earth wallpaper](screenshots/yazi.png)

| Action | Bind |
| --- | --- |
| Navigate folders | ← / → |
| Open the selection, including supported archives | Enter |
| Move to trash | `d` |
| Delete permanently | Shift + D |
| Toggle selection | `v` |
| Search by filename | `s` |
| Toggle hidden files and directories | `.` |

### Swayimg

Opening an image from Yazi launches Swayimg. The Lua configuration for Swayimg 5.7 fits the image to the viewer, uses a black background, and hides text overlays.

![Swayimg displaying an Arch Linux wallpaper on a black background](screenshots/swayimg.png)

### MPV and Mako

MPV uses ModernX playback controls. Mako uses dark notifications with a thin white border.

### AWWW

Press SUPER + W to choose a bundled wallpaper or an image from `~/Pictures`. If both folders contain a file with the same name, the copy in `~/Pictures` takes precedence.

### SDDM Dark Glass

Dark Glass pairs a monochrome mountain wallpaper with a frosted sign-in panel, JetBrains Mono, and a 24-hour clock with the date. The greeter includes password visibility, a session picker, keyboard navigation, sign-in feedback, and restart and shutdown controls. The theme embeds a preblurred background for the panel and uses the existing package set.

![SDDM Dark Glass greeter with a frosted sign-in panel over a monochrome mountain landscape](screenshots/sddm.png)

From a graphical session with X11 or XWayland, preview the checkout's theme as your normal user. The preview closes after 30 seconds. Login and power actions are disabled in [SDDM test mode](https://github.com/sddm/sddm/wiki/Theming#testing), and the SDDM service keeps running as before.

```bash
timeout 30s env QT_QPA_PLATFORM=xcb sddm-greeter --test-mode --theme "$PWD/yaretsuo-monochrome-theme"
```

Use `sddm-greeter-qt6` for the Qt 6 preview when that binary is available. To install or update the theme, use the [optional system profile](#optional-system-profile).

### Firefox theme

Optional animated [Dark space theme](https://addons.mozilla.org/en-US/firefox/addon/nicothin-space/) for Firefox.

## Installation

From a checkout containing this update, preview the file and package plans as your normal user. Run the second command when you are ready to apply them.

```bash
./install.sh --dry-run
./install.sh
```

A user dry run prints the plans without writes or calls to pacman or sudo. A full install checks deployment conflicts and resolves the original 62 packages through pacman before invoking `sudo pacman -S --needed`. After pacman succeeds, it deploys the user configuration and assets. Shell startup files and personal wallpapers stay in place.

The original list includes `linux`, `linux-firmware`, `grub` and `efibootmgr`. Pacman installs them as packages and runs its normal hooks. The installer does not run `grub-install`, regenerate the GRUB configuration, or change firmware boot entries. Package changes are outside the file rollback.

To install configuration and assets using your existing packages, use the configuration-only mode.

```bash
./install.sh --configs-only --dry-run
./install.sh --configs-only
```

For a package-only install, select the profiles you want.

```bash
./install.sh --packages core,desktop,media --dry-run
./install.sh --packages core,desktop,media
```

Use `./install.sh --packages all` for the full package list. Package-only commands leave user configuration and assets alone. Network and audio service activation remain under your control.

### Upgrading

From the updated checkout, rerun the configuration-only commands above with the same XDG paths. The dry run reports updates and conflicts. Move any edited managed file to a safe location before retrying, then merge the changes you want to keep. For checkouts installed before the manifest was introduced, follow [legacy migration](#migrate-a-legacy-installation).

### Optional system profile

The full installation includes the SDDM packages. To deploy the theme and system drop-in separately, run these commands from a trusted checkout:

```bash
sudo ./install.sh --system --dry-run
sudo ./install.sh --system
```

This profile installs the theme in `/usr/share/sddm/themes/yaretsuo-monochrome-theme/` and selects it through `/etc/sddm.conf.d/yaretsuo-monochrome-rice.conf`. It refuses to overwrite unmanaged or package-owned system files. The dry run queries local package ownership without making changes. Service activation and restarts are manual. Another SDDM configuration file may take precedence over the drop-in.

To update a previously managed theme, run the same commands from the new checkout. The system profile keeps its own manifest, journal and backups in `/var/lib/yaretsuo-monochrome-rice`.

### Paths and backups

| Purpose | Location | Default base directory |
|---|---|---|
| Application configuration | `$XDG_CONFIG_HOME` | `~/.config` |
| Bundled wallpapers and cursor files | `$XDG_DATA_HOME/yaretsuo-monochrome-rice` | `~/.local/share` |
| Manifest, journal and backups | `$XDG_STATE_HOME/yaretsuo-monochrome-rice` | `~/.local/state` |

Unset, empty and relative XDG values use the defaults. Use real directories for the deployment roots. The scripts reject symlinks in managed paths and their parent directories. The project state directory is private and must have mode `0700`. Keep the same effective XDG paths for installation, upgrades and removal. For cursor discovery by XCursor clients, choose a data path without a colon, which XCursor treats as a list separator.

Installation checks file conflicts before applying changes. Before replacing a different, pre-existing user file, it saves the original under `backups/<transaction>/config/` or `backups/<transaction>/data/` in the project state directory. Identical unmanaged files stay unmanaged. The manifest records SHA-256 digests and permission modes. Keep it with the original backups. Re-running the same deployment leaves matching files and earlier backups alone. An upgrade stops before changing files if a managed file has local edits. Move your edited copy aside before retrying, then merge the changes you want to keep.

The journal is `journal.log` in the state directory. File changes roll back on command errors and catchable termination signals before the manifest is committed. An abrupt kill or power loss can leave a `.transaction.*` directory. The scripts stop if they find one. Review the journal and use the `before/` copies to reconcile interrupted file changes before moving the transaction aside and retrying with `--dry-run`. Backups and the journal are retained after uninstallation and may contain private configuration data. An altered inventory that removes a tracked path may require the checkout that installed it to perform removal.

## Uninstallation

```bash
./uninstall.sh --dry-run
./uninstall.sh
```

Uninstallation removes unchanged files recorded in the manifest and restores their original backups where present. It also restores a backup if its destination is missing. It keeps edited files and symlink conflicts, reports them with a nonzero exit status and proceeds with independent files. To recover the original behind an edited file, move the edited copy to a safe location, review the restore with `--dry-run` and rerun the uninstaller. Application directories, personal files and packages are kept.

Remove the optional SDDM profile separately with `sudo ./uninstall.sh --system --dry-run` and then `sudo ./uninstall.sh --system`.

### Migrate a legacy installation

If there is no manifest, the new uninstaller exits without deleting files. To migrate:

1. Copy your current configuration, relevant assets and `~/.config-backup` somewhere safe. The old installer used `~/.config-backup/backup_*` for configuration directories it moved.
2. Compare individual files with your saved originals and the revision you installed. Restore the originals you can verify. Retain anything whose ownership is uncertain. Review `~/.bashrc`, `~/Pictures`, `~/.icons/default` and any old SDDM or cursor deployment individually. Check pacman ownership before touching system files.
3. Run `./install.sh --dry-run`, review the plan, then install. The new manifest covers files deployed by this run. Keep your legacy copies until you have verified the result.

Run `./tests/install.sh` as a normal user to exercise deployment in isolated temporary directories. The package tests use stand-ins for pacman and sudo to verify the exact package list and operation order.

## Troubleshooting background issues

Q: My background didn't apply, what should I do?

A: Press SUPER + Q and check the daemon with `awww query`. If no daemon is running, start `awww-daemon` in a separate terminal. Once the daemon is ready, press SUPER + W or apply a bundled wallpaper directly:

```bash
data_home=${XDG_DATA_HOME:-}
[[ $data_home == /* ]] || data_home=$HOME/.local/share
awww img "$data_home/yaretsuo-monochrome-rice/wallpapers/archlinux.png"
```

## Troubleshooting resolution issues

Q: How to set my resolution and refresh rate?

A: Press SUPER + Q and write:
```bash
hyprctl monitors
```
Use the output name shown by Hyprland, such as `DP-1` or `HDMI-A-1`.

```bash
config_home=${XDG_CONFIG_HOME:-}
[[ $config_home == /* ]] || config_home=$HOME/.config
vim "$config_home/hypr/hyprland.lua"
```

Edit the existing `hl.monitor({ ... })` rule. For example, use the following Lua for a `DP-1` display at 1920×1080 and 144 Hz:

```lua
hl.monitor({ output = "DP-1", mode = "1920x1080@144", position = "auto", scale = 1 })
```
