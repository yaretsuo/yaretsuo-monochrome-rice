# yaretsuo-monochrome-rice

A minimalist, black-and-white Hyprland setup for Arch Linux with a CLI-first workflow.

![Hyprland desktop with Waybar and the Earth wallpaper](screenshots/desktop.png)

[Installation](#installation) · [Optional Firefox configuration](#optional-firefox-configuration) · [Uninstallation](#uninstallation)

## Installation

An existing Arch Linux installation is required.

```bash
git clone https://github.com/yaretsuo/yaretsuo-monochrome-rice.git
cd yaretsuo-monochrome-rice
./install.sh
sudo ./install.sh --system
sudo systemctl enable NetworkManager sddm
sudo reboot
```

## Desktop

### Hyprland

Hyprland uses SDR by default, with color management enabled and automatic HDR switching disabled (`render.cm_auto_hdr = 0`). To opt in on a supported display, set `cm = "hdr"` in its `hl.monitor` rule. [Hyprland documentation on colors and colorspaces](https://wiki.hypr.land/0.57.0/configuring/core/monitors/colors/)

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

The desktop uses Orchis-Monochrome for GTK, Papirus-Dark icons and the Bibata-Modern-Ice cursor. [Orchis upstream](https://github.com/vinceliuice/Orchis-theme) · [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) · [Bibata](https://github.com/ful1e5/Bibata_Cursor)

Hyprland starts `wl-clip-persist --clipboard regular` when available so you can paste after closing the source application. Cliphist records text and images during the session and clears its history at login. Press SUPER + V to restore an entry, or Esc to keep the current clipboard.

### GTK

The user installer deploys the complete, ready-to-use Orchis-Monochrome theme to `${XDG_DATA_HOME:-$HOME/.local/share}/themes/Orchis-Monochrome/` and manages `gtk-3.0/settings.ini` and `gtk-4.0/settings.ini` under `${XDG_CONFIG_HOME:-$HOME/.config}`. Both request Orchis-Monochrome and Papirus-Dark. Hyprland sets `GTK_THEME` for its session. The installer and Hyprland preserve the persistent GSettings GTK theme, icon theme and color scheme selections. Wayland GTK apps can take their icon theme from the desktop settings provider, so an existing Papirus-Dark selection continues to work and other desktop choices can take precedence over `settings.ini`. Libadwaita apps can keep their own styling and color-scheme preferences. The rice installs no global GTK CSS overrides.

The bundle comes from Orchis-Grey-Dark at upstream commit `a4c48a425e63808345e824495964bd9c2f462e04`, built with `-t grey -c dark -s standard --tweaks black`. The built theme, GPL-3.0 license, copyright notices and corresponding source are included. Installation needs no theme build or download. The package list still includes `orchis-theme`. [Provenance and local changes](themes/README.md)

### Kitty and Fastfetch

Kitty uses JetBrainsMono Nerd Font and disables saved window dimensions so new terminals tile correctly in Dwindle.

![Fastfetch and btop in side-by-side Kitty windows](screenshots/kitty-fastfetch.png)

Fastfetch automatically selects the distribution logo and renders it in grayscale. The configuration uses Nerd Font icons, aligned diamond separators, and grayscale swatches. It shows system, session, hardware, and locale details and omits the date. [Fastfetch configuration](fastfetch/config.jsonc)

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

### SDDM Monochrome Abstract

Monochrome Abstract pairs a monochrome abstract wave background with a minimalist, borderless login interface. It uses JetBrainsMono Nerd Font for the large 24-hour clock and date, with session, keyboard layout, and power controls along the bottom. The theme supports Qt 5 and Qt 6.

![SDDM greeter with an Arch Linux logo, a large clock, and a borderless sign-in form over black-and-white waves](screenshots/sddm.png)

From a graphical session with X11 or XWayland, preview the checkout's theme as your normal user. The preview closes after 30 seconds. Login and power actions are disabled in [SDDM test mode](https://github.com/sddm/sddm/wiki/Theming#testing), and the SDDM service keeps running as before.

```bash
timeout 30s env QT_QPA_PLATFORM=xcb sddm-greeter --test-mode --theme "$PWD/yaretsuo-monochrome-theme"
```

Use `sddm-greeter-qt6` for the Qt 6 preview when that binary is available. To install or update the theme, use the [optional system profile](#optional-system-profile).

### Firefox theme

Optional animated [Dark space theme](https://addons.mozilla.org/en-US/firefox/addon/nicothin-space/) for Firefox.

## Optional Firefox configuration

If you already use Firefox, you can apply these preferences manually to the profile of your choice. [Firefox preferences](firefox/user.js)

### Manual installation

1. In Firefox, visit `about:profiles` and open the **Root Directory** for the profile marked as currently in use. [Mozilla's profile guide](https://support.mozilla.org/en-US/kb/profile-manager-create-remove-switch-firefox-profiles)
2. Quit Firefox completely. If the profile already has a `user.js`, back it up before merging or replacing it.
3. Copy `firefox/user.js` from this checkout into the profile's **Root Directory** as `user.js`, alongside `prefs.js`. If you want to keep existing preferences from your backup, merge them into this file and keep one entry per preference.
4. Reopen Firefox. It applies the preferences from `user.js` each time that profile starts. [Mozilla's guide to profile files](https://support.mozilla.org/en-US/kb/profiles-where-firefox-stores-user-data)

### What it changes

- **Privacy and security.** Uses Standard Enhanced Tracking Protection, enables HTTPS-Only Mode and Global Privacy Control, and blocks notification and WebXR permissions by default. Disables telemetry and usage reporting, studies, Nimbus rollouts, and Firefox IP Protection.
- **Interface.** Sets a solid black new-tab background and hides the Firefox logo, search box, shortcuts, sponsored content, stories, highlights, and widgets including weather. Hides the bookmarks toolbar and starts with the sidebar closed. The sidebar is configured with open tabs, bookmarks, history, synced tabs, and passwords. Disables Firefox recommendations, address-bar search suggestions, and sponsored and non-sponsored Firefox Suggest results.
- **Usability.** Suppresses automatic translation prompts and blocks AI enhancements, which may affect translations. Disables the AI chatbot, password-saving prompts, and address and credit-card autofill. Hides the video Picture-in-Picture button and fullscreen warning, allows media autoplay by default, and disables Firefox account integration and Sync.

### Removal

Quit Firefox and remove the copied `user.js` from the profile directory. If you backed up an earlier `user.js`, you can restore it here. Removing `user.js` does not automatically reset previously applied preferences. After reopening Firefox, use `about:config` to reset the entries you want to return to Firefox defaults. [Mozilla's guide to resetting preferences](https://support.mozilla.org/en-US/kb/about-config-editor-firefox)

## Installer options

Run the user installer as your normal user. Use `--dry-run` to preview file and package plans.

```bash
./install.sh --dry-run
```

A user dry run prints the plans without writes or calls to pacman or sudo. A full install checks deployment conflicts and resolves all 63 packages through pacman before invoking `sudo pacman -S --needed`. After pacman succeeds, it deploys the user configuration and assets while preserving shell startup files and personal wallpapers. [Full package list](packages/all)

To install configuration and assets using your existing packages, use the configuration-only mode.

```bash
./install.sh --configs-only --dry-run
./install.sh --configs-only
```

If `wl-clip-persist` is missing, Hyprland skips that startup command and Cliphist history remains available with its usual dependencies.

For a package-only install, select the profiles you want.

```bash
./install.sh --packages core,desktop,media --dry-run
./install.sh --packages core,desktop,media
```

| Package profile | Contents |
|---|---|
| `all` | 63 packages, including the 62 original packages in their original order |
| `core` | Hyprland, Kitty, Waybar, Rofi, Mako, portals, themes, fonts and session utilities including `wl-clip-persist` |
| `desktop` | Yazi, file utilities, btop, udiskie, Qt appearance tools and NetworkManager CLI |
| `media` | MPV, Swayimg and preview tools |
| `audio` | PipeWire with PulseAudio compatibility and pulsemixer |
| `sddm` | SDDM and the Qt 5 modules required by the bundled theme |
| `optional` | Fastfetch, extra CLI utilities, fonts and PipeWire JACK compatibility |

Use `./install.sh --packages all` to install the full package list in package-only mode. Review the `audio` and `optional` profiles before applying them to a system with an existing PulseAudio or JACK setup. Pacman handles package conflicts and prompts.

### Optional system profile

The full installation includes the SDDM packages. To preview and deploy the theme and system drop-in separately, run these commands from a trusted checkout.

```bash
sudo ./install.sh --system --dry-run
sudo ./install.sh --system
```

This profile installs the theme in `/usr/share/sddm/themes/yaretsuo-monochrome-theme/` and selects it through `/etc/sddm.conf.d/yaretsuo-monochrome-rice.conf`. It refuses to overwrite unmanaged or package-owned system files. The dry run queries local package ownership without making changes. Service activation and restarts are manual. Another SDDM configuration file may take precedence over the drop-in.

## Upgrading

From the updated checkout, run `./install.sh --configs-only --dry-run`, then `./install.sh --configs-only`, using the same XDG paths as before. The dry run reports updates and conflicts. Move any edited managed file to a safe location before retrying, then merge the changes you want to keep. For checkouts installed before the manifest was introduced, follow the legacy migration steps. [Legacy migration](#migrate-a-legacy-installation)

When a bundled GTK file is renamed or dropped, the upgrade removes its unchanged managed copy or restores the original file if there is a backup. Resolve any local edits to retiring files before upgrading. A change that reuses a file path as a directory or vice versa is reported as a conflict. Existing manifests work with the same deployment roots.

To update a previously managed SDDM theme, rerun the system profile commands from the updated checkout. [Optional system profile](#optional-system-profile)

## Recovery

### Paths and backups

| Purpose | Location | Default base directory |
|---|---|---|
| Application configuration | `$XDG_CONFIG_HOME` | `~/.config` |
| Bundled wallpapers and cursor files | `$XDG_DATA_HOME/yaretsuo-monochrome-rice` | `~/.local/share` |
| Bundled GTK theme | `$XDG_DATA_HOME/themes/Orchis-Monochrome` | `~/.local/share` |
| Manifest, journal and backups | `$XDG_STATE_HOME/yaretsuo-monochrome-rice` | `~/.local/state` |

Unset, empty and relative XDG values use the defaults. Use real directories for the deployment roots. The scripts reject symlinks in managed paths and their parent directories. The project state directory is private and must have mode `0700`. Keep the same effective XDG paths for installation, upgrades and removal. For cursor discovery by XCursor clients, choose a data path without a colon, which XCursor treats as a list separator.

Installation checks file conflicts before applying changes. Before replacing a different, pre-existing user file, it saves the original under `backups/<transaction>/config/` or `backups/<transaction>/data/` in the project state directory. Identical unmanaged files stay unmanaged. The manifest records SHA-256 digests and permission modes. Keep it with the original backups. Re-running the same deployment leaves matching files and earlier backups alone. An upgrade stops before changing files if a managed file has local edits. Move your edited copy aside before retrying, then merge the changes you want to keep.

The system profile keeps its own manifest, journal and backups in `/var/lib/yaretsuo-monochrome-rice`.

### Interrupted deployments

The journal is `journal.log` in the state directory. Before the manifest is committed, command errors and catchable termination signals trigger rollback of deployed files only. An abrupt kill or power loss can leave a `.transaction.*` directory. The scripts stop if they find one. Review the journal and use the `before/` copies to reconcile interrupted file changes before moving the transaction aside and retrying with `--dry-run`. Backups and the journal are retained after uninstallation and may contain private configuration data. Removing tracked paths outside the bundled GTK theme from the installer inventory may require the checkout that originally deployed them.

## Uninstallation

```bash
./uninstall.sh --dry-run
./uninstall.sh
```

Uninstallation removes unchanged files recorded in the manifest and restores their original backups where present. It also restores a backup if its destination is missing. It keeps edited files and symlink conflicts, reports them with a nonzero exit status and proceeds with independent files. To recover the original behind an edited file, move the edited copy to a safe location, review the restore with `--dry-run` and rerun the uninstaller. Application directories, personal files and packages are kept.

Uninstallation restores previous GTK settings files from their backups. If you selected Orchis-Monochrome in GSettings, select your previous theme before uninstalling. When the current value can be read, the uninstaller stops before removing a GTK stylesheet that choice still needs. The dry run prints this check without querying GSettings, since a query can create runtime files. The uninstaller also reports readable GTK settings or Hyprland configurations that will remain and explicitly reference the theme. Restart Hyprland and GTK apps to pick up the restored settings.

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
