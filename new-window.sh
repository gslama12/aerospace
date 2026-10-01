#!/usr/bin/env bash
# Open a NEW window of an app on the CURRENT AeroSpace workspace.
#
# Without this, activating an app that already has a window on another
# workspace makes macOS raise that window, and AeroSpace follows it --
# yanking you off the workspace you were on. Here we create the window
# first (without activating the app), then pull it onto the focused
# workspace and focus it directly by window id.
#
# Usage: new-window.sh <App Name> [url-or-path]

set -uo pipefail

app="${1:-Safari}"
arg="${2:-}"

# yazi is a TUI, so it has no app of its own: it lives in a WezTerm window,
# and that is the window AeroSpace sees. Look up (and later activate) WezTerm
# while still dispatching on "Yazi" below.
case "$app" in
  Yazi) host_app="WezTerm" ;;
  *)    host_app="$app" ;;
esac

# Absolute path: WezTerm is launched by the GUI, so the PATH its mux server
# hands to spawned programs does not include Homebrew's bin.
yazi="/opt/homebrew/bin/yazi"

# Hardcoded so the apps bound in aerospace.toml skip a ~40 ms osascript round
# trip. Anything else still gets looked up.
case "$host_app" in
  Safari)               bundle_id="com.apple.Safari" ;;
  Finder)               bundle_id="com.apple.finder" ;;
  WezTerm)              bundle_id="com.github.wez.wezterm" ;;
  Claude)               bundle_id="com.anthropic.claudefordesktop" ;;
  "Visual Studio Code") bundle_id="com.microsoft.VSCode" ;;
  *) bundle_id="$(osascript -e "id of app \"$host_app\"" 2>/dev/null)" || bundle_id="" ;;
esac

ids() {
  [ -n "$bundle_id" ] || return 0
  aerospace list-windows --monitor all --app-bundle-id "$bundle_id" --format '%{window-id}' 2>/dev/null | sort
}

# These three queries don't depend on each other, and each costs a process
# spawn, so gather them concurrently rather than one after the other.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
aerospace list-workspaces --focused >"$tmp/ws" 2>/dev/null &
ids >"$tmp/before" 2>/dev/null &
osascript -e "application \"$host_app\" is running" >"$tmp/running" 2>/dev/null &
wait
ws="$(cat "$tmp/ws")"
before="$(cat "$tmp/before")"
running="$(cat "$tmp/running")"

if [ "$app" = "Yazi" ] && [ "$running" != "true" ]; then
  # No WezTerm yet: start one straight into yazi. Go through `open -n` rather
  # than `wezterm start`, which would stay in the foreground and keep the rest
  # of this script from running.
  open -na WezTerm --args start -- "$yazi" ${arg:+"$arg"}
elif [ "$running" != "true" ]; then
  # Not running yet: a plain open gives us our window.
  if [ -n "$arg" ]; then open -a "$app" "$arg"; else open -a "$app"; fi
else
  case "$app" in
    Safari)
      if [ -n "$arg" ]; then
        osascript -e "tell application \"Safari\" to make new document with properties {URL:\"$arg\"}" >/dev/null
      else
        osascript -e 'tell application "Safari" to make new document' >/dev/null
      fi
      ;;
    Finder)
      # Finder is always "running", so it never takes the open -a branch above.
      osascript -e 'tell application "Finder" to make new Finder window' >/dev/null
      [ -n "$arg" ] && osascript -e "tell application \"Finder\" to set target of front Finder window to (POSIX file \"$arg\" as alias)" >/dev/null
      ;;
    Terminal)
      osascript -e "tell application \"Terminal\" to do script \"${arg}\"" >/dev/null
      ;;
    Yazi)
      # Ask the running WezTerm for a window that runs yazi instead of a shell,
      # so quitting yazi closes the window.
      cli="/Applications/WezTerm.app/Contents/MacOS/wezterm"
      if [ -x "$cli" ]; then
        "$cli" cli spawn --new-window -- "$yazi" ${arg:+"$arg"} >/dev/null 2>&1 \
          || open -na WezTerm --args start -- "$yazi" ${arg:+"$arg"}
      else
        open -na WezTerm --args start -- "$yazi" ${arg:+"$arg"}
      fi
      ;;
    WezTerm)
      # WezTerm isn't AppleScript-scriptable; its own CLI spawns a window in
      # the running instance, which beats open -n (that starts a 2nd process).
      cli="/Applications/WezTerm.app/Contents/MacOS/wezterm"
      if [ -x "$cli" ]; then
        "$cli" cli spawn --new-window >/dev/null 2>&1 || open -na "$app"
      else
        open -na "$app"
      fi
      ;;
    Claude)
      # Claude for desktop is an Electron app: not AppleScript-scriptable, and
      # it holds a single-instance lock, so `open -na` would be a no-op rather
      # than a second window. Just bring the existing window up -- if it lives
      # on another workspace, AeroSpace follows it there.
      open -a "$app"
      ;;
    "Visual Studio Code")
      # VS Code is Electron (not AppleScript-scriptable) with a single-instance
      # lock; its bundled CLI asks the running instance for a fresh window.
      cli="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
      if [ -x "$cli" ]; then
        "$cli" --new-window ${arg:+"$arg"} >/dev/null 2>&1 || open -a "$app"
      else
        open -a "$app"
      fi
      ;;
    *)
      # Generic fallback: most Cocoa apps expose "make new window" via AppleScript.
      osascript -e "tell application \"$app\" to make new window" >/dev/null 2>&1 \
        || open -na "$app" ${arg:+"$arg"}
      ;;
  esac
fi

# Wait for AeroSpace to notice the new window (polling, up to ~6s).
new=""
for _ in $(seq 1 150); do
  after="$(ids)"
  new="$(comm -13 <(printf '%s\n' "$before") <(printf '%s\n' "$after") | tail -n 1)"
  [ -n "$new" ] && break
  sleep 0.02
done

[ -n "$new" ] || exit 0

aerospace move-node-to-workspace --window-id "$new" "$ws" 2>/dev/null
aerospace focus --window-id "$new"

# If the workspace was empty, AeroSpace already treated the brand-new window as
# focused, so the `focus` above was a no-op: it never activated the app, and the
# keystrokes kept going to whatever was frontmost before (which also drags
# AeroSpace back to that window's workspace a moment later). So make sure the app
# is really frontmost. We do that through System Events instead of `open -a`,
# because `open -a` raises the app's *previous* window -- possibly on another
# workspace -- and AeroSpace follows it there.
front_bundle_id() {
  asn="$(lsappinfo front 2>/dev/null)"
  [ -n "$asn" ] || return 0
  lsappinfo info -only bundleid "$asn" 2>/dev/null |
    sed -n 's/.*"CFBundleIdentifier"="\(.*\)"$/\1/p'
}

activated=""
if [ -n "$bundle_id" ]; then
  for _ in $(seq 1 10); do
    [ "$(front_bundle_id)" = "$bundle_id" ] && break
    osascript -e "tell application \"System Events\" to set frontmost of (first application process whose bundle identifier is \"$bundle_id\") to true" >/dev/null 2>&1
    activated=1
    sleep 0.1
  done
else
  osascript -e "tell application \"$host_app\" to activate" >/dev/null 2>&1
  activated=1
fi

# Re-assert, in case activating the app raised a different window. When the app
# was frontmost already we never activated it, so nothing can have moved and
# this round trip is just latency.
if [ -n "$activated" ]; then
  aerospace focus --window-id "$new"
fi
