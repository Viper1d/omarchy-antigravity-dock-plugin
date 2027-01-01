# Antigravity Dock — Omarchy Shell Plugin

Theme-aware desktop quick-launch button for [Omarchy](https://omarchy.org/) that opens a persistent, borderless floating [Antigravity CLI](https://antigravity.google/) (`agy`) prompt window and docks seamlessly into its top-right corner.

[![Release](https://img.shields.io/github/v/release/Viper1d/omarchy-antigravity-dock-plugin)](https://github.com/Viper1d/omarchy-antigravity-dock-plugin/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

| Desktop Button (Closed) | Docked Prompt Window (Open) |
| :---: | :---: |
| ![Antigravity Dock desktop button](screenshots/closed.jpg) | ![Antigravity Dock open prompt window](preview.jpg) |

## Features

- **Borderless, Draggable Desktop Button That Docks Into the Window:**
  - When closed, a clean borderless glassy Antigravity button sits on your desktop (defaults to top-right below the status bar, with a subtle accent dot whenever a session is running in the background).
  - **Drag it anywhere** on your desktop with left-click + drag — its position is remembered per monitor in `~/.local/state/omarchy/antigravity-dock-position.json` (with *Reset button position* in the right-click menu).
  - When opened, the button glides smoothly into the top-right corner *inside* the prompt window and tracks it as you move or resize it.
- **Button-Anchored Window Opening:** The floating prompt window opens anchored to wherever you placed the desktop button — expanding inward from that screen quadrant (upward from the bottom half, downward from the top half, leftward from the right half, rightward from the left half) while staying clamped inside screen bounds.
- **Persistent CLI Session:** Clicking the button a second time — or pressing `Esc` while the window is focused — hides the window silently to a background special workspace (`special:antigravity-dock`, `follow = false`) without terminating your active `agy` conversation. Clicking again restores the exact same session and size.
- **Zero Titlebar Clutter:** Disables `hyprbars` only on the Antigravity Dock window so the prompt aligns cleanly. Resize from any border or corner with left-click drag, and move with `Super` + left-click drag.
- **Scoped `Esc` to Hide:** Uses Hyprland's Lua event API to bind `Escape` *only* while `TUI.antigravity-dock` has focus, immediately disabling the bind everywhere else so `Escape` works normally in editors, browsers, and other terminals.
- **Omarchy Native:** Built as a `service` plugin running inside `omarchy-shell` using `Commons.Color`, `Style` tokens, `BorderSurface`, `Style.duration()` motion, `PlainText` UI safety, `Util.execArgv`, dark/light SVG icon switching, fullscreen auto-hide, RTL mirroring, and live translations (`en`, `sv`).

## Requirements

- [Omarchy](https://omarchy.org/) with Hyprland Lua configuration (`~/.config/hypr/hyprland.lua`)
- [Antigravity CLI](https://antigravity.google/) (`agy`) on `PATH`
- `jq` and `flock` (preinstalled on Omarchy)

## Installation

Install and enable directly from GitHub with a single command — no manual Hyprland configuration or elevated privileges required:

```sh
omarchy plugin add https://github.com/Viper1d/omarchy-antigravity-dock-plugin --enable
```

Antigravity Dock automatically registers its floating window rules, `hyprbars:no_bar`, glassy button blur, and window-scoped `Esc` binding in Hyprland's live runtime via `hyprctl eval` (and re-applies them automatically after `hyprctl reload`) without modifying any file in `~/.config/hypr/`.

## Usage & Controls

| Action | Result |
| --- | --- |
| **Left-click icon** | Open Antigravity CLI, or hide/restore your active session |
| **Left-click + drag icon** | Move the desktop button anywhere on the screen (position is remembered per monitor) |
| **Right-click icon** | Open context menu (*Open/Hide prompt*, *New session*, *Close session*, *Reset button position*) |
| **`Esc` (while prompt is focused)** | Hide prompt window while keeping the session alive |
| **Left-click + drag any border/corner** | Resize the floating prompt window |
| **`Super` + left-click + drag** | Move the floating prompt window anywhere on screen |

## IPC Commands & Keybinding

You can toggle or control the prompt window from scripts or a Hyprland keybinding:

```sh
omarchy-shell viper1d.antigravity-dock toggle
omarchy-shell viper1d.antigravity-dock newSession
omarchy-shell viper1d.antigravity-dock close
```

Example keybinding in `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + A", "Antigravity Dock", "omarchy-shell viper1d.antigravity-dock toggle")
```

## Updating

```sh
omarchy plugin update viper1d.antigravity-dock
```

> **Upgrading from v1.0.0–v1.2.2?** If you previously installed the static `~/.config/hypr/antigravity-dock.lua` file, you can remove the legacy managed file and `require` line safely with:
>
> ```sh
> ~/.config/omarchy/plugins/viper1d.antigravity-dock/bin/toggle-agy cleanup-legacy-rules
> ```
>
> This verifies the managed ownership marker before removing anything and leaves unmarked user-owned files untouched.

## Working Alongside Omarchy 4.7 Quake Console

Omarchy 4.7 adds built-in AI agent selection to the drop-down Quake console (`special:console`), which slides down centered from the top edge and dims the workspace behind it, as well as a built-in Antigravity service (`Install > AI > Service`). Antigravity Dock complements that workflow instead of replacing it:

- Uses its own independent background workspace (`special:antigravity-dock`) with no backdrop dimming, so you can keep a plain terminal — or another coding agent — in the Quake console while keeping `agy` one click away.
- Stays anchored to a draggable desktop button in any corner or monitor (respecting top, bottom, left, and right bars/docks) so you can keep working alongside visible workspace windows.

## Uninstall

```sh
omarchy plugin remove viper1d.antigravity-dock
```

Disabling or removing the plugin automatically tears down its runtime Hyprland event callbacks and disables its scoped `Esc` binding without affecting user-defined `Escape` bindings.

## Changelog

### v1.4.1 — Input Mask, Theme Tokens & Shim Check Polish

- **Tight Click Mask Regions:** Replaced the bounding-box `panelBounds` click mask in `Service.qml` with nested `Region` items for `buttonCard` and `menuCard`, so clicks in empty space around the open context menu pass straight through to underlying windows.
- **Popup-Scoped Hover & WCAG Luminance:** Updated context menu row hover fill in `Service.qml` to `Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent, Commons.Color.urgent)` and theme polarity detection to `Util.luminance(Commons.Color.background) > 0.5`.
- **Broken `mise` Shim Detection:** Added a `has_agy()` check in `bin/toggle-agy` (matching Omarchy `#26184`) that verifies `mise which agy` when `agy` resolves inside `*/mise/shims/*`, preventing dead shims from closing an active window or failing silently before launch.
- **Translation Cleanup:** Removed unused `tooltip.open` and `tooltip.hide` keys from `i18n/en.json` and `i18n/sv.json`.
- **Docs:** Noted Omarchy 4.7's built-in Antigravity service (`Install > AI > Service`) alongside the Quake console compatibility section.

### v1.4.0 — Multi-Monitor, Four-Edge Bar & Omarchy 4.7 Compatibility

- **Preserve User `Escape` Keybinds:** Replaced `unbind()` calls with `set_enabled(false)` in `bin/toggle-agy` and `Service.qml` teardown so disabling or reloading the plugin never strips user-defined `Escape` keybindings.
- **Multi-Monitor Docked Button Coordinates:** Subtracted `monitor.x` / `monitor.y` from global Hyprland `at` coordinates in `Service.qml` so the docked button tracks the prompt window accurately on secondary monitors.
- **All Four Reserved Edges:** Accounted for `reserved[0..3]` (left, top, right, bottom) across both `Service.qml` (button placement, dragging, and context menu) and `bin/toggle-agy` (button-anchored window placement and clamping) for left/right/bottom bars and Omarchy 4.7 bar orientation flips.
- **Consistent Popup Theme Tokens:** Aligned `menuCard` fill and border in `Service.qml` with `Commons.Color.popups.background` and `Border.surfaceSpec("popups", "border", ...)` so custom `theme.toml` popup palettes render consistently with menu text.
- **Named Dynamic Hyprland Rules:** Added explicit rule names to `o.window`, `hl.window_rule`, and `hl.layer_rule` in `bin/toggle-agy` so hot-reloads update rules in place instead of duplicating them.
- **Preserve Saved Button Size:** Retained validated `size` entries in `Service.qml` `loadPositions()` so saving a position on one monitor no longer drops saved button sizes on other monitors.
- **Missing `agy` Notification:** Added a desktop notification (`omarchy-notification-send` with `notify-send` fallback) when `agy` is not found on `PATH`.
- **Docs:** Documented how Antigravity Dock complements Omarchy 4.7's Quake console agent support.

### v1.3.3 — Lifecycle-Scoped Registration & Teardown Tokens

- Bound runtime Hyprland registration and teardown to a unique per-instance token (`instanceToken`) with a compositor-side revocation set (`_G._viper1d_antigravity_dock_revoked`), ensuring that a late or out-of-order registration process running after `Component.onDestruction` stays inactive and never restores callbacks or the `Escape` binding on a surviving prompt.

### v1.3.2 — Script-Independent Runtime Teardown

- Updated `Component.onDestruction` in `Service.qml` to invoke `Quickshell.execDetached(["hyprctl", "eval", root.teardownLua])` directly from memory so revoking the compositor callbacks and `Escape` binding succeeds even if `omarchy plugin remove` deletes the plugin directory before teardown executes.

### v1.3.1 — Runtime Teardown & Legacy Upgrade Cleanup

- Added `teardown-hypr` in `bin/toggle-agy` and `Component.onDestruction` in `Service.qml` to unsubscribe Hyprland `hl.on(...)` callbacks (`sub:remove()`) and unbind the scoped `Escape` keybind (`esc_bind:unbind()`) when the plugin is disabled, unloaded, or removed.
- Added a marker-checked, symlink-safe `bin/toggle-agy cleanup-legacy-rules` path for users upgrading from `v1.0.0`–`v1.2.2` who previously installed `~/.config/hypr/antigravity-dock.lua`.

### v1.3.0 — Zero-Config One-Command Install

- Removed the separate Hyprland rules installer (`bin/install-hypr-rules`, `bin/uninstall-hypr-rules`, and `hypr/antigravity-dock.lua`).
- Antigravity Dock now applies its ephemeral floating window rules, `hyprbars:no_bar`, glassy button blur, and window-scoped `Esc` binding directly in Hyprland's runtime via `hyprctl eval` on startup and after `hyprctl reload` — zero edits to `~/.config/hypr/` and a single-command install/uninstall.

### v1.2.2 — Strict Integer & Address Validation in `bin/toggle-agy`

- Validated all position JSON fields (`x`, `y`, `size`), monitor/window geometry values, workspace IDs, and window addresses (`^0x[0-9a-fA-F]+$`) in both `jq` and Bash before any arithmetic evaluation or Hyprland dispatch, preventing crafted state files from executing shell expressions.

### v1.2.1 — Security & Configuration Ownership Hardening

- Hardened lock handling in `bin/toggle-agy`: locks on a private `0700` owner-only directory descriptor opened read-only under `$XDG_RUNTIME_DIR` (or `$XDG_STATE_HOME/omarchy` fallback) instead of truncating a shared `/tmp` path.
- Hardened `bin/install-hypr-rules` and `bin/uninstall-hypr-rules` with explicit ownership markers (`-- antigravity-dock:managed (viper1d.antigravity-dock)` and exact managed `require` line matching), symlink guards, and backups so user-owned Hyprland configuration is never silently overwritten or deleted.

### v1.2.0 — Button-Anchored Window Opening

- The floating prompt window now opens anchored to wherever you placed the desktop button (expanding leftward from the right half, rightward from the left half, upward from the bottom half, and downward from the top half, clamped cleanly inside screen bounds).

### v1.1.0 — Borderless Button & Free Desktop Placement

- Removed the outer border around the desktop button for a cleaner look.
- Added left-click dragging to move the desktop button anywhere on the screen, persisted per monitor in `~/.local/state/omarchy/antigravity-dock-position.json`.
- Added smart screen-edge positioning for the right-click context menu and a *Reset button position* option.

### v1.0.0 — Initial Release

- Theme-aware desktop quick-launch button (`viper1d.antigravity-dock`) that docks seamlessly into the top-right corner of the open floating `agy` prompt window.
- Persistent background sessions via `special:antigravity-dock` (`follow = false`) with rapid-click launch locking.
- Window-scoped `Escape` binding via Hyprland Lua events to hide the prompt without affecting any other application.
- Right-click session menu (*Open/Hide*, *New session*, *Close session*) and `omarchy-shell` IPC target.
- Companion `bin/install-hypr-rules` and `bin/uninstall-hypr-rules` scripts for clean, reversible Hyprland configuration.
- English (`en`) and Swedish (`sv`) live translations.

## License

[MIT](LICENSE)
