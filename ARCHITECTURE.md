# Architecture Guide

ZariShell is a themeable Hyprland desktop shell and optional `greetd` login screen built with [Quickshell](https://quickshell.org) (Qt 6 QML) and packaged as a Nix flake.

This document is designed for contributors and AI coding agents who want a complete mental model of how the codebase is structured, how components interact at runtime, where state lives on disk, and how to test changes safely.

## Contents

- [System Overview](#system-overview)
- [Repository Layout](#repository-layout)
- [Module and Import Model](#module-and-import-model)
- [Key Runtime Patterns](#key-runtime-patterns)
- [Services, Libraries, and Scripts](#services-libraries-and-scripts)
- [Panels, Layer Namespaces, and IPC](#panels-layer-namespaces-and-ipc)
- [Theme Engine Internals](#theme-engine-internals)
- [Greeter and Nix Packaging](#greeter-and-nix-packaging)
- [Runtime Files on Disk](#runtime-files-on-disk)
- [Development and Testing](#development-and-testing)

## System Overview

```text
┌────────────────────────────────────────────────────────┐
│              shell/shell.qml (ShellRoot)               │
├─────────────────────────────┬──────────────────────────┤
│ Persistent & self-lazy:     │ Lazy-mounted modals:     │
│ Background, Bar, Toasts,    │ QuickSettings, Tray,     │
│ Lock, ClipboardWatcher,     │ Notifications, Media,    │
│ Overlay*, WallpaperPicker*, │ Calendar, SysMon,        │
│ MediaKeys*, AuthDialog*     │ PowerMenu, Settings      │
│ (*internally lazy-loaded)   │                          │
└──────────────┬──────────────┴─────────────┬────────────┘
               │                            │
┌──────────────▼─────────────┐ ┌────────────▼────────────┐
│ shell/services/ (11 QML    │ │ shell/ui/ (primitives)  │
│ singletons via `import qs`)│ │ -> Theme.component(name)│
└──────────────┬─────────────┘ └────────────┬────────────┘
               │                            │
┌──────────────▼─────────────┐ ┌────────────▼────────────┐
│ shell/lib/ (pure JS)       │ │ themes/<id>/components/ │
│ shell/scripts/ (helpers)   │ │ fallback: shell/base/   │
└────────────────────────────┘ └─────────────────────────┘

Separate login entry point:
greetd ─► cage ─► quickshell -p greeter ─► greeter/shell.qml
                  (shares services/lib/ui/themes via symlinks dereferenced on build)
```

**External integrations:** Hyprland IPC (workspaces, toplevels, monitors, keyboard layouts, screencast events), PipeWire (audio devices/streams and capture metadata), NetworkManager (`nmcli`), BlueZ (`Quickshell.Bluetooth`), MPRIS, Polkit, PAM (`ext-session-lock`), `cliphist`/`wl-clipboard`, `qalc`, `brightnessctl`, and `greetd`.

## Repository Layout

```text
.
├── README.md                Project overview, installation, and keybinding quick start
├── ARCHITECTURE.md          Codebase architecture, invariants, and test guide (this file)
├── docs/
│   ├── CONFIGURATION.md     User settings, IPC reference, Nix module options, system setup
│   └── THEMES.md            Theme authoring guide, token tables, and component contract
├── flake.nix                Nix flake outputs (packages, checks, Home Manager & NixOS modules)
├── nix/
│   ├── packages.nix         Builds `shell`, `greeter` (`mkGreeter`), and `screenshot-region`
│   ├── hm-module.nix        Home Manager module (`programs.zarishell`)
│   ├── nixos-module.nix     NixOS module (`services.zarishell.pam` & `services.zarishell.greeter`)
│   └── scripts/             Helper scripts packaged by Nix (`screenshot-region.sh`)
├── shell/                   Desktop shell Quickshell project (`quickshell -p shell`)
│   ├── shell.qml            Root ShellRoot mounting windows, services, and lazy modal panels
│   ├── qmldir               Registers all singletons, JS libraries, and components under `qs`
│   ├── services/            11 application singletons (state, settings, theming, system backends)
│   ├── lib/                 11 pure `.pragma library` JS modules (unit-testable in Node)
│   ├── ui/                  10 themeable primitives + shared chrome (ModalLayer, DropPanel, etc.)
│   ├── base/                Neutral fallback QML looks for the 10 themeable primitives
│   ├── bar/                 Top bar, workspaces, window list, media pill, status area, tray
│   ├── quicksettings/       Quick Settings panel and Wi-Fi / Bluetooth / Sound subpages
│   ├── settings/            Global Settings dialog, row controls, font/accent pickers, About
│   ├── panels/              Launcher/clipboard/switcher overlay, lock, notifications, sysmon, etc.
│   ├── scripts/             Shell helpers invoked by services and panels via `Process`
│   └── themes -> ../themes  Symlink to bundled themes
├── greeter/                 Standalone `greetd` login screen (`quickshell -p greeter`)
│   ├── shell.qml            Greeter ShellRoot inside a `cage`-maximized FloatingWindow
│   ├── qmldir               Registers greeter singletons, JS libraries, and components under `qs`
│   ├── Greeter.qml          Login UI, user/session pickers, and Greetd auth flow
│   ├── GreeterConfig.qml    Reads `QS_GREETER_*` environment variables
│   ├── Settings.qml         Read-only Settings stand-in (greeter does not read user settings)
│   ├── Wallpaper.qml        Greeter wallpaper stand-in (patched by `nix/packages.nix` when baked)
│   └── *.qml, *.js          Symlinks into `../shell/{services,lib,ui}/` (dereferenced on build)
├── themes/                  Bundled themes: modern (default), aero, ink, liquid, metro, signal
└── tests/                   Node (.cjs), QML regression (.qml), Nix eval, and shell test suites
    └── lib/                 Shared test helpers (`load-js.cjs`, `TestHelpers.js`)
```

## Module and Import Model

Both `shell/qmldir` and `greeter/qmldir` expose every singleton, pure JS library, and QML component under a single root module name: **`qs`**.

- Files anywhere under `shell/`, `greeter/`, `themes/*/components/`, and `~/.config/zarishell/themes/*/` simply write `import qs` to access singletons (`Theme`, `Settings`, `ShellState`, …), JS libraries (`Icons`, `ColorPalette`, `WifiLogic`, …), and UI controls (`Button`, `ModalLayer`, `TextField`, …) without relative paths.
- User themes stay compatible even if internal subdirectories under `shell/` are reorganized.

**Checklist when adding or moving QML/JS files:**
1. Register or update the path in `shell/qmldir`.
2. If the file is used by the greeter, add or update its symlink in `greeter/` and its entry in `greeter/qmldir`.

## Key Runtime Patterns

Keep these invariants intact when modifying ZariShell:

### 1. Lazy Panel Mounting (RAM and Surface Cleanup)
Closed modal panels should not keep QML trees or Wayland/EGL surfaces alive.
- `shell/shell.qml` tracks `livePanel` with an `unloadTimer` (`Theme.durLong + 150` ms) and wraps modal panels (`TrayPanel`, `NotificationCenter`, `MediaPanel`, `QuickSettings`, `PowerMenu`, `Calendar`, `SysMon`, `SettingsPanel`) in `LazyLoader`.
- Self-managed overlays (`Overlay`, `WallpaperPicker`, `AuthDialog`, `MediaKeys`) use the same `mounted` + `unloadTimer` + `LazyLoader`/`Variants` pattern so exit animations finish before destruction.

### 2. Focus Release and Hyprland Input Guard
Every interactive layer-shell panel uses [`shell/ui/ModalLayer.qml`](shell/ui/ModalLayer.qml) (directly or through [`shell/ui/DropPanel.qml`](shell/ui/DropPanel.qml)):
- On close, `ModalLayer` immediately sets `WlrLayershell.keyboardFocus` to `None` and `mask` to an empty `Region` while the exit animation runs.
- `ShellState.modalInputGuard` suppresses pointer masks on `Bar` and `Toasts` while a modal is open and for 100 ms after closing, preventing Hyprland's `refocusLastWindow()` from hitting non-focusable shell layers and snapping back to an older workspace.
- Verified at runtime by [`tests/panel-focus-release.qml`](tests/panel-focus-release.qml).

### 3. Zero-Fork Telemetry Where Possible
- `SysStats` reads `/proc/stat`, `/proc/meminfo`, and probed `hwmon` temperature files directly with `FileView`, spawning `sysstats.sh` / `gpustat.sh` only while the System Monitor panel is open.
- `KeyboardLayout` listens to Hyprland `activelayout`/`configreloaded` events and polls Caps Lock from `/sys/class/leds/*::capslock/brightness` via `FileView`, falling back to `hyprctl devices -j` only if no kernel LED sysfs entries exist.

### 4. Sparse, Atomic JSON Settings
`Settings.qml` intentionally avoids `JsonAdapter` so unset keys remain omitted (letting the active theme's values apply). Writes are debounced by 400 ms and saved atomically; `Settings.qml` ignores its own write echoes and refuses to overwrite malformed `settings.json`.

## Services, Libraries, and Scripts

### Singletons (`shell/services/`)

| Singleton | Responsibility |
| --- | --- |
| `Settings` | Reads/writes `settings.json`; exposes non-visual preferences (`useSystemdScope`, notification limits/timeout, `diskMounts`, `clipboardHistory`, `clipboardHistoryLimit`) and the `settings` IPC handler. |
| `Theme` | Discovers bundled and user themes, manages `~/.config/zarishell/current`, derives colors via `ColorPalette`, scales metrics/typography/motion, resolves `component(name)` and `effect(name)`, and exposes the `theme` IPC handler. |
| `ShellState` | Coordinates the active modal panel (`panel`), `quickSettingsPage`, `settingsSection`, `modalInputGuard`, active MPRIS player, focused screen lookup, lock signal, and shared status glyphs. |
| `Wallpaper` | Tracks the active local or Bing wallpaper path and schedules daily UHD Bing wallpaper refreshes with 15-minute retry on failure. |
| `ClockFormat` | Owns the shared minute-precision `SystemClock` (`ClockFormat.now`) and formats time/date using settings, greeter env vars, or system locale. |
| `Notifs` | Runs `NotificationServer`, maintains `popups`, `history`, `unread`, and `dnd`, and delegates formatting/capping to `NotifLogic`. |
| `SysStats` | Polls CPU/RAM continuously (3s idle, 2s open) and CPU temp, GPUs, and disks only while `sysmon` is open, using `SysStatsLogic`. |
| `Privacy` | Watches active PipeWire capture links (mic, system audio, camera, screen) and Hyprland `screencast` events. |
| `KeyboardLayout` | Tracks Hyprland main keyboard layouts (`hyprctl devices -j`, `activelayout`) and multi-keyboard Caps Lock state (sysfs LEDs with `hyprctl` fallback). |
| `ClipboardHistory` | Lists, pastes, and clears `cliphist` history under a shared `flock` lock coordinated with `ClipboardWatcher`. |
| `WifiService` | Drives `nmcli` (argv-only, `LC_ALL=C`) for Wi-Fi radio toggle, adapter selection, saved profiles, scanning, and connecting using `WifiLogic`. |

### Pure JS Libraries (`shell/lib/`)

All `.pragma library` modules are pure JavaScript with no QML scene dependencies, allowing them to be shared with `greeter/` and unit-tested directly in Node via `tests/lib/load-js.cjs`:

| Library | Responsibility |
| --- | --- |
| `CalculatorQuery.js` | Validates and extracts arithmetic or `=`-prefixed `qalc` queries from launcher input. |
| `ColorPalette.js` | Color math, accent-relative HSL remapping, wallpaper/pastel palette generation, and WCAG contrast enforcement. |
| `Command.js` | Safe Desktop Entry string unescaping and argv command parsing (no shell expansion). |
| `GreeterLogic.js` | Greeter monitor selection, default user/session selection, and `.desktop` session parsing. |
| `Icons.js` | Named Material Design Nerd Font codepoints shared by shell and greeter. |
| `NotifLogic.js` | Notification labels, action button filtering, relative timestamps, and history/popup caps. |
| `OverlayLogic.js` | App launcher ranking/filtering, window/clipboard filtering, list row building, and `systemd-run` launch specs. |
| `SoundLogic.js` | PipeWire audio device/stream filtering, human-friendly stream titles, and icon candidate resolution. |
| `SysStatsLogic.js` | Parsers for `/proc/stat`, `/proc/meminfo`, `hwmon`, `sysstats.sh`, and `gpustat.sh` (plus GPU name caching). |
| `UserAccounts.js` | Parses `passwd` entries, filters login users by UID range, and resolves display names. |
| `WifiLogic.js` | Parses terse `nmcli -t` output, matches saved profiles, sorts networks, and formats Quick Settings tile labels/errors. |

### Helper Scripts (`shell/scripts/` and `nix/scripts/`)

| Script | Invoked By | Purpose |
| --- | --- | --- |
| `shell/scripts/themes.sh` | `Theme.qml` | Scans user/packaged theme directories and updates `~/.config/zarishell/current`. |
| `shell/scripts/bing-wallpaper.sh` | `Wallpaper.qml` | Validates cached JPEGs (`djpeg`) and fetches Bing UHD/1080p daily wallpapers. |
| `shell/scripts/clipboard-paste.sh` | `ClipboardHistory.qml` | Decodes a `cliphist` entry into a private unlinked tmpfile and `exec`s `wl-copy`. |
| `shell/scripts/launch-app.sh` | `Overlay.qml` | Probes systemd user session once before launching apps in `systemd-run --user --scope`. |
| `shell/scripts/sysstats.sh` | `SysStats.qml` | Probes CPU `hwmon` sensor path and collects disk usage (plus extra disks via `lsblk`/`jq`). |
| `shell/scripts/gpustat.sh` | `SysStats.qml` | Collects AMD/Intel sysfs and NVIDIA `nvidia-smi` GPU telemetry (skips suspended GPUs). |
| `shell/scripts/greeter-sessions.sh` | `greeter/Greeter.qml` | Extracts `Name`, `Exec`, `Icon`, `NoDisplay`, and `Hidden` from Wayland session `.desktop` files. |
| `nix/scripts/screenshot-region.sh` | `screenshot-region` CLI | Freezes screen (`hyprpicker`), selects (`slurp`), captures (`grim`), copies, saves, and notifies. |

## Panels, Layer Namespaces, and IPC

### Interactive Modal Panels (`ShellState.panel`)

Modal panels are mutually exclusive. Setting `ShellState.panel` (or calling `panel toggle <name>`) closes any previously open panel.

| Panel ID | QML File | Mounting | Layer Namespace |
| --- | --- | --- | --- |
| `"launcher"`, `"clipboard"`, `"switcher"` | `shell/panels/Overlay.qml` | Self-managed `LazyLoader` | `shell-panel` |
| `"wallpaper"` | `shell/panels/WallpaperPicker.qml` | Self-managed `Variants` | `shell-panel` |
| `"quicksettings"` *(alias `"sound"` -> Sound page)* | `shell/quicksettings/QuickSettings.qml` | `shell.qml` `LazyLoader` | `shell-panel` |
| `"settings"` | `shell/settings/SettingsPanel.qml` | `shell.qml` `LazyLoader` | `shell-panel` |
| `"notifications"` | `shell/panels/NotificationCenter.qml` | `shell.qml` `LazyLoader` | `shell-panel` |
| `"media"` | `shell/panels/MediaPanel.qml` | `shell.qml` `LazyLoader` | `shell-panel` |
| `"calendar"` | `shell/panels/Calendar.qml` | `shell.qml` `LazyLoader` | `shell-panel` |
| `"sysmon"` | `shell/panels/SysMon.qml` | `shell.qml` `LazyLoader` | `shell-panel` |
| `"power"` | `shell/panels/PowerMenu.qml` | `shell.qml` `LazyLoader` | `shell-panel` |
| `"tray"` | `shell/bar/TrayPanel.qml` | `shell.qml` `LazyLoader` | `shell-panel` |

Non-modal windows: `Background` (`shell-bg`), `Bar` (`shell-bar`), `Toasts` (`shell-notification`), `MediaKeys` (`shell-osd`), `AuthDialog` (`shell-polkit`), and `Lock` (`WlSessionLock`, or `shell-lock-preview` when `QS_LOCK_PREVIEW=1`).

### IPC Handler Locations

| IPC Target | Defined In | Summary |
| --- | --- | --- |
| `panel` | `shell/panels/Overlay.qml` | `toggle(name)`, `close()` |
| `settings` | `shell/services/Settings.qml` | `open()`, `close()`, `toggle()`, `get(key)`, `set(key, value)`, `reset(key)` |
| `theme` | `shell/services/Theme.qml` | `list()`, `current()`, `set(name)`, `next()`, `prev()`, `reload()` |
| `media` | `shell/panels/MediaKeys.qml` | `volumeUp()`, `volumeDown()`, `volumeMute()`, `micMute()`, `brightnessUp()`, `brightnessDown()` |
| `lock` | `shell/panels/Lock.qml` | `lock()` |

See [Configuration Guide — IPC Commands](docs/CONFIGURATION.md#ipc-commands) for usage details.

## Theme Engine Internals

1. **Discovery & Snapshot**: `Theme.qml` runs `scripts/themes.sh scan` to discover user themes (`~/.config/zarishell/themes/*`) and bundled themes (`shell/themes/*`), deduplicating by real path and storing an atomic `activeTheme` snapshot (`{ id, source, dir, spec, revision }`) so `component()` never sees a mismatched directory and `spec.components` array.
2. **Component Resolution**: Each primitive in `shell/ui/` (`Backdrop`, `Button`, `Divider`, `Field`, `Fill`, `Frame`, `Highlight`, `Slider`, `Surface`, `Switch`) loads `Theme.component("<Name>")`. If `"<Name>"` is listed in `theme.json`, it returns `file://<dir>/components/<Name>.qml?r=<revision>` (the `?r=` query cache-busts reloads); otherwise it falls back to `shell/base/<Name>.qml`.
3. **Optional Effects**: `Theme.effect("<Name>")` (`ActiveContent`, `Glow`, `FilledButton`) returns a cached `QQmlComponent` or `null`, making unused `layer.effect` bindings no-ops.
4. **Wallpaper Sampling**: A `ColorQuantizer` (`depth: 0`, `rescaleSize: 96`) averages `Wallpaper.path` into one representative color so `ColorPalette.js` can derive wallpaper/pastel palettes and preview inactive themes in the theme picker.

See [Theme Authoring Guide](docs/THEMES.md) for the full token and component API.

## Greeter and Nix Packaging

- **Shared greeter code**: `greeter/` symlinks shared components, `Theme.qml`, `ClockFormat.qml`, `base/`, `themes/`, and JS libraries from `../shell/`, while providing greeter-only stand-ins for `Settings.qml` (read-only defaults) and `Wallpaper.qml` (optional baked image).
- **Build dereferencing (`nix/packages.nix`)**:
  - `shell` copies `shell/` with `cp -rL` (dereferencing `shell/themes`) and writes `build-info.json` (`{ commit, version }`) read by `settings/AboutPage.qml`.
  - `mkGreeter` copies `greeter/` with `cp -rL` into a standalone Quickshell config directory and, when `wallpaper != null`, copies the image to `$out/wallpaper` and patches `Wallpaper.qml` (`hasWallpaper: true`).
  - `screenshot-region` wraps `nix/scripts/screenshot-region.sh` with pinned runtime tools on `PATH`.
- **Home Manager (`nix/hm-module.nix`)**: Optionally prepends `//@ pragma IconTheme <name>` to `shell.qml` (and clears `QT_QPA_PLATFORMTHEME`), registers `programs.quickshell`, sets `X-Restart-Triggers`, and injects `runtimePackages`, `MALLOC_CONF`, and `QT_LOGGING_RULES` into `systemd.user.services.quickshell`.
- **NixOS (`nix/nixos-module.nix`)**: Provisions `/etc/pam.d/<serviceName>` when `services.zarishell.pam.enable` is true, and configures `services.greetd` to launch `cage -s -d -- quickshell -p <greeter>` as user `greeter` with writable state under `stateDir` (`/var/lib/qs-greeter`).

## Runtime Files on Disk

| Path | Owner | Purpose |
| --- | --- | --- |
| `${XDG_CONFIG_HOME:-~/.config}/zarishell/settings.json` | `Settings.qml` | User preferences (sparse JSON, live-reloaded). |
| `${XDG_CONFIG_HOME:-~/.config}/zarishell/current` | `Theme.qml` | Symlink to the active theme directory. |
| `${XDG_CONFIG_HOME:-~/.config}/zarishell/themes/<id>/` | User | Custom user themes (override bundled themes of the same ID). |
| `${XDG_STATE_HOME:-~/.local/state}/quickshell/launches.json` | `Overlay.qml` | App launch frequency counts used to rank launcher results. |
| `Quickshell.statePath("wallpaper")` | `WallpaperPicker.qml` | Last selected local wallpaper path. |
| `Quickshell.cachePath("bing")/` | `Wallpaper.qml` | Cached Bing daily wallpapers (`YYYYMMDD-<size>-<rendition>.jpg`). |
| `${XDG_CACHE_HOME:-~/.cache}/zarishell-clipboard.lock` | `ClipboardHistory.qml` / `ClipboardWatcher.qml` | `flock` lock synchronizing `wl-paste`/`cliphist store` with `cliphist wipe`. |
| `<shell-package>/build-info.json` | `nix/packages.nix` | Build metadata (`commit`, `version`) shown on Settings → About. |
| `/var/lib/qs-greeter/` *(configurable)* | `greeter/Greeter.qml` | Greeter last user/session state and XDG cache/config/state directories. |

## Development and Testing

### Running Locally

```sh
# Run the desktop shell directly from the repository
quickshell -p ./shell

# Preview the lock screen safely (overlay window, does not lock the session)
QS_LOCK_PREVIEW=1 quickshell -p ./shell
```

### Running Tests

Tests require `TMPDIR` to point to a writable scratch directory (e.g. `mkdir -p /tmp/zs-test`). The QML regression runner (`tests/run-qml-regression.sh`) copies `shell/` into a scratch dir, isolates `XDG_RUNTIME_DIR` and starts a private activation-free `dbus-daemon` so tests never collide with a live desktop session or `NotificationServer`.

| Suite | Command | Fixtures / Files |
| --- | --- | --- |
| Node pure & script unit tests | `TMPDIR=/tmp/zs-test node tests/<file>.cjs` | `calculator-query.cjs`, `launcher-scope.cjs`, `screenshot-directory.cjs`, `greeter-commands.cjs`, `external-disks.cjs` |
| Node-driven QML & Nix suites | `TMPDIR=/tmp/zs-test node tests/<file>.cjs` | `calculator-async.cjs`, `clipboard-cancel.cjs`, `clipboard-clear.cjs`, `greeter-wrapper.cjs` |
| Standalone QML regression tests | `TMPDIR=/tmp/zs-test bash tests/run-qml-regression.sh <fixture>.qml` | `bar-position.qml`, `launcher-calculator.qml`, `panel-focus-release.qml`, `settings-panel.qml`, `sysmon-settings.qml`, `tray-items.qml` |
| Bing wallpaper end-to-end suite | `TMPDIR=/tmp/zs-test bash tests/run-bing-wallpaper.sh` | Exercises `bing-wallpaper.sh` and `bing-wallpaper.qml` with mocked `curl` |
| Nix package & build checks | `nix flake check` | Evaluates and builds `shell`, `greeter`, and `screenshot-region` |
