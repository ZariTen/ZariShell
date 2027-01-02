# ZariShell

A themeable desktop shell and optional `greetd` login screen for [Hyprland](https://hyprland.org), built with [Quickshell](https://quickshell.org) (Qt 6 QML) and packaged as a Nix flake.

## Features

- **Panel bar** — Placeable on the top, bottom, left, or right edge (full strip or floating pills) with workspaces, open window icons, active media pill, CPU/RAM indicators, system tray, capture/privacy indicators, Caps Lock, keyboard layout switcher, battery/network/volume status, unread notifications badge, and clock.
- **Overlays & launcher** — Application launcher with frequency ranking and inline Qalculate math/unit calculator, clipboard history (`cliphist`), and window switcher.
- **Quick Settings** — Output/input audio controls with device pickers and per-app volume sliders (PipeWire), Wi-Fi management (NetworkManager), Bluetooth, Do Not Disturb, backlight brightness, and power actions.
- **Desktop panels** — Notification center and pop-up toasts, calendar, system monitor (CPU, RAM, GPU, temperatures, disks), power menu, and wallpaper picker with optional Bing Wallpaper of the Day.
- **Security & login** — `ext-session-lock` lock screen with PAM authentication, built-in Polkit agent, and an optional standalone `greetd` greeter running in `cage`.
- **Live theming** — Six bundled themes, custom user themes, wallpaper-derived color palettes, and live-reloading JSON settings.

### Bundled themes

| Theme ID | Name | Style |
| --- | --- | --- |
| `modern` | Modern *(default)* | Dark rounded islands |
| `aero` | Aero | Tinted glossy glass |
| `ink` | Ink | Ivory ink on warm charcoal paper |
| `liquid` | Liquid Glass | Frosted glass capsules |
| `metro` | Metro | Flat geometric tiles |
| `signal` | Signal | Beveled graphite, metal controls, and phosphor accents |

## Documentation

| Document | Audience | Contents |
| --- | --- | --- |
| [Configuration Guide](docs/CONFIGURATION.md) | Users & system admins | Settings (`settings.json`), IPC commands, NixOS/Home Manager options, Hyprland setup, PAM lock, greeter, and environment variables |
| [Theme Authoring Guide](docs/THEMES.md) | Theme authors | Creating themes, `theme.json` schema, color palette modes, design tokens, and custom QML component looks |
| [Architecture Guide](ARCHITECTURE.md) | Developers & AI agents | Repository layout, `qmldir` import model, services, JS libraries, lifecycle patterns, on-disk state, and test suites |

## Requirements

- **Compositor**: [Hyprland](https://hyprland.org) (Wayland)
- **Runtime**: [Quickshell](https://quickshell.org) (installed automatically by the Home Manager module)
- **Fonts**: `Noto Sans` (default UI font; configurable) and `JetBrainsMono Nerd Font Propo` (icons)
- **System services**: PipeWire (audio & capture indicators), NetworkManager (Wi-Fi), BlueZ (Bluetooth), and a PAM policy for screen locking

## Quick Start (Nix Flake)

### 1. Add the flake input

```nix
# flake.nix
inputs.zarishell = {
  url = "github:ZariTen/ZariShell";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

### 2. Enable the desktop shell (Home Manager)

```nix
# home.nix
imports = [ inputs.zarishell.homeManagerModules.default ];

programs.zarishell = {
  enable = true;
  pamService = "zarishell"; # must match your NixOS PAM service name
};
```

### 3. Provision PAM for screen locking (NixOS)

> **Important:** Home Manager cannot create `/etc/pam.d` policies. Configure a PAM service before locking the screen, or unlocking will fail.

```nix
# configuration.nix
imports = [ inputs.zarishell.nixosModules.default ];

services.zarishell.pam.enable = true; # provisions /etc/pam.d/zarishell
```

### 4. Optional: enable the `greetd` login screen (NixOS)

```nix
# configuration.nix
services.zarishell.greeter = {
  enable = true;
  theme = "modern"; # optional; null uses the default theme
};
```

See the [Configuration Guide](docs/CONFIGURATION.md#nix-module-options) for all Home Manager and NixOS options.

## Hyprland Keybindings

ZariShell exposes panels, settings, themes, media controls, and locking over Quickshell IPC (assuming the default `configName = "shell"`):

```ini
# Panels & overlays
bind = SUPER, Space,  exec, quickshell -c shell ipc call panel toggle launcher
bind = SUPER, V,      exec, quickshell -c shell ipc call panel toggle clipboard
bind = ALT,   Tab,    exec, quickshell -c shell ipc call panel toggle switcher
bind = SUPER, W,      exec, quickshell -c shell ipc call panel toggle wallpaper
bind = SUPER, comma,  exec, quickshell -c shell ipc call settings toggle
bind = SUPER, Escape, exec, quickshell -c shell ipc call panel toggle power
bind = SUPER, L,      exec, quickshell -c shell ipc call lock lock

# Media & brightness keys
bindel = , XF86AudioRaiseVolume,  exec, quickshell -c shell ipc call media volumeUp
bindel = , XF86AudioLowerVolume,  exec, quickshell -c shell ipc call media volumeDown
bindl  = , XF86AudioMute,         exec, quickshell -c shell ipc call media volumeMute
bindl  = , XF86AudioMicMute,      exec, quickshell -c shell ipc call media micMute
bindel = , XF86MonBrightnessUp,   exec, quickshell -c shell ipc call media brightnessUp
bindel = , XF86MonBrightnessDown, exec, quickshell -c shell ipc call media brightnessDown

# Region screenshot helper (installed by Home Manager by default)
bind = , Print, exec, screenshot-region
```

For the full IPC reference and compositor blur rules, see [Configuration Guide — IPC Commands](docs/CONFIGURATION.md#ipc-commands) and [Hyprland Compositor Blur](docs/CONFIGURATION.md#hyprland-compositor-blur).

## Running Standalone (Without Nix)

You can run ZariShell directly from a Git checkout with Quickshell:

```sh
quickshell -p ./shell
```

Standalone installations do not get the Home Manager wrapper automatically, so make sure your `PATH` includes the optional CLI helpers for features you use (`cliphist`, `wl-clipboard`, `flock`, `brightnessctl`, `qalc`, `curl`, `jq`, `djpeg`, `hyprpicker`, `lsblk`, `lspci`, `getent`) and configure a PAM service via `ZARISHELL_PAM_SERVICE` (defaults to `hyprlock`). See [Standalone Setup and Runtime Tuning](docs/CONFIGURATION.md#standalone-setup-and-runtime-tuning) for details.

## License

[MIT](LICENSE)
