#!/bin/bash
# No -e: every step reports its own failure instead of dying silently.
set -uo pipefail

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

mkdir -p "$WORKSPACE" /data/rscode || fatal "cannot create /data/rscode"

# Download the RSCode Linux release (.deb) once, cache it in /data.
DEB="/data/rscode/RSCode-latest-linux-$RS_ARCH.deb"
if [ ! -f "$DEB" ]; then
  log "Fetching latest RSCode release for linux-$RS_ARCH..."
  DEB_URL="$(curl -fsSL https://api.github.com/repos/rokartur/rscode/releases/latest \
    | grep browser_download_url \
    | grep "linux-$RS_ARCH.deb" \
    | cut -d '"' -f 4 \
    | head -n1 || true)"
  [ -n "$DEB_URL" ] || fatal "No linux-$RS_ARCH .deb asset found in latest release"
  curl -fL -o "$DEB" "$DEB_URL" || fatal "download of $DEB_URL failed"
fi

# Extract the .deb (no root install needed).
APP=/data/rscode/app
if [ ! -x "$APP/usr/bin/rscode" ]; then
  rm -rf "$APP"
  dpkg-deb -x "$DEB" "$APP" || fatal "dpkg-deb extraction failed"
fi
RSBIN="$(find "$APP" -type f -name rscode -perm -u+x | head -n1 || true)"
[ -n "$RSBIN" ] || fatal "rscode binary not found in extracted package"
log "binary: $RSBIN"

# The .deb is extracted without apt dependency resolution; surface any
# missing shared libraries in the add-on log instead of a bare exit 127.
MISSING="$(ldd "$RSBIN" 2>/dev/null | awk '/not found/{print $1}' | sort -u | tr '\n' ' ' || true)"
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
"$RSBIN" --user-data-dir /data/rscode-data "$WORKSPACE" $EXTRA_ARGS
RC=$?
log "RSCode exited with code $RC"
exit $RC