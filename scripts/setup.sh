#!/usr/bin/env bash
# Select the installed Aether SDDM theme and wire Aether's theme/wallpaper postHooks.
set -euo pipefail

THEME_DIR=/usr/share/sddm/themes/aether
CONF=/etc/sddm.conf.d/zz-aether.conf
HOOK="sudo $THEME_DIR/scripts/sync.sh --posthook"
WRITE_SDDM_CONFIG=1

for arg in "$@"; do
    case "$arg" in
        --no-sddm-config)
            WRITE_SDDM_CONFIG=0
            ;;
        -h|--help)
            cat <<'EOF'
Usage: aether-sddm-setup [--no-sddm-config]

Selects the Aether SDDM theme, points Aether's postHooks at it and runs the first sync.
  --no-sddm-config  do not write /etc/sddm.conf.d/zz-aether.conf (for KDE-selected theme)
EOF
            exit 0
            ;;
        *)
            echo "ERROR: unknown option: $arg" >&2
            exit 2
            ;;
    esac
done

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    exec sudo -E -- "$0" "$@"
fi

REAL_USER="${SUDO_USER:-}"
if [ -z "$REAL_USER" ] || [ "$REAL_USER" = root ]; then
    echo "ERROR: run this as your desktop user; it re-executes itself with sudo." >&2
    exit 1
fi
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
if [ -z "$REAL_HOME" ] || [ "$REAL_HOME" = "/" ]; then
    echo "ERROR: could not determine a home directory for $REAL_USER." >&2
    exit 1
fi

if [ ! -x "$THEME_DIR/scripts/sync.sh" ]; then
    echo "ERROR: $THEME_DIR/scripts/sync.sh not found; install aether-sddm-git first." >&2
    exit 1
fi

if [ "$WRITE_SDDM_CONFIG" -eq 1 ]; then
    install -d -o root -g root -m 0755 /etc/sddm.conf.d
    install -o root -g root -m 0644 /dev/stdin "$CONF" <<'EOF'
[General]
GreeterEnvironment=QML_XHR_ALLOW_FILE_READ=1,QT_QPA_PLATFORM=xcb

[Theme]
Current=aether
EOF
    echo "✓ Selected theme via $CONF"
    echo "WARNING: $CONF overrides KDE's login screen selection; changing the theme in KDE later may have no effect." >&2
    echo "         Delete $CONF if you want KDE to manage the theme instead." >&2
else
    if [ -f "$CONF" ]; then
        echo "WARNING: $CONF exists and overrides KDE's login screen selection; remove it if KDE should manage the theme." >&2
    fi
    echo "Theme selection left to KDE; choose Aether SDDM in System Settings."
fi

# Point Aether's scheme/wallpaper postHook at the installed theme path.
python3 - "$REAL_HOME/.config/aether/cli.json" "$HOOK" "$REAL_USER" <<'PY'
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
    data = json.loads(path.read_text(encoding="utf-8"))
else:
    data = {}

changed = False
for section in ("theme", "wallpaper"):
    conf = data.setdefault(section, {})
    old = conf.get("postHook")
    if not old or "/sddm/themes/" in old:
        if old != hook:
            conf["postHook"] = hook
            changed = True

if changed:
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
    print(f"✓ Updated postHook in {path}")
else:
    print(f"✓ postHook in {path} already points at the Aether SDDM theme")
PY

SUDO_USER="$REAL_USER" "$THEME_DIR/scripts/sync.sh"

cat <<'EOF'
Setup complete. Restart SDDM or reboot to see the theme, e.g.:
    sudo systemctl restart sddm
EOF
