# AeroSpace

Configuration for the [AeroSpace](https://github.com/nikitabobko/AeroSpace)
tiling window manager on macOS.

Lives at `~/.config/aerospace`, which AeroSpace reads on its own.

## Bindings

All bindings use `alt-ctrl`, which the Karabiner config sends for left Option +
key. Navigation follows j/k/l/; = left/up/down/right, as in WezTerm.

- `alt-ctrl-a/s/d/f/g/c/v/q/z`: switch workspace; add `shift` to move the
  window there and follow it. `z` selects workspace `Y`.
- `alt-ctrl-j/k/l/;`: focus left/up/down/right; left and right can cross
  monitor boundaries. Add `shift` to move the window; left and right can also
  move it across monitors.
- `alt-ctrl-u` / `alt-ctrl-i`: shrink / grow the window.
- `alt-ctrl-w/e/r`: new Safari / Finder / WezTerm window on the current
  workspace, via `new-window.sh`.
- `alt-ctrl-x`: close the window.
- `alt-ctrl-tab`: switch to the previously focused workspace.
- `alt-ctrl-shift-o`: move the window to the next monitor and follow it.
- `alt-ctrl-shift-tab/m/,`: move the workspace to the next/previous/next
  monitor.

## Monitors

Workspaces are not pinned to monitors. Move a workspace to another display
with `alt-ctrl-shift-m` / `alt-ctrl-shift-,`; switching to a workspace focuses
the monitor it currently lives on. A display with no workspace moved to it
shows a numbered workspace (`1`, `2`, ...).

## Setup on a new machine

```sh
# 1. AeroSpace and JankyBorders (draws the border around the focused window)
brew install --cask nikitabobko/tap/aerospace
brew install FelixKratz/formulae/borders

# 2. Config
git clone https://github.com/gslama12/aerospace-config.git ~/.config/aerospace
```

Then open AeroSpace and give it Accessibility permission in System Settings →
Privacy & Security → Accessibility. It starts at login from then on.

`aerospace.toml` calls `new-window.sh` by its full path,
`/Users/georgslamanig/.config/aerospace/new-window.sh`. With a different user
name, change that path in the `alt-ctrl-w/e/r` bindings.

The bindings expect the
[Karabiner config](https://github.com/gslama12/karabiner-config) for left
Option → `alt-ctrl`, and the
[WezTerm config](https://github.com/gslama12/wezterm-config) for the terminal.
