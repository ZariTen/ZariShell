# ZariShell Architecture

ZariShell is a themeable Hyprland desktop shell and optional greetd login screen built with [Quickshell](https://quickshell.org) (Qt 6 QML) and packaged with Nix.

## Repository Layout

```text
shell/                   Desktop shell Quickshell config (`quickshell -p shell`)
├── shell.qml            Root ShellRoot mounting all top-level windows/services
├── qmldir               Registers all singletons, JS libraries, and components under `qs`
├── services/            Application singletons (Theme, Settings, ShellState, Notifs, ...)
├── lib/                 Pure `.pragma library` JS modules (Icons, ColorPalette, WifiLogic, ...)
├── ui/                  Themeable primitives, shared controls, modal/panel/logon chrome
├── bar/                 Top panel, workspaces, window list, media, system status, tray
├── quicksettings/       Quick Settings dropdown and Wi-Fi / Bluetooth / Sound subpages
├── settings/            Global Settings dialog, row controls, font/accent pickers, About
├── panels/              Overlays, notifications, calendar, sysmon, power, polkit, lock screen
├── base/                Neutral fallback looks for themeable primitives
├── scripts/             Helper shell scripts invoked by services/panels
└── themes -> ../themes  Symlink to bundled themes

greeter/                 greetd login screen config (`quickshell -p greeter`)
├── shell.qml            Greeter ShellRoot inside a cage FloatingWindow
├── qmldir               Registers greeter singletons, JS libraries, and components under `qs`
├── Greeter.qml          Main login screen UI and Greetd session flow
├── GreeterConfig.qml    Greeter environment configuration (`QS_GREETER_*`)
├── Settings.qml         Read-only Settings stand-in (greeter cannot read user settings.json)
├── Wallpaper.qml        Greeter wallpaper stand-in (patched by nix/packages.nix when baked)
└── *.qml, *.js          Symlinks into `../shell/{services,lib,ui}/...` dereferenced on build

themes/                  Bundled themes: modern (default), aero, ink, liquid, metro, signal
nix/                     Nix packages, Home Manager module, and NixOS greeter module
tests/                   Node (.cjs), QML regression (.qml), and Nix evaluation tests
└── lib/                 Shared test helpers (`load-js.cjs`, `TestHelpers.js`)
```

## Module & Import Model

Both `shell/qmldir` and `greeter/qmldir` register every singleton, pure JS library, and QML component under the root `qs` module:

- Files inside `shell/{services,ui,bar,quicksettings,settings,panels}/`, `greeter/`, and `themes/*/components/` write `import qs` to access singletons (`Theme`, `Settings`, `ShellState`, …), JS libraries (`Icons`, `ColorPalette`, `WifiLogic`, …), and UI components (`Button`, `ModalLayer`, `TextField`, …) without brittle relative paths.
- User themes installed under `~/.config/zarishell/themes/<name>/` only need `import qs` and keep full compatibility across internal reorganizations.

## Singletons (`shell/services/`)

| Singleton | Responsibility |
| --- | --- |
| `Settings` | Reads/writes `${XDG_CONFIG_HOME:-~/.config}/zarishell/settings.json`; owns non-visual app preferences (`useSystemdScope`, `notificationTimeout`, `notificationHistoryLimit`, `notificationPopupLimit`, `diskMounts`, `clipboardHistory`, `clipboardHistoryLimit`) and `settings` IPC. |
| `Theme` | Discovers bundled + user themes, manages `~/.config/zarishell/current`, derives colors (via `ColorPalette.js`), scales metrics/typography/motion, resolves `component(name)` looks, and exposes `theme` IPC. |
| `ShellState` | Coordinates the active modal panel (`panel`), quick-settings subpage, settings section, `modalInputGuard` focus-release window, active MPRIS player, focused screen lookup, and shared status glyphs. |
| `Wallpaper` | Tracks the active local or Bing wallpaper path and schedules daily Bing refreshes. |
| `ClockFormat` | Formats time/date according to locale and owns the shared minute-precision `SystemClock` (`ClockFormat.now`). |
| `Notifs` | Runs `NotificationServer`, maintains `popups`/`history`/`unread`/`dnd`, and delegates formatting/capping to `NotifLogic.js`. |
| `SysStats` | Polls CPU/RAM continuously and GPU/temps/disks while `sysmon` is open, using `SysStatsLogic.js`. |
| `Privacy` | Tracks active PipeWire capture streams (mic, audio monitor, camera, screencast) and Hyprland screencast events. |
| `KeyboardLayout` | Queries `hyprctl devices -j` for active keyboard layouts and multi-keyboard Caps Lock state. |
| `ClipboardHistory` | Queries, pastes, and wipes `cliphist` history under a shared `flock` lock coordinated with `ClipboardWatcher`. |
| `WifiService` | Drives `nmcli` for Wi-Fi radio state, adapter selection, saved profiles, scanning, and connections using `WifiLogic.js`. |

## Panel IDs (`ShellState.panel`)

Interactive modal panels are mutually exclusive and opened/toggled via `ShellState.panel` (or `qs ipc call panel toggle <name>`):

- `"launcher"`, `"clipboard"`, `"switcher"` — `panels/Overlay.qml`
- `"quicksettings"` (and alias `"sound"` -> quicksettings on `"sound"` page) — `quicksettings/QuickSettings.qml`
- `"settings"` — `settings/SettingsPanel.qml`
- `"notifications"` — `panels/NotificationCenter.qml`
- `"media"` — `panels/MediaPanel.qml`
- `"calendar"` — `panels/Calendar.qml`
- `"sysmon"` — `panels/SysMon.qml`
- `"power"` — `panels/PowerMenu.qml`
- `"wallpaper"` — `panels/WallpaperPicker.qml`
- `"tray"` — `bar/TrayPanel.qml`

Every interactive layer-shell panel uses `ui/ModalLayer.qml` (directly or via `ui/DropPanel.qml`), which drops its input mask to an empty `Region` immediately on close so Hyprland refocuses the current workspace rather than a fading layer surface. `tests/panel-focus-release.qml` verifies this behavior at runtime.

## Theme Component Contract

Each themeable primitive in `shell/ui/` (`Backdrop`, `Button`, `Divider`, `Field`, `Fill`, `Frame`, `Highlight`, `Slider`, `Surface`, `Switch`) loads its look via `Loader { source: Theme.component("<Name>") }` — falling back to `shell/base/<Name>.qml` unless the active theme's `theme.json` lists `"<Name>"` in `"components"`. Look components read their host wrapper via the `control` id and design tokens via `import qs` (`Theme.*`). See [docs/THEMES.md](docs/THEMES.md) for the full token and component reference.

## Greeter Build Model

`greeter/` symlinks shared components, services, and JS libraries from `../shell/` while providing greeter-specific `Settings.qml` and `Wallpaper.qml` stand-ins. `nix/packages.nix` builds the greeter package with `cp -rL greeter $out` so all symlinks are dereferenced into a standalone Quickshell config directory.

## Running Tests

- **Node unit, script & wrapper suites**: `TMPDIR=/tmp/zs-test node tests/<name>.cjs`
  - Pure/script tests: `calculator-query.cjs`, `launcher-scope.cjs`, `screenshot-directory.cjs`, `greeter-commands.cjs`, `external-disks.cjs`
  - Driven QML / Nix suites: `calculator-async.cjs`, `clipboard-cancel.cjs`, `clipboard-clear.cjs`, `greeter-wrapper.cjs`
- **Standalone QML regression tests**: `TMPDIR=/tmp/zs-test bash tests/run-qml-regression.sh <fixture>.qml` (`launcher-calculator.qml`, `panel-focus-release.qml`, `tray-items.qml`)
- **Bing wallpaper suite**: `TMPDIR=/tmp/zs-test bash tests/run-bing-wallpaper.sh`
