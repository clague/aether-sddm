# Provenance

The Aether SDDM theme was split out of
[`clague/aether-shell`](https://github.com/clague/aether-shell), preserving its original import
history. This repository is licensed under GPL-3.0-only, matching the upstream projects.

| Area | Decision | Source commit | Original path | Local path | Kind | Notes |
|---|---|---|---|---|---|---|
| SDDM theme | `caelestia-sddm` | `d584aa0` | `themes/minimalistV2/` | repository root | `adapted` | Forked from the installed `caelestia-sddm-minimalistv2-git` package (`ItsABigIgloo/caelestia-sddm`). Metadata renamed to Aether SDDM; `scripts/sync.sh` rewritten to read `~/.local/state/aether` and render `theme.conf` from `scheme.json` (no `caelestia` CLI); `theme.conf.template` placeholders unchanged. The bundled Google Sans Flex font comes from Aether's `assets/google-sans-flex/` repository copy and keeps its license in `assets/google-sans-flex/LICENSE`. |
| SDDM password input animation | `aether-lock` | `0d7b47ab` | `modules/lock/center/InputField.qml` | `components/PasswordInput.qml` | `adapted` | Ports the lock screen's char pop: shuffled Material 3 shape queue, pop-in, hold, then morph to circle using `M3Shapes.MaterialShape`. Uses the theme's 15 px dots rather than the lock screen's font-sized glyphs. |
| SDDM theme install script | _(ours)_ | — | — | `install.sh` | `reimplemented` | Installs the theme, writes `/etc/sddm.conf.d/zz-aether.conf`, points `cli.json` postHooks at the installed sync script, and runs the first sync. |
