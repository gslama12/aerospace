# AeroSpace

Configuration for the [AeroSpace](https://github.com/nikitabobko/AeroSpace)
tiling window manager on macOS.

Lives at `~/.config/aerospace`, which AeroSpace reads on its own.

## Bindings

All bindings use `alt-ctrl`, which the Karabiner config sends for left Option +
key. Navigation follows j/k/l/; = left/up/down/right, as in WezTerm and yazi.

- `alt-ctrl-a/s/d/f/g/h`: switch workspace; add `shift` to move the window
  there.
- `alt-ctrl-j/k/l/;`: focus; add `shift` to move the window.
- `alt-ctrl-u` / `alt-ctrl-i`: shrink / grow the window.
- `alt-ctrl-w/e/r/c/v`: new Safari / yazi / WezTerm / Claude / VS Code window on
  the current workspace, via `new-window.sh`.
- `alt-ctrl-x`: close the window.
- `alt-ctrl-shift-m`: service mode (`esc` reloads the config).

## Setup on a new machine

```sh
# 1. AeroSpace and JankyBorders (draws the border around the focused window)
brew install --cask nikitabobko/tap/aerospace
brew install FelixKratz/formulae/borders

# 2. Config
git clone https://github.com/gslama12/aerospace-config.git ~/.config/aerospace

# 3. yazi, opened by alt-ctrl-e
brew install yazi
```

Then open AeroSpace and give it Accessibility permission in System Settings →
Privacy & Security → Accessibility. It starts at login from then on.

`aerospace.toml` calls `new-window.sh` by its full path,
`/Users/georgslamanig/.config/aerospace/new-window.sh`. With a different user
name, change that path in the `alt-ctrl-w/e/r/c/v` bindings.

The bindings expect the
[Karabiner config](https://github.com/gslama12/karabiner-config) for left
Option → `alt-ctrl`, and the
[WezTerm config](https://github.com/gslama12/wezterm-config) for the terminal.
