**English** | [简体中文](README.zh-CN.md)

# Aether SDDM theme

Aether's standalone login screen, forked from Caelestia SDDM Minimalist V2 (`caelestia-sddm`).
It keeps the Minimalist V2 layout and adds:

- Scheme, wallpaper and avatar synced from Aether (`~/.local/state/aether`, `~/.config/aether`).
- The lock screen's password animation: every new dot starts as a random Material 3 shape, pops
  in, then morphs into a circle.
- `theme.conf` rendered directly from `~/.local/state/aether/scheme.json`, so Aether's CLI needs
  no SDDM-specific template for the colors.

## Install

From AUR:

```sh
yay -S aether-sddm-git
```

The package's post-install message explains the two ways to select it. Either pick `Aether SDDM` in
KDE's Login Screen (SDDM) settings and run `aether-sddm-setup --no-sddm-config`, or run
`aether-sddm-setup` to write `/etc/sddm.conf.d/zz-aether.conf`, wire up Aether's postHooks and run
the first sync. `zz-aether.conf` takes precedence over KDE's login screen config, so changing the
theme in KDE later may have no effect while that file exists.

From this repository, as your desktop user (the script re-executes itself with sudo):

```sh
./install.sh
```

It installs to `/usr/share/sddm/themes/aether`, selects it via
`/etc/sddm.conf.d/zz-aether.conf` (sorted after the `caelestia` package's drop-in), updates
`theme.postHook` / `wallpaper.postHook` in `~/.config/aether/cli.json`, and runs the first sync.

Restart SDDM or reboot after installing:

```sh
sudo systemctl restart sddm
```

The old `caelestia` theme is left in place as a fallback; switching back is changing `Current=` in
`/etc/sddm.conf.d/zz-aether.conf` (or removing that file).

The password dots use the same `M3Shapes` `MaterialShape` QML module as Aether
(`qt6-m3shapes-git`); without it the greeter cannot load the theme. The bundled
`assets/google-sans-flex/GoogleSansFlex.ttf` is copied into the installed theme, with its
license alongside it.

## How sync works

`scripts/sync.sh` runs as root through Aether's `cli.json` postHook after every scheme or wallpaper
change. It:

1. Renders `theme.conf` from `~/.config/aether/templates/sddm-theme.conf` if present, otherwise
   from `theme.conf.template` in this directory, filling `{{ <colour>.hex }}` from
   `~/.local/state/aether/scheme.json`.
2. Copies `~/.face.icon` and `~/.face` into `assets/`.
3. Copies the current wallpaper (or video) from `~/.local/state/aether/wallpaper/current` into
   `assets/background`, preserving the video extension.
4. Clears `/var/lib/sddm/.cache/sddm-greeter-qt6` so the next greeter start re-reads the theme.

The `.face*` copies are made because the SDDM greeter runs as the `sddm` user and cannot read a
private home directory.

`PKGBUILD` / `.SRCINFO` publish the `aether-sddm-git` AUR package. GitHub Actions
(`.github/workflows/aur.yml`) rebuilds the package and pushes it to AUR when `PKGBUILD` changes;
it needs an `AUR_SSH_PRIVATE_KEY` repository secret holding an AUR SSH key.

## Files

- `Main.qml`, `components/`, `singletons/`, `components/shapes/` — theme code.
- `theme.conf` — defaults until the first sync; overwritten by sync.
- `theme.conf.template` — UI defaults with color placeholders.
- `scripts/sync.sh` — Aether state -> SDDM theme sync.
- `install.sh` — installs the theme, selects it and wires the Aether postHooks.
- `assets/google-sans-flex/` — bundled Google Sans Flex font and its license.
- `metadata.desktop`, `aether-sddm.qmlproject` — theme metadata.
- `PROVENANCE.md` — origin and adaptation notes for the imported theme and animation.
