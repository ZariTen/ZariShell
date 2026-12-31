# Configuration

Open settings from quick settings, or bind it in Hyprland:

```ini
bind = SUPER, comma, exec, quickshell -c shell ipc call settings toggle
```

Settings are grouped into Appearance (including themes), Bar & workspaces,
Text & motion, and Privacy. Each section keeps less common adjustments under
**Advanced**; moving a control does not change its saved value. Click a
slider’s value to type a number (percentages use 100 for 100%); Enter applies
it, Escape cancels. Values use the slider’s range and step.

Settings save to `${XDG_CONFIG_HOME:-~/.config}/zarishell/settings.json` and apply
live. You can edit the JSON directly; missing keys use defaults. Invalid JSON
is left untouched and blocks saving. The greeter does not read this file.

## Settings keys

Sizes are in pixels before UI scaling. "Theme" means the active theme's value.

| Key | Default | Purpose |
| --- | --- | --- |
| `scale` | 1 | Overall UI scale. |
| `radius` | 1 | Corner radius multiplier; 0 makes corners square. |
| `spacing` | 1 | Spacing multiplier. |
| `barHeight` | 42 | Bar height. |
| `barStyle` | `"full"` | `"full"` (one strip) or `"pills"` (separate groups). |
| `barFloating` | false | Float either bar style away from the screen edges. Existing floating layouts are preserved. |
| `workspaceStyle` | `"dots"` | `"dots"`, `"numbers"`, `"pills"` or `"diamonds"`. |
| `barGap` | 8 | Floating gap slider: distance from screen edges, 0–24 px in settings. Applies to either floating bar style. |
| `barOpacity` / `panelOpacity` | Theme | Background opacity, 0–1. |
| `accent` | Theme | **Color palette**: unset uses the theme's fixed colors, `"wallpaper"` tints the shell from the current wallpaper, and `"#rrggbb"` sets a custom seed. |
| `bingWallpaper` | false | Use Bing's daily image instead of the selected local wallpaper. |
| `font` | Noto Sans | Font family, shared across themes. Install Noto Sans if it is missing; otherwise Qt uses a fallback. |
| `fontSize` / `iconSize` | 13 / 16 | Base text and icon sizes. |
| `animationSpeed` | 1 | Animation multiplier; 2 is twice as fast. |
| `reduceMotion` | false | Disable transitions; spinners still run. |
| `avatarSize` | 112 | Lock-screen avatar size. |
| `panelWidth` | 1 | Panel width multiplier. |
| `dim` | 0.5 | Dimmed-item opacity factor. |
| `clockFormat` / `dateFormat` / `longDateFormat` | `""` | Qt format patterns; empty uses the locale. Clocks update each minute. |
| `notificationTimeout` | 5000 | Default popup duration in ms; 0 keeps it visible. Sender timeouts take precedence; critical popups stay visible. |
| `notificationHistoryLimit` / `notificationPopupLimit` | 50 / 4 | History and popup caps; popup limit 0 hides popups. |
| `diskMounts` | Root and home | Absolute paths to monitor; mounted disks outside the system disk are added automatically; `[]` hides all disk rows. |
| `useSystemdScope` | `"auto"` | Auto-detect systemd scopes; `false` bypasses them, `true` requires them. |
| `clipboardHistory` | true | Enable collection and history access. Disabling does not delete stored entries. |
| `clipboardHistoryLimit` | 80 | Maximum clipboard history entries to keep and display (1–999). |
| `wifiDevice` | `""` | Preferred Wi-Fi interface; empty selects automatically. |

On the Clipboard history screen, **Clear clipboard** empties the current
clipboard and deletes all saved entries, even when a search is active.
To clear saved history, standalone installations and custom `runtimePackages`
need `flock` from `util-linux` alongside `cliphist` and `wl-clipboard`.

## Daily wallpaper

Open **Wallpapers** (`quickshell -c shell ipc call panel toggle wallpaper`)
and turn on **Bing wallpaper of the day**. Turn it off to restore your last
local wallpaper, or pick a local image to stop automatic updates.

ZariShell checks Bing's regional archive at startup and when the local date
changes. If the image isn't available, it keeps the cached or local wallpaper
and retries every 15 minutes. The desktop and lock screen share one image.
ZariShell downloads Bing's UHD (`3840 × 2160`) rendition (falling back to
`1920 × 1080` if UHD is unavailable), and each display decodes it to its own
physical size. The greeter is unchanged.

Home Manager includes the required tools. Standalone installations and custom
`runtimePackages` need Bash, coreutils, curl, jq and `djpeg` (libjpeg-turbo).

## Launcher calculator

Type arithmetic such as `2 + 2` directly in the launcher. Prefix functions or
unit conversions with `=`, for example `= sqrt(81)` or `= 10 km to mi`.
The result appears above application matches; press Enter or click it to copy.

This uses Qalculate's `qalc`, included in the Home Manager runtime defaults.
Standalone installations and custom `runtimePackages` need `libqalculate` and
`coreutils` on PATH. Exchange-rate updates are disabled; currency conversions
may use older locally available rates.

## Theme selection

User themes go in `${XDG_CONFIG_HOME:-~/.config}/zarishell/themes/<name>/`.
Choose one in settings, or use IPC:

```sh
quickshell -c shell ipc call theme list
quickshell -c shell ipc call theme set aero
```

Other theme commands: `next`, `prev`, `current`, `reload`. IPC examples assume
`programs.zarishell.configName = "shell"`.

## Compositor blur

Enable Hyprland layer blur for glass themes. Example Lua rule:

```lua
hl.layer_rule({ name = "shell", match = { namespace = "^shell-(bar|panel|notification|osd|polkit)$" },
    no_anim = true, ignore_alpha = 0.5, blur = true, blur_popups = true })
```

