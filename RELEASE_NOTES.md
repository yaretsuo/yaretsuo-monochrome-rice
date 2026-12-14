# Release notes

## Desktop and applications

- **Fastfetch** adds a two-tone Arch Linux logo, Nerd Font icons, aligned diamond separators, and grayscale swatches. The installer deploys its configuration with the other user files. Run it manually in Kitty.
- **Yazi** uses the configuration, keymap, and theme sections supported by version 26.9.1. Hidden files and directories start hidden and can be toggled with `.`. The three-pane layout, size column, and natural sorting with directories first remain in place.
- **Swayimg** uses the 5.7 Lua API for a black viewer background, fit-to-window scaling, and hidden text overlays. Yazi opens images in Swayimg.
- **SDDM Dark Glass** adds a frosted sign-in panel over a monochrome mountain background, with a clock, password visibility toggle, session picker, and keyboard navigation. The optional system profile deploys the theme and its project-specific drop-in.
- **Hyprland, Kitty, and Rofi** use XDG-aware wallpaper and cursor paths, correct initial Kitty window sizing in Dwindle, and load the Rofi theme relative to its configuration.

## Installation and upgrades

- The installer keeps all 62 original packages in their original order and offers selective package profiles, a configuration-only mode, and dry runs.
- Managed files use a manifest, SHA-256 checksums, and backups. Deployment rolls back on failure, and uninstallation restores originals where backed up and preserves locally edited files.
- For an existing managed setup, preview the upgrade with `./install.sh --configs-only --dry-run` and apply it with `./install.sh --configs-only`. Use the same XDG paths as the original installation.
- The [README](README.md) includes six current screenshots and instructions for [installation](README.md#installation), [legacy migration](README.md#migrate-a-legacy-installation), and [uninstallation](README.md#uninstallation).
