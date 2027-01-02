# Configuration Guide

This guide covers ZariShell user settings, IPC commands, desktop features, Hyprland integration, NixOS/Home Manager module options, PAM lock authentication, the `greetd` login screen, and standalone setup.

## Contents

- [Editing Settings](#editing-settings)
- [Settings Reference](#settings-reference)
- [IPC Commands](#ipc-commands)
- [Features and Behavior](#features-and-behavior)
- [Hyprland Compositor Blur](#hyprland-compositor-blur)
- [Nix Module Options](#nix-module-options)
- [Lock Authentication](#lock-authentication)
- [Environment Variables](#environment-variables)
- [Standalone Setup and Runtime Tuning](#standalone-setup-and-runtime-tuning)
- [Translations](#translations)

## Editing Settings

Open the Settings dialog from the Quick Settings header, or toggle it over IPC:

```ini
# Hyprland example
bind = SUPER, comma, exec, quickshell -c shell ipc call settings toggle
```

Settings are organized into six sections: **Appearance** (inline theme gallery, color palette, and surface styling), **Bar**, **Display & typography**, **System monitor**, **Desktop & privacy**, and **About**, with live search across all sections in the header.

- **Direct numeric input**: Click any slider's displayed value to type an exact number (percentages use `100` for `100%`). Press **Enter** to apply or **Escape** to cancel.
- **Storage path**: `${XDG_CONFIG_HOME:-~/.config}/zarishell/settings.json`.
- **Live reload**: Direct edits to `settings.json` apply immediately. Missing keys fall back to the active theme or built-in defaults.
- **Invalid JSON safety**: If `settings.json` contains malformed JSON, ZariShell leaves the file untouched, displays a warning in Settings, and keeps UI changes in memory only until the file is fixed or deleted.
- **Greeter isolation**: The `greetd` login screen runs as a separate user and does not read your `settings.json`.

## Settings Reference

All keys in `settings.json` are optional. Pixel sizes are specified before UI scaling (`scale`). A default of **Theme** uses the active theme's value.

### Appearance

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `accent` | `string` | Theme | Color palette mode: unset (`""`) uses the theme's fixed palette, `"wallpaper"` tints surfaces and accents from the current wallpaper, and `"#rrggbb"` applies a custom accent seed. |
| `radius` | `number` | `1` | Corner radius multiplier (`0–2` in UI, clamped `0–3`). `0` makes corners square. |
| `panelOpacity` | `number` | Theme | Background opacity for panels, dialogs, and toasts (`0–1`). |
| `dim` | `number` | `0.5` | Opacity factor for disabled or dimmed elements (`0.15–0.9` in UI, clamped `0.05–1`). |
| `bingWallpaper` | `boolean` | `false` | Use Bing Wallpaper of the Day instead of the selected local wallpaper. |

### Bar

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `barPosition` | `string` | `"top"` | Screen edge for the bar: `"top"`, `"bottom"`, `"left"`, or `"right"`. |
| `barStyle` | `string` | `"full"` | `"full"` (single strip along the bar edge) or `"pills"` (separate islands). |
| `barFloating` | `boolean` | `false` | Float the bar away from screen edges (applies to both `"full"` and `"pills"`). |
| `barGap` | `number` | `8` | Distance from screen edges when floating, in px (`0–24` in UI, clamped `0–32`). |
| `barHeight` | `number` | `34` | Bar thickness (height on top/bottom, width on left/right) in px (`28–64` in UI, clamped `24–96`). |
| `barOpacity` | `number` | Theme | Bar background opacity (`0–1`). |
| `workspaceStyle` | `string` | `"dots"` | Workspace indicator style: `"dots"`, `"numbers"`, `"pills"`, `"diamonds"`, or `"boxes"` (each workspace displays as a box that grows to hold small open-app icons side by side and hides the separate active-workspace window list). |
| `workspaceBoxNumbers` | `boolean` | `false` | Show each workspace's number/name alongside open-app icons when `workspaceStyle` is `"boxes"`. |

### Display, Typography, and Clock

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `scale` | `number` | `1` | Overall UI scale (`0.75–1.5` in UI, clamped `0.5–2`). |
| `spacing` | `number` | `1` | Interface spacing multiplier (`0.5–2` in UI, clamped `0.25–3`). |
| `panelWidth` | `number` | `1` | Panel and card width multiplier (`0.8–1.5` in UI, clamped `0.5–2`). |
| `iconSize` | `number` | `16` | Base icon size in px (`12–24` in UI). |
| `font` | `string` | `"Noto Sans"` | UI font family shared across all themes. Install Noto Sans or Qt falls back to another system font. |
| `fontSize` | `number` | `13` | Base body text size in px (`9–20` in UI). |
| `reduceMotion` | `boolean` | `false` | Disable transitions and animations (loading spinners remain animated). |
| `animationSpeed` | `number` | `1` | Animation speed multiplier (`0.25–3` in UI, clamped `0.1–5`; `2` is twice as fast). |
| `clockFormat` | `string` | `""` | Qt time format pattern (e.g. `"HH:mm"`). Empty uses the system locale. Clocks update every minute. |
| `dateFormat` | `string` | `""` | Qt short date format pattern (bar clock). Empty uses the system locale. |
| `longDateFormat` | `string` | `""` | Qt long date format pattern (calendar, lock screen, greeter). Empty uses the system locale. |

### Notifications

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `notificationTimeout` | `number` | `5000` | Default toast duration in ms (`0–600000`). `0` keeps popups open. Sender timeouts take precedence; critical notifications stay visible. |
| `notificationHistoryLimit` | `number` | `50` | Maximum notifications kept in the Notification Center (`1–1000`). |
| `notificationPopupLimit` | `number` | `4` | Maximum simultaneous toast popups (`0–20`). `0` hides popups while still recording history. |

### System, Clipboard, and Network

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `clipboardHistory` | `boolean` | `true` | Enable clipboard history collection and UI. Disabling does not delete stored entries. |
| `clipboardHistoryLimit` | `number` | `80` | Maximum clipboard history entries stored and displayed (`1–999`). |
| `avatarSize` | `number` | `112` | Lock-screen avatar diameter in px (`64–192` in UI, clamped `48–256`). |
| `sysmonShowCpu` | `boolean` | `true` | Show the CPU row in the expanded System Monitor panel. |
| `sysmonShowMemory` | `boolean` | `true` | Show the Memory row in the expanded System Monitor panel. |
| `sysmonShowGpu` | `boolean` | `true` | Show GPU rows in the expanded System Monitor panel (disabling also skips GPU polling). |
| `sysmonShowGpuMemory` | `boolean` | `true` | Show Video memory rows under detected GPUs in the expanded System Monitor panel. |
| `sysmonShowDisks` | `boolean` | `true` | Show mounted disk rows in the expanded System Monitor panel (disabling also skips disk polling). |
| `sysmonShowTemperatures` | `boolean` | `true` | Show CPU and GPU temperatures in the expanded System Monitor panel. |
| `diskMounts` | `string[]` | `["/", "$HOME"]` | Absolute mount paths shown in System Monitor. Other mounted local/removable disks outside the system disk are added automatically. Set to `[]` to hide all disk rows. |
| `useSystemdScope` | `string \| boolean` | `"auto"` | Launch apps in user systemd scopes so they survive shell restarts: `"auto"` probes systemd, `true` requires `systemd-run`, `false` launches directly. |
| `wifiDevice` | `string` | `""` | Preferred NetworkManager Wi-Fi interface (e.g. `"wlan0"`). Empty selects automatically. |

## IPC Commands

Invoke IPC targets with `quickshell -c <configName> ipc call <target> <command> [args...]`. Examples below assume the default `programs.zarishell.configName = "shell"`.

| Target | Command | Description |
| --- | --- | --- |
| `panel` | `toggle <name>` | Toggle a modal panel: `launcher`, `clipboard`, `switcher`, `quicksettings`, `sound`, `settings`, `notifications`, `media`, `calendar`, `sysmon`, `power`, `wallpaper`, or `tray`. (`sound` opens Quick Settings directly on the Sound page.) |
| `panel` | `close` | Close whichever modal panel is currently open. |
| `settings` | `open` / `close` / `toggle` | Open, close, or toggle the Settings dialog. |
| `settings` | `get <key>` | Print the stored JSON value for `<key>` (`null` when unset). |
| `settings` | `set <key> <value>` | Set `<key>` in `settings.json`. Parses JSON values (`1.25`, `true`, `"#ff8800"`); bare words are stored as strings. |
| `settings` | `reset <key>` | Remove `<key>` from `settings.json`, restoring its default. |
| `theme` | `list` | List all discovered theme IDs, one per line. |
| `theme` | `current` | Print the active theme ID. |
| `theme` | `set <name-or-path>` | Activate a theme by ID, display name, or directory path. |
| `theme` | `next` / `prev` | Cycle to the next or previous discovered theme. |
| `theme` | `reload` | Reload the active theme's `theme.json` and components, and rescan theme folders. |
| `media` | `volumeUp` / `volumeDown` | Adjust default PipeWire output volume by ±5% (unmutes; allows boost up to 150%) and display the OSD. |
| `media` | `volumeMute` | Toggle default PipeWire output mute and display the OSD. |
| `media` | `micMute` | Toggle default PipeWire microphone mute (OSD reacts to PipeWire mute changes). |
| `media` | `brightnessUp` / `brightnessDown` | Adjust screen backlight brightness by ±5% via `brightnessctl` and display the OSD. |
| `lock` | `lock` | Lock the session immediately using `ext-session-lock`. |

### Quick IPC Examples

```sh
# Switch themes
quickshell -c shell ipc call theme list
quickshell -c shell ipc call theme set aero

# Open the Sound page directly
quickshell -c shell ipc call panel toggle sound

# Adjust a setting from the terminal
quickshell -c shell ipc call settings set barFloating true
quickshell -c shell ipc call settings reset barFloating
```

## Features and Behavior

### Theme Selection

User themes live in `${XDG_CONFIG_HOME:-~/.config}/zarishell/themes/<name>/` and override bundled themes with the same ID. Select themes from **Settings → Appearance → Theme** or with the `theme` IPC commands above. See the [Theme Authoring Guide](THEMES.md) to create or customize themes.

### Daily Wallpaper (Bing)

Open **Wallpapers** (`quickshell -c shell ipc call panel toggle wallpaper`) and enable **Bing wallpaper of the day**. Turn it off to restore your previous local wallpaper, or pick any local image to stop daily updates.

- Checks Bing's regional archive at startup and whenever the local date changes.
- Downloads the UHD (`3840 × 2160`) rendition, falling back to `1920 × 1080` if UHD is unavailable.
- Retries every 15 minutes if today's image is not yet available, keeping the cached or local image in the meantime.
- The desktop background and lock screen share one image, decoded per display's physical size. The `greetd` greeter is not affected.

### Launcher Calculator

The app launcher evaluates expressions inline using Qalculate (`qalc`) and displays the result above application matches. Press **Enter** or click the result to copy it to the clipboard.

- **Plain arithmetic**: type directly, e.g. `2 + 2` or `(1920 - 80) / 2`.
- **Functions and unit conversions**: prefix with `=`, e.g. `= sqrt(81)` or `= 10 km to mi`.
- Exchange-rate network updates are disabled, so currency conversions use locally installed rates.

### Audio, Network, and Quick Settings

- Click the bar's **network or speaker icon** to open Quick Settings.
- Scroll over the bar's **speaker icon** to adjust output volume without opening the panel.
- Click the arrow on the output volume row (or bind `panel toggle sound`) to open the **Sound** page, where you can switch default output/input devices, adjust microphone volume (changing volume does not unmute it), and control per-application playback streams.
- Wi-Fi management uses **NetworkManager** (`nmcli`). Installing `nm-connection-editor` is optional for editing saved profiles or configuring 802.1X enterprise networks.

### Capture Indicators

The bar displays privacy icons when active capture is detected:

- **Monitor**: screen or window capture
- **Camera**: video/camera capture
- **Microphone**: audio input capture
- **Waveform**: system audio output capture

Hover an icon to see the application names reported by PipeWire. Icons disappear when capture stops; note that muting a microphone silences audio without necessarily closing an application's capture stream, and normal audio playback does not trigger an indicator.

ZariShell observes PipeWire link metadata and Hyprland `screencast` events—it never inspects media contents. Direct ALSA/V4L2 access, browser-internal tab sharing, or direct screencasts started before ZariShell launched may not be detected. A missing icon does not guarantee nothing is recording.

### Clipboard History

Clipboard history is powered by `wl-paste` and `cliphist`. Clicking **Clear clipboard** on the Clipboard History overlay clears the live Wayland clipboard and deletes all saved history entries (even when a search filter is active).

### System Monitor

Click the bar's CPU/RAM indicator (or run `panel toggle sysmon`) to inspect CPU usage and temperature, memory usage, GPU telemetry (sysfs for AMD/Intel; `nvidia-smi` for NVIDIA; runtime-suspended GPUs are left asleep), and disk usage.

Disk rows show `diskMounts` plus other mounted local or removable disks outside the system disk (discovered via `lsblk` and `jq`). Setting `diskMounts` to `[]` hides all disk rows.

### Region Screenshots

When `programs.zarishell.screenshot.enable` is `true` (the default), Home Manager installs `screenshot-region`:

1. Freezes the screen (`hyprpicker -r -z`), selects a region (`slurp`), and captures it (`grim`).
2. Saves `Screenshot_YYYYMMDD_HHMMSS.png` to `ZARISHELL_SCREENSHOT_DIR`, or `<XDG_PICTURES_DIR>/Screenshots`, or `$HOME/Pictures/Screenshots`.
3. Copies the PNG to the Wayland clipboard and sends a desktop notification with the image preview.

### About Page

**Settings → About** displays the active theme, license, Git commit revision (baked into Nix builds or detected from a Git checkout), and a release version if provided at build time.

## Hyprland Compositor Blur

Glass themes (`aero`, `liquid`) look best with Hyprland layer blur enabled. ZariShell assigns the following `wlr-layer-shell` namespaces:

| Namespace | Window |
| --- | --- |
| `shell-bar` | Bar (top, bottom, left, or right) |
| `shell-panel` | Modal panels, Quick Settings, Settings, launcher, calendar, etc. |
| `shell-notification` | Pop-up notification toasts |
| `shell-osd` | Volume, microphone, brightness, and keyboard layout OSD |
| `shell-polkit` | Polkit authentication dialog |
| `shell-bg` | Desktop wallpaper layer (do not blur) |
| `shell-lock-preview` | Lock-screen preview overlay (`QS_LOCK_PREVIEW=1`) |

Enable `blur`, `blur_popups`, and `no_anim` for `^shell-(bar|panel|notification|osd|polkit)$`. Example Hyprland Lua rule:

```lua
hl.layer_rule({
  name = "shell",
  match = { namespace = "^shell-(bar|panel|notification|osd|polkit)$" },
  no_anim = true,
  ignore_alpha = 0.5,
  blur = true,
  blur_popups = true,
})
```

> **Tip for Liquid Glass:** Lower `ignore_alpha` to `0.2`, and keep `barOpacity` / `panelOpacity` above your `ignore_alpha` threshold so Hyprland blurs the surface.

## Nix Module Options

### Home Manager (`programs.zarishell`)

Import `inputs.zarishell.homeManagerModules.default` (alias: `zarishell`). Updating the shell package through Home Manager restarts `quickshell.service` automatically via `X-Restart-Triggers`; updating `flake.lock` alone does not restart a running session.

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `enable` | `bool` | `false` | Enable ZariShell and its `quickshell` systemd user service. |
| `package` | `package` | `packages.<sys>.shell` | Quickshell config directory for the desktop shell. |
| `configName` | `string` | `"shell"` | Quickshell config name (`quickshell -c <name>`). |
| `pamService` | `string` | `"hyprlock"` | PAM service name used by the lock screen (`ZARISHELL_PAM_SERVICE`). |
| `systemdTarget` | `string` | `"hyprland-session.target"` | Systemd user target that starts `quickshell.service`. |
| `wallpaperDir` | `string` | `"~/Pictures/Wallpapers"` | Folder scanned by the wallpaper picker (`ZARISHELL_WALLPAPER_DIR`). |
| `wallpaper` | `null \| string` | `null` | Default wallpaper path until one is chosen in the picker (`ZARISHELL_WALLPAPER`). |
| `iconTheme` | `null \| string` | `gtk.iconTheme.name` (if GTK enabled) else `null` | XDG icon theme baked into `shell.qml` via `//@ pragma IconTheme`. When non-null, clears `QT_QPA_PLATFORMTHEME` so Qt skips loading GTK3/Pango/Cairo while still resolving themed icons. Set to `null` to keep the session's Qt platform theme. |
| `renderLoop` | `null \| "basic" \| "threaded"` | `null` | Sets `QSG_RENDER_LOOP`. `"basic"` shares one OpenGL context across windows for lower RAM/VRAM on single-monitor or matched-refresh setups; keep `null` on mixed-refresh multi-monitor setups. |
| `screenshot.enable` | `bool` | `true` | Install the `screenshot-region` helper into `home.packages`. |
| `runtimePackages` | `list of package` | See [`nix/hm-module.nix`](../nix/hm-module.nix) | CLI helpers placed on `quickshell.service`'s `PATH` (`bash`, `brightnessctl`, `cliphist`, `wl-clipboard`, `coreutils`, `pciutils`, `getent`, `libqalculate`, `util-linux`, `curl`, `jq`, `libjpeg_turbo`, `hyprpicker`). |
| `extraPackages` | `list of package` | `[ brightnessctl cliphist libnotify grim slurp hyprpicker ]` | Extra packages added to `home.packages`. |

### NixOS Lock PAM (`services.zarishell.pam`)

Import `inputs.zarishell.nixosModules.default` (alias: `greeter`).

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `enable` | `bool` | `false` | Provision a dedicated `/etc/pam.d/<serviceName>` policy for the ZariShell lock screen. |
| `serviceName` | `string` | `"zarishell"` | PAM service name. Must match `programs.zarishell.pamService` (or `ZARISHELL_PAM_SERVICE`). |

### NixOS Greeter (`services.zarishell.greeter`)

Runs ZariShell's login screen inside `cage` via `greetd`. Users are discovered from NSS within `minUid..maxUid`; manual username entry remains available for unlisted accounts.

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `enable` | `bool` | `false` | Enable `greetd` with the ZariShell login screen. |
| `quickshellPackage` | `package` | `pkgs.quickshell` | Quickshell package used to run the greeter. |
| `theme` | `null \| string` | `null` | Bundled theme name (`ZARISHELL_THEME`); `null` uses `modern`. |
| `wallpaper` | `null \| path` | `null` | Image baked into the greeter package (must be world-readable at build time); `null` uses the theme fallback background. |
| `mainMonitor` | `string` | `""` | Output name for the login card (e.g. `"DP-1"`). Empty auto-selects (external over internal, highest pixel count, then `0,0`). |
| `minUid` / `maxUid` | `int` | `1000` / `60000` | UID range shown in the user picker. |
| `sessionCommand` | `string` | `"start-hyprland"` | Fallback session command when no `.desktop` session matches. Quotes and backslash escapes work; shell expansion does not. |
| `sessionName` | `string` | `"Hyprland"` | Display label for the fallback session. |
| `hostLabel` | `string` | `"NixOS"` | Host label shown in the greeter's bottom bar. |
| `stateDir` | `string` | `"/var/lib/qs-greeter"` | Writable directory for greeter state (last user/session and Quickshell cache). |
| `cursor.package` / `name` / `size` | `package` / `string` / `int` | `kdePackages.breeze` / `"breeze_cursors"` / `24` | XCursor theme and size inside the greeter. |
| `softwareCursor` | `bool` | `true` | Export `WLR_NO_HARDWARE_CURSORS=1` (avoids invisible cursors on NVIDIA). |

## Lock Authentication

The lock screen defaults to the `hyprlock` PAM service. **Provision a PAM policy before locking**, or unlocking may be unavailable. Home Manager cannot create `/etc/pam.d` entries.

Recommended NixOS + Home Manager setup:

```nix
# NixOS (configuration.nix)
imports = [ inputs.zarishell.nixosModules.default ];
services.zarishell.pam.enable = true;
```

```nix
# Home Manager (home.nix)
programs.zarishell.pamService = "zarishell";
```

- For custom names, match `services.zarishell.pam.serviceName` with `programs.zarishell.pamService`.
- For standalone launches, export `ZARISHELL_PAM_SERVICE=<name>` and configure `/etc/pam.d/<name>` on your distribution.
- Lock PAM authentication is separate from `greetd` login authentication.

## Environment Variables

| Variable | Scope | Default | Purpose |
| --- | --- | --- | --- |
| `ZARISHELL_THEME` | Shell & Greeter | `"modern"` | Packaged fallback theme when `~/.config/zarishell/current` is absent. |
| `ZARISHELL_PAM_SERVICE` | Shell | `"hyprlock"` | PAM service used by the lock screen. |
| `ZARISHELL_WALLPAPER_DIR` | Shell | `$HOME/Pictures/Wallpapers` | Directory scanned by the wallpaper picker. |
| `ZARISHELL_WALLPAPER` | Shell | `""` | Default local wallpaper until changed in the picker. |
| `ZARISHELL_SCREENSHOT_DIR` | `screenshot-region` | XDG Pictures / `Screenshots` | Output directory for captured screenshots. |
| `QS_LOCK_PREVIEW` | Shell (dev) | `""` | Set to `1` to display a harmless, non-locking preview of the lock screen. |
| `QS_GREETER_CLOCK_FORMAT` | Greeter | `""` | Qt time format pattern for the greeter clock. |
| `QS_GREETER_DATE_FORMAT` | Greeter | `""` | Qt short date format pattern for the greeter. |
| `QS_GREETER_LONG_DATE_FORMAT` | Greeter | `""` | Qt long date format pattern for the greeter. |
| `QS_GREETER_MAIN_MONITOR` | Greeter | `""` | Output name for the login card (empty = auto). |
| `QS_GREETER_MIN_UID` / `QS_GREETER_MAX_UID` | Greeter | `1000` / `60000` | UID range shown in the greeter user picker. |
| `QS_GREETER_SESSIONS` | Greeter | `/run/current-system/sw/share/wayland-sessions` | Directory containing Wayland session `.desktop` files. |
| `QS_GREETER_SESSION_COMMAND` | Greeter | `"start-hyprland"` | Fallback session command. |
| `QS_GREETER_SESSION_NAME` | Greeter | `"Hyprland"` | Fallback session label. |
| `QS_GREETER_STATE` | Greeter | `"/var/lib/qs-greeter"` | Writable state directory for last user/session. |
| `QS_GREETER_HOST_LABEL` | Greeter | `"NixOS"` | Host label in the greeter's bottom bar. |

## Standalone Setup and Runtime Tuning

### Required CLI Helpers by Feature

Home Manager provides these automatically in `runtimePackages`. Standalone installations (`quickshell -p shell`) and custom `runtimePackages` overrides should keep the tools needed by enabled features:

| Feature | Required Tools on `PATH` |
| --- | --- |
| Clipboard history & wipe | `cliphist`, `wl-clipboard`, `flock` (`util-linux`) |
| Daily Bing wallpaper | `bash`, `coreutils`, `curl`, `jq`, `djpeg` (`libjpeg-turbo`) |
| Launcher calculator | `qalc` (`libqalculate`), `timeout` (`coreutils`) |
| Backlight brightness | `brightnessctl` |
| Accent screen eyedropper | `hyprpicker` |
| System Monitor extra disks & GPU names | `lsblk` (`util-linux`), `jq`, `lspci` (`pciutils`), `nvidia-smi` (NVIDIA GPUs) |
| User display name on lock screen | `getent` |
| Wi-Fi | `nmcli` (NetworkManager); `nm-connection-editor` (optional) |
| Region screenshot helper | `hyprpicker`, `slurp`, `grim`, `wl-clipboard`, `notify-send` (`libnotify`), `gawk`, `coreutils` |

### Memory and Logging Tuning

The Home Manager service exports two environment variables to reduce long-session heap growth and silence benign D-Bus/Qt warnings. Standalone launchers or custom systemd user units can set the same variables:

```sh
export MALLOC_CONF="narenas:2,dirty_decay_ms:1000,muzzy_decay_ms:1000"
export QT_LOGGING_RULES="quickshell.dbus.properties.warning=false;qt.qpa.services.warning=false"
```

- `MALLOC_CONF` limits `jemalloc` arena bloat across Qt/EGL worker threads.
- `QT_LOGGING_RULES` suppresses noisy D-Bus property warnings (for example, Flatpak Electron tray items missing `IconName` or Firefox MPRIS teardown races).
- Optionally export `QSG_RENDER_LOOP=basic` on single-monitor or matched-refresh setups for lower RAM and GPU memory usage.

## Translations

UI strings are wrapped in `qsTr()`, but Quickshell 0.3.2 does not yet include a translation catalog loader, so language packs are not supported yet.