Use `ignore_alpha = 0.2` for Liquid Glass. Keep surface opacity above this
threshold so Hyprland blurs it.

## Capture indicators

The bar shows a monitor for screen or window capture, a camera for camera
use, a microphone for input capture, and a waveform for system audio capture.
Hover over an icon for the app names reported by PipeWire. The icons disappear
when capture stops. Muting a microphone silences it but need not close an
app's capture stream. Normal audio playback does not light up an indicator.

ZariShell watches active PipeWire links, not the audio or video itself. It
also listens for Hyprland screencast events for direct capture. These events
do not identify the app or replay captures started before the shell. Direct
ALSA or V4L2 access, browser-internal tab sharing and capture methods that
bypass both signals may not appear. Video identification depends on source
metadata; a missing icon is not a guarantee that nothing is recording.

## System setup

Wi-Fi requires NetworkManager; audio uses PipeWire. The Home Manager module
provides the shell's command-line helpers. If you override `runtimePackages`,
keep the tools needed by your enabled features.

The system monitor lists the configured `diskMounts` paths plus other mounted
local disks (including removable drives), skipping extra mounts on the system
disk and empty mount lists. Detecting those extra disks uses `lsblk`
(util-linux) and `jq`, both in the default runtime packages and present on
NixOS.

Click the bar's **network or speaker icon** to open Quick Settings. The volume
row adjusts or mutes the current output. Its arrow opens Sound to select the
default devices or adjust microphone volume. Scroll over the bar's speaker
icon to adjust output volume without opening the panel. Changing microphone
volume does not unmute it.

To open Sound from the keyboard, add a Hyprland binding such as:

```ini
bind = SUPER, V, exec, quickshell -c shell ipc call panel toggle sound
```

The microphone popup follows mute changes on the default PipeWire input. To
wire a microphone mute key, bind it to `quickshell -c shell ipc call media micMute`.

`nm-connection-editor` is optional for repairing saved Wi-Fi profiles. You can
use `nmcli` instead. Updating the shell package through Home Manager can restart
Quickshell; updating the lockfile alone does not.

| Environment variable | Purpose |
| --- | --- |
| `ZARISHELL_THEME` | Packaged fallback theme; default `modern`. |
| `ZARISHELL_WALLPAPER_DIR` / `ZARISHELL_WALLPAPER` | Wallpaper folder and default image; also exposed as Home Manager options `wallpaperDir` / `wallpaper`. |
| `ZARISHELL_SCREENSHOT_DIR` | Screenshot folder; otherwise uses XDG Pictures/Screenshots, then `$HOME/Pictures/Screenshots`. |
| `QS_GREETER_CLOCK_FORMAT` / `QS_GREETER_DATE_FORMAT` / `QS_GREETER_LONG_DATE_FORMAT` | Greeter date/time patterns. |

The wallpaper picker overrides the default image. Disable the screenshot helper
with `programs.zarishell.screenshot.enable = false`.

### Home Manager runtime options & standalone tuning

The Home Manager service sets `MALLOC_CONF=narenas:2,dirty_decay_ms:1000,muzzy_decay_ms:1000`
to curb `jemalloc` arena bloat across Qt/EGL threads, and sets
`QT_LOGGING_RULES=quickshell.dbus.properties.warning=false;qt.qpa.services.warning=false`
to silence noisy D-Bus property warnings (for example, Flatpak Electron tray
icons failing `IconName` or Firefox MPRIS teardown races). Standalone
installations running `quickshell -p shell` directly can export the same two
variables in their launcher or user service.

Two optional Home Manager knobs live under `programs.zarishell`:

- `iconTheme`: XDG icon theme name baked into `shell.qml` via
  `//@ pragma IconTheme`. Defaults to `config.gtk.iconTheme.name` when
  `gtk.enable` is true (otherwise `null`). Whenever non-null, the service clears
  `QT_QPA_PLATFORMTHEME` so Qt skips loading GTK3/Pango/Cairo while still
  resolving themed app icons. Set `iconTheme = null` to keep the session's Qt
  platform theme.
- `renderLoop`: optional `QSG_RENDER_LOOP` value (`"basic"`, `"threaded"`, or
  `null` for Qt's default). `"basic"` shares one OpenGL context across shell
  windows for lower RAM and GPU memory on single-monitor or matched-refresh
  setups; keep `null` on mixed-refresh multi-monitor setups.

## Greeter

NixOS options live under `services.zarishell.greeter`:

- `theme`: optional bundled theme name (`ZARISHELL_THEME`); `null` uses the
  default theme.
- `sessionCommand`: fallback command; default `start-hyprland`. Quoted arguments
  work, but shell expansion does not.
- `minUid` / `maxUid`: user-picker range; defaults 1000 / 60000. Standalone
  equivalents: `QS_GREETER_MIN_UID` / `QS_GREETER_MAX_UID`.

Users come from NSS. Manual username entry remains available for unlisted users.

## Lock authentication

The lock screen defaults to the `hyprlock` PAM service. **Provision that policy
before locking**, or authentication may be unavailable. Home Manager cannot
create system PAM policies.

For a dedicated policy on NixOS:

```nix
# NixOS
imports = [ inputs.zarishell.nixosModules.default ];
services.zarishell.pam.enable = true;
```

```nix
# Home Manager
programs.zarishell.pamService = "zarishell";
```

For custom names, match `services.zarishell.pam.serviceName` with
`programs.zarishell.pamService`. Standalone launches use `ZARISHELL_PAM_SERVICE`.
Other distributions must provide a suitable PAM policy themselves. This is
separate from greetd login authentication.

## Translations

Strings are marked for translation, but Quickshell 0.3.2 has no catalog loader.
Language packs are not supported yet.
