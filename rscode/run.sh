#!/bin/bash
set -euo pipefail

log() { echo "[rscode] $*"; }
fatal() { echo "[rscode] ERROR: $*" >&2; exit 1; }

# Add-on options live in /data/options.json (HA injects them at start).
OPTIONS=/data/options.json
if [ -f "$OPTIONS" ]; then
  WORKSPACE="$(jq -r '.workspace // "/config/rscode"' "$OPTIONS")"
  THEME="$(jq -r '.theme // "dark"' "$OPTIONS")"
  EXTRA_ARGS="$(jq -r '.args // ""' "$OPTIONS")"
else
  WORKSPACE=/config/rscode
  THEME=dark
  EXTRA_ARGS=""
fi
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64) RS_ARCH=x64 ;;
  aarch64) RS_ARCH=arm64 ;;
  *) fatal "Unsupported architecture: $ARCH" ;;
esac

mkdir -p "$WORKSPACE" /data/rscode

# Download the latest RSCode Linux release (.deb) once, cache it in /data.
if ! ls /data/rscode/RSCode-*-linux-"$RS_ARCH".deb >/dev/null 2>&1; then
  log "Fetching latest RSCode release for linux-$RS_ARCH..."
  DEB_URL="$(curl -fsSL https://api.github.com/repos/rokartur/rscode/releases/latest \
    | grep browser_download_url \
    | grep "linux-$RS_ARCH.deb" \
    | cut -d '"' -f 4 \
    | head -n1)"
  [ -n "$DEB_URL" ] || fatal "No linux-$RS_ARCH .deb asset found in latest release"
  curl -fL -o /data/rscode/rscode.deb "$DEB_URL"
fi

# Extract the .deb (no root install needed).
if [ ! -x /data/rscode/app/usr/bin/rscode ]; then
  rm -rf /data/rscode/app
  dpkg-deb -x /data/rscode/rscode.deb /data/rscode/app
fi
RSBIN="$(find /data/rscode/app -type f -name rscode -perm -u+x | head -n1)"
[ -n "$RSBIN" ] || fatal "rscode binary not found in extracted package"

# The .deb is extracted without apt dependency resolution; surface any
# missing shared libraries in the add-on log instead of a bare exit 127.
MISSING="$(ldd "$RSBIN" 2>/dev/null | awk '/not found/{print $1}' | sort -u | tr '\n' ' ')"
[ -z "$MISSING" ] || fatal "missing shared libraries: $MISSING"

# Virtual display + VNC server + noVNC web client on port 8080.
# xkbcomp emits harmless "Could not resolve keysym XF86..." warnings at
# startup; filter them so the add-on log stays readable.
Xvfb :99 -screen 0 1600x900x24 2> >(grep -viE "resolve keysym|xkbcomp" >&2 || true) &
sleep 2
x11vnc -display :99 -forever -shared -rfbport 5900 &
websockify --web=/usr/share/novnc 8080 localhost:5900 &

export DISPLAY=:99
if [ "$THEME" = "dark" ]; then
  export GTK_THEME=Adwaita:dark
fi
export ELECTRON_TRASH=trashcli

log "Starting RSCode on web desktop :8080 (workspace: $WORKSPACE)"
exec "$RSBIN" --user-data-dir /data/rscode-data "$WORKSPACE" $EXTRA_ARGS