#!/usr/bin/env bash
# SPDX-FileCopyrightText: Project Ro-ASD
# SPDX-License-Identifier: GPL-2.0-or-later
# Development only: start the rebuilt plasma-setup on a virtual X screen in a container.
#   tools/preview.sh start dark|light [RO_THEME_CHECKOUT]   start container "ro-psu-preview"
#   tools/preview.sh shot NAME                               screenshot to preview-out/NAME.png
#   tools/preview.sh fit                                     window to full screen (no window manager)
#   tools/preview.sh click X Y | key KEYS | type TEXT         drive the wizard (xdotool)
#   tools/preview.sh log | stop
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
name=ro-psu-preview
out="$root/preview-out"
x() { podman exec -e DISPLAY=:1 "$name" "$@"; }
case "${1:-}" in
start)
    scheme=$([[ "${2:-dark}" == light ]] && echo BreezeLight || echo BreezeDark)
    theme="${3:-$HOME/Documents/Ro-Theme}"
    mkdir -p "$out"
    mounts=(-v "$theme/platform/qml:/usr/share/ro-theme/qml:ro,Z"
            -v "$theme/platform/plasma/look-and-feel/org.ro.dark:/usr/share/plasma/look-and-feel/org.ro.dark:ro,Z"
            -v "$theme/platform/plasma/look-and-feel/org.ro.light:/usr/share/plasma/look-and-feel/org.ro.light:ro,Z"
            -v /usr/share/fonts:/usr/share/fonts/host:ro -v "$out:/out:Z")
    for dir in "$root"/modules/*/; do
        id=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "$dir/metadata.json")
        mounts+=(-v "$dir:/usr/share/plasma/packages/$id:ro,Z")
    done
    podman rm -f "$name" >/dev/null 2>&1 || true
    podman run -d --name "$name" --hostname localhost "${mounts[@]}" -e SCHEME="$scheme" ro-plasma-setup-preview sh -c '
        export HOME=/tmp/home DISPLAY=:1 QT_QPA_PLATFORM=xcb QT_QPA_PLATFORMTHEME=kde
        mkdir -p $HOME/.config && fc-cache -f >/dev/null 2>&1
        { cat /usr/share/color-schemes/$SCHEME.colors; printf "\n[General]\nColorScheme=$SCHEME\n[KDE]\nwidgetStyle=Breeze\n"; } > $HOME/.config/kdeglobals
        Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp & sleep 1
        exec dbus-run-session -- /usr/libexec/plasma-setup > /out/plasma-setup.log 2>&1' >/dev/null
    echo "started $name ($scheme)";;
fit)   x sh -c 'w=$(xdotool search --onlyvisible --name "Plasma Setup" | tail -1); xdotool windowmove $w 0 0 windowsize $w 1920 1080';;
shot)  x import -window root "/out/$2.png" && echo "$out/$2.png";;
click) x xdotool mousemove "$2" "$3" click 1;;
key)   shift; x xdotool key "$@";;
type)  x xdotool type --delay 30 "$2";;
log)   cat "$out/plasma-setup.log";;
stop)  podman rm -f "$name" >/dev/null;;
*) sed -n '4,9p' "$0"; exit 2;;
esac
