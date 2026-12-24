#!/usr/bin/env bash
# Select the installed Aether SDDM theme and wire Aether's theme/wallpaper postHooks.
set -euo pipefail

THEME_DIR=/usr/share/sddm/themes/aether
SDDM_CONF_DIR=/etc/sddm.conf.d
CONF="$SDDM_CONF_DIR/zz-aether.conf"
KDE_CONF="$SDDM_CONF_DIR/kde_settings.conf"
HOOK="sudo $THEME_DIR/scripts/sync.sh --posthook"
WRITE_SDDM_CONFIG=1

die() {
    echo "ERROR: $*" >&2
    exit 1
}

warn() {
    echo "WARNING: $*" >&2
}

usage() {
    cat <<'EOF'
Usage: aether-sddm-setup [--no-sddm-config]

Selects the Aether SDDM theme, points Aether's postHooks at it and runs the first sync.
  --no-sddm-config  do not write /etc/sddm.conf.d/zz-aether.conf (for KDE-selected theme)
  -h, --help        show this help
EOF
}

for arg in "$@"; do
    case "$arg" in
        --no-sddm-config)
            WRITE_SDDM_CONFIG=0
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            usage >&2
            die "unknown option: $arg"
            ;;
    esac
done

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    command -v sudo >/dev/null 2>&1 || die "sudo is required (or run this script as your desktop user with sudo available)."
    exec sudo -E -- "$0" "$@"
fi

REAL_USER="${SUDO_USER:-}"
if [ -z "$REAL_USER" ] || [ "$REAL_USER" = root ]; then
    die "run this as your desktop user; it re-executes itself with sudo."
fi

command -v getent >/dev/null 2>&1 || die "getent is required but not found."
id -u "$REAL_USER" >/dev/null 2>&1 || die "user $REAL_USER does not exist."
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
[ -n "$REAL_HOME" ] && [ "$REAL_HOME" != "/" ] \
    || die "could not determine a home directory for $REAL_USER."

for cmd in python3 install; do
    command -v "$cmd" >/dev/null 2>&1 || die "required command not found: $cmd"
done

[ -d "$THEME_DIR" ] || die "$THEME_DIR not found; install aether-sddm-git first."
[ -f "$THEME_DIR/Main.qml" ] || die "$THEME_DIR looks incomplete (Main.qml missing)."
[ -x "$THEME_DIR/scripts/sync.sh" ] \
    || die "$THEME_DIR/scripts/sync.sh not found or not executable; reinstall aether-sddm-git."

if ! command -v sddm >/dev/null 2>&1 && [ ! -d /usr/share/sddm ]; then
    warn "SDDM does not appear to be installed; the theme is configured but no greeter will use it."
fi

if [ -z "$(find /usr/lib /usr/lib64 -maxdepth 4 -type d -name M3Shapes -print -quit 2>/dev/null)" ]; then
    warn "M3Shapes QML module (qt6-m3shapes-git) not found; the SDDM greeter may fail to load the theme."
fi

if [ ! -d "$SDDM_CONF_DIR" ] && [ "$WRITE_SDDM_CONFIG" -eq 1 ]; then
    install -d -o root -g root -m 0755 "$SDDM_CONF_DIR"
fi

if [ "$WRITE_SDDM_CONFIG" -eq 1 ]; then
    [ -d "$SDDM_CONF_DIR" ] || die "could not create $SDDM_CONF_DIR."

    conf_tmp=$(mktemp)
    trap 'rm -f -- "${conf_tmp:-}"' EXIT
    cat >"$conf_tmp" <<'EOF'
[General]
GreeterEnvironment=QML_XHR_ALLOW_FILE_READ=1,QT_QPA_PLATFORM=xcb

[Theme]
Current=aether
EOF
    install -o root -g root -m 0644 "$conf_tmp" "$CONF" \
        || die "could not write $CONF."
    rm -f -- "$conf_tmp"
    trap - EXIT

    echo "✓ Selected theme via $CONF"
    echo "WARNING: $CONF overrides KDE's login screen selection; changing the theme in KDE later may have no effect." >&2
    echo "         Delete $CONF if you want KDE to manage the theme instead." >&2
    if [ -f "$KDE_CONF" ]; then
        echo "         Found existing $KDE_CONF; it is now overridden while $CONF exists." >&2
    fi
else
    if [ -f "$CONF" ]; then
        warn "$CONF exists and overrides KDE's login screen selection; remove it if KDE should manage the theme."
    fi
    if [ ! -f "$KDE_CONF" ]; then
        warn "no KDE login screen config found yet; choose Aether SDDM in System Settings before rebooting."
    fi
    echo "Theme selection left to KDE; choose Aether SDDM in System Settings."
fi

# Point Aether's scheme/wallpaper postHook at the installed theme path.
python3 - "$REAL_HOME/.config/aether/cli.json" "$HOOK" "$REAL_USER" <<'PY' || die "could not update Aether cli.json; fix it and rerun."
import json
import os
import pwd
import shutil
import sys
from pathlib import Path

path = Path(sys.argv[1])
hook = sys.argv[2]
user = pwd.getpwnam(sys.argv[3])

if path.exists():
    if not path.is_file():
        raise SystemExit(f"{path} is not a regular file")
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise SystemExit(f"cannot parse {path}: {exc}")
    if not isinstance(data, dict):
        raise SystemExit(f"{path} must contain a JSON object")
else:
    data = {}

changed = False
for section in ("theme", "wallpaper"):
    conf = data.setdefault(section, {})
    if not isinstance(conf, dict):
        raise SystemExit(f"{path}: '{section}' must be a JSON object")
    old = conf.get("postHook")
    if old is not None and not isinstance(old, str):
        raise SystemExit(f"{path}: '{section}.postHook' must be a string")
    if not old or "/sddm/themes/" in old:
        if old != hook:
            conf["postHook"] = hook
            changed = True

if changed:
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.exists():
            os.chown(path.parent, user.pw_uid, user.pw_gid)
        tmp = path.with_name(path.name + ".tmp")
        tmp.write_text(json.dumps(data, indent=4, ensure_ascii=False) + "\n", encoding="utf-8")
        if path.exists():
            shutil.copymode(path, tmp)
        else:
            os.chmod(tmp, 0o644)
        os.chown(tmp, user.pw_uid, user.pw_gid)
        os.replace(tmp, path)
    except OSError as exc:
        raise SystemExit(f"cannot write {path}: {exc}")
    print(f"✓ Updated postHook in {path}")
else:
    print(f"✓ postHook in {path} already points at the Aether SDDM theme")
PY

SUDO_USER="$REAL_USER" "$THEME_DIR/scripts/sync.sh" \
    || die "first sync failed; the theme is configured, but colors/wallpaper may be stale (rerun: sudo $THEME_DIR/scripts/sync.sh --posthook)."

cat <<'EOF'
Setup complete. Restart SDDM or reboot to see the theme, e.g.:
    sudo systemctl restart sddm
EOF
