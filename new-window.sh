#!/usr/bin/env bash
# Open a NEW window of an app on the CURRENT AeroSpace workspace.
#
# Activating an app that already has a window on another workspace makes
# macOS raise that old window, and AeroSpace follows it there. So we create
# the window first and activate the app only afterwards: the new window is
# then the app's frontmost one, and macOS and AeroSpace agree on focus from
# the start instead of fighting over it.
#
# Usage: new-window.sh <Safari|Finder|WezTerm> [url-or-path]

set -uo pipefail

app="$1"
arg="${2:-}"

case "$app" in
  Safari)  bundle_id="com.apple.Safari" ;;
  Finder)  bundle_id="com.apple.finder" ;;
  WezTerm) bundle_id="com.github.wez.wezterm" ;;
  *) echo "unsupported app: $app" >&2; exit 1 ;;
esac

ids() {
  aerospace list-windows --monitor all --app-bundle-id "$bundle_id" --format '%{window-id}' 2>/dev/null | sort
}

ws="$(aerospace list-workspaces --focused)"
before="$(ids)"

case "$app" in
  Safari)
    props=""
    [ -n "$arg" ] && props=" with properties {URL:\"$arg\"}"
    osascript -e "tell application \"Safari\"
      make new document$props
      activate
    end tell" >/dev/null
    ;;
  Finder)
    osascript -e "tell application \"Finder\"
      make new Finder window${arg:+ to (POSIX file \"$arg\" as alias)}
      activate
    end tell" >/dev/null
    ;;
  WezTerm)
    # WezTerm isn't AppleScript-scriptable; its CLI spawns a window in the
    # running instance. If WezTerm isn't running, `open` starts it with one.
    /Applications/WezTerm.app/Contents/MacOS/wezterm cli spawn --new-window ${arg:+--cwd "$arg"} >/dev/null 2>&1
    open -b "$bundle_id"
    ;;
esac

# Wait for AeroSpace to register the new window (up to ~3s).
new=""
for _ in $(seq 1 100); do
  new="$(comm -13 <(printf '%s\n' "$before") <(ids) | tail -n 1)"
  [ -n "$new" ] && break
  sleep 0.02
done
[ -n "$new" ] || exit 0

new_ws="$(aerospace list-windows --all --format '%{window-id} %{workspace}' | awk -v id="$new" '$1 == id { print $2 }')"
if [ "$new_ws" != "$ws" ]; then
  aerospace move-node-to-workspace --window-id "$new" "$ws"
fi
aerospace focus --window-id "$new"
