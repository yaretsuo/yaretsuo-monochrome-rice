# Orchis-Monochrome

Orchis is by vinceliuice and licensed under GPL-3.0. The ready-to-use bundle was copied from the installed `Orchis-Grey-Dark` directory. It matches a clean build of upstream commit `a4c48a425e63808345e824495964bd9c2f462e04` using the command below. With no GNOME Shell installed, the upstream builder selected its Shell 48 stylesheet. Only the standard-DPI theme directory is bundled. The upstream builder also emits separate Xfwm HiDPI theme directories. [Pinned upstream source](https://github.com/vinceliuice/Orchis-theme/tree/a4c48a425e63808345e824495964bd9c2f462e04) · [GPL-3.0 license](Orchis-Monochrome/COPYING)

```bash
./install.sh -d /path/to/staging -t grey -c dark -s standard --tweaks black
```

This command is for maintainers rebuilding from a private copy of upstream source with SassC available. The rice installer copies the built theme files.

The source archive contains the pinned upstream tree, including Sass, assets, build scripts and original notices. It omits the prebuilt theme tarballs under `release/`. [Corresponding upstream source](orchis-source-a4c48a4.tar.xz)

Local changes to the installed upstream theme

- Renamed the directory and its theme identifiers in `index.theme` to `Orchis-Monochrome`. Set the metatheme defaults to Papirus-Dark icons and Bibata-Modern-Ice cursors to match the rice.
- Updated the display name and description in the three Metacity XML files. The original author and copyright fields are retained.
- Checked that all 65 symlinks resolve to regular files inside the original theme, then materialized them from their targets. The final tree has 501 regular files and zero symlinks.
- Verified that the bundled CSS has zero imports and that all 264 relative CSS URL references resolve within the theme. Two additional URLs in the Shell stylesheet refer to GNOME Shell’s built-in resources. The GTK 2 includes and image references and the Metacity image references also resolve locally.
