# Theme Authoring Guide

ZariShell separates UI behavior from visual styling. A theme can be as simple as a single `theme.json` color palette, or it can replace individual QML component looks and add shader effects.

## Contents

- [How Themes Work](#how-themes-work)
- [Quick Start](#quick-start)
- [theme.json Reference](#themejson-reference)
- [Color Formats and Palette Modes](#color-formats-and-palette-modes)
- [Color Tokens](#color-tokens)
- [Shape and Motion Tokens](#shape-and-motion-tokens)
- [Custom Component Looks](#custom-component-looks)
- [Optional Looks and Effects](#optional-looks-and-effects)
- [Bundled Theme Examples](#bundled-theme-examples)

## How Themes Work

A theme is a directory containing `theme.json`, optional QML component overrides, and any local assets (images, helper QML files):

```text
<theme-id>/
├── theme.json
├── components/
│   ├── Button.qml
│   └── Surface.qml
└── texture.png
```

- **User themes** go in `${XDG_CONFIG_HOME:-~/.config}/zarishell/themes/<theme-id>/`. They override bundled themes with the same ID.
- **Bundled themes** live in [`themes/`](../themes/).
- **Active theme** is tracked by the symlink `${XDG_CONFIG_HOME:-~/.config}/zarishell/current` (falling back to `$ZARISHELL_THEME` or `modern`).
- **Fallbacks**: Any omitted token falls back to [`shell/services/Theme.qml`](../shell/services/Theme.qml). Any component not listed in `"components"` uses the neutral look in [`shell/base/`](../shell/base/).

## Quick Start

1. Create a user theme folder and minimal `theme.json`:

   ```sh
   mkdir -p ~/.config/zarishell/themes/my-theme
   ```

   Save `~/.config/zarishell/themes/my-theme/theme.json`:

   ```json
   {
     "name": "My Theme",
     "description": "Clean slate with blue accents",
     "accent": "#5c7bd6",
     "colors": {
       "panel": "#24282e",
       "textSurface": "#ffffff"
     },
     "metrics": {
       "radius": 8
     }
   }
   ```

2. Activate it from **Settings → Appearance → Theme** or over IPC:

   ```sh
   quickshell -c shell ipc call theme set my-theme
   ```

3. Iterate live:
   - Edits to `theme.json` reload automatically.
   - After editing files in `components/`, trigger a component reload:

     ```sh
     quickshell -c shell ipc call theme reload
     ```

## theme.json Reference

```json
{
  "name": "My Theme",
  "description": "A short description shown in the theme picker",
  "accent": "#7a9cc6",
  "themeColors": {
    "panel": "#f21d1f24"
  },
  "colors": {
    "panel": { "h": 0, "s": 0.22, "l": 0.115, "a": 0.95 },
    "textSurface": "#ffffff",
    "myCustomGlow": [1, 1, 1, 0.12]
  },
  "metrics": {
    "radiusSmall": 4,
    "radius": 8,
    "radiusLarge": 14,
    "radiusFull": 999,
    "radiusFrame": 16,
    "barRadius": 12
  },
  "motion": {
    "durShort": 150,
    "durMedium": 280,
    "durLong": 420,
    "emphasized": [0.05, 0, 0.133, 0.06, 0.166, 0.4, 0.208, 0.82, 0.25, 1, 1, 1],
    "standard": [0.2, 0, 0, 1, 1, 1]
  },
  "components": ["Button", "Surface"]
}
```

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `name` | `string` | No | Display name in the theme picker (defaults to the directory name). |
| `description` | `string` | No | Short subtitle shown under the theme name. |
| `accent` | `string` | No | Fixed `#rrggbb` seed color (defaults to `"#7a9cc6"`). Legacy `"wallpaper"` values also fall back to the default seed unless the user selects **Wallpaper** mode. |
| `colors` | `object` | No | Map of color tokens (and optional custom theme tokens). |
| `themeColors` | `object` | No | Optional overrides layered on top of `colors` **only** when the user's Color palette is set to **Theme** (unset). Useful for neutral or light default palettes that switch to accent-tinted colors when the user picks a custom accent. |
| `metrics` | `object` | No | Corner radii and optional custom numeric tokens. |
| `motion` | `object` | No | Transition durations (ms) and easing Bezier curves. |
| `components` | `string[]` | No | Exact names of QML files provided under `components/<Name>.qml`. List only the components and effects you supply. |

## Color Formats and Palette Modes

### Color Value Formats

Every entry in `colors` and `themeColors` accepts one of the following formats:

| Format | Example | Behavior |
| --- | --- | --- |
| Hex RGB / ARGB | `"#24282e"`, `"#e01b1d21"` | Fixed opaque or translucent color (`#aarrggbb`). |
| Transparent | `"transparent"` | Fully transparent color. |
| RGBA array | `[1, 1, 1, 0.12]` | Red, green, blue, and optional alpha in `0–1`. |
| Accent keyword | `"accent"` | Resolves to the active accent seed color. |
| Accent-relative HSL | `{ "h": -0.02, "s": 0.55, "l": 0.36, "a": 0.52 }` | Hue offset (`h`, `0–1` around the color wheel) from the active accent hue; `s` and `l` (`0–1`) scale relative to the accent seed when overridden; `a` defaults to `1`. |

### How User Color Palette Modes Work

Users choose a **Color palette** in Settings (`accent` in `settings.json`):

1. **Theme** *(default)* — Uses `themeColors` over `colors` with the theme's `accent` seed.
2. **Custom color (`#rrggbb`)** — Ignores `themeColors`, remaps `"accent"` and `{ h, s, l, a }` tokens around the user's chosen color while preserving hue offsets and relative lightness, and adjusts `textPrimary` for readability.
3. **Wallpaper (`"wallpaper"`)** — Averages the active wallpaper to tint shared backgrounds, containers, insets, and accent roles, even when a manifest sets literal hex colors. Bright pastel wallpapers switch to light surfaces with dark text while still respecting explicit `barOpacity` and `panelOpacity` settings. Contrast is enforced automatically on `textPrimary`, `textPrimaryContainer`, `textButtonDefault`, and error text.

To make custom QML components adapt cleanly across all three modes, rely on `Theme.*` tokens or `control.tint` rather than hard-coded colors, and keep status colors separate from accent colors.

## Color Tokens

### Backgrounds and Overlays

| Token | Purpose |
| --- | --- |
| `surface` | Base desktop surface behind the wallpaper and contrast fallback |
| `bar` | Bar background (alpha overridden by user `barOpacity`) |
| `panel` | Panels, dialogs, OSD, and notification toasts (alpha overridden by user `panelOpacity`) |
| `panelError` | Critical notification toast background |
| `backdrop` | Solid fallback layer behind lock-screen and greeter wallpapers |
| `scrim` | Translucent dim layer behind drop-down overlays |
| `scrimStrong` | Stronger dim layer behind modal dialogs (Polkit, etc.) |
| `badge` | Unread notification count badge |

### Accent, Selection, and Buttons

| Token | Purpose |
| --- | --- |
| `accent` | Accent icons, indicators, and highlights |
| `highlight` | Hover, selection, and active-state tint |
| `primary` | Primary filled controls and indicators |
| `primaryContainer` | Tinted container fill (e.g. text selection background) |
| `buttonDefault` | Default/primary `ActionButton` (`filled: true`) face |

### Containers and Recessed Areas

| Token | Purpose |
| --- | --- |
| `surfaceContainer` | Subtle raised card/button surface |
| `surfaceContainerHigh` | Secondary raised surface (hovered cards, thumbnails) |
| `surfaceContainerHighest` | Highest container surface (picture mats, nested cards) |
| `inset` | Recessed wells (slider tracks, text fields, list wells) |
| `insetBorder` | Border around recessed wells |
| `insetEdge` | Subtle inner edge on framed bar trays |

### Borders and Dividers

| Token | Purpose |
| --- | --- |
| `border` | Outer 1px border on surfaces and fills |
| `borderLight` | Subtle inner or secondary edge |
| `outline` | Prominent control outlines and muted meter fills |
| `outlineVariant` | Secondary outlines |
| `outlineFaint` | Subtle list-card and well inner outlines |
| `divider` | Standard separator line |
| `dividerStrong` | Emphasized separator line (e.g. desktop-facing edge of a docked bar) |

### Text

| Token | Purpose |
| --- | --- |
| `textSurface` | Primary text on `bar`, `panel`, and `surface` |
| `textSurfaceVariant` | Secondary/muted labels and hints |
| `textSoft` | Soft secondary display text |
| `textShadow` | Optional drop-shadow color under body text (`"transparent"` to disable) |
| `textPrimary` | Text over `primary` fills |
| `textPrimaryContainer` | Text over `primaryContainer` fills |
| `textButtonDefault` | Text over `buttonDefault` fills (auto-selected for contrast when omitted) |

### Status and Destructive Actions

| Token | Purpose |
| --- | --- |
| `success` | Positive status indicators |
| `warning` | Warnings, boosted volume (`>100%`), Polkit shield |
| `error` | Error icons, text, and critical meters |
| `errorContainer` | Soft error banner background |
| `errorOutline` | Error border |
| `criticalContainer` | Critical notification card fill |
| `danger` | Destructive action icon (e.g. Shut down) |
| `dangerHighlight` | Destructive action hover/focus tint |

## Shape and Motion Tokens

### `metrics`

Radii are multiplied at runtime by user `scale` and `radius` settings (except `radiusFull`).

| Token | Default (px) | Purpose |
| --- | --- | --- |
| `radiusSmall` | `3` | Small chips and compact controls |
| `radius` | `5` | Standard buttons, fields, highlights, and list rows |
| `radiusLarge` | `8` | Panels, dialogs, cards, and toasts |
| `radiusFull` | `999` | Pill and circular shapes |
| `radiusFrame` | `10` | Matted picture frames (avatars) |
| `barRadius` | `0` *(floored to `radiusLarge`)* | Floating bar and bar-pill corner radius |

### `motion`

Durations are scaled by user `animationSpeed` and reduced to `0` when `reduceMotion` is enabled. Curves are Qt `Easing.BezierSpline` control-point arrays.

| Token | Default | Purpose |
| --- | --- | --- |
| `durShort` | `150` ms | Hover, press, focus borders |
| `durMedium` | `280` ms | Opacity fades, switch slides, selection states |
| `durLong` | `420` ms | Panel open/close motion |
| `emphasized` | `[0.05, 0, 0.133, 0.06, 0.166, 0.4, 0.208, 0.82, 0.25, 1, 1, 1]` | Spatial movement curve |
| `standard` | `[0.2, 0, 0, 1, 1, 1]` | Fade and standard easing curve |

> Font family, text/icon sizes, interface spacing, and bar layout are controlled by [user settings](CONFIGURATION.md#settings-reference), not theme tokens.

## Custom Component Looks

Each themeable primitive in `shell/ui/` instantiates its look via `Loader { source: Theme.component("<Name>") }`. Inside `components/<Name>.qml`:

- Write `import qs` to access `Theme.*` tokens and helpers.
- Read state from the host wrapper via the `control` ID.
- Read custom theme-only tokens with `Theme.color("myToken", fallback)` and `Theme.metric("myMetric", fallback)`.
- Resolve bundled images or textures relative to the component with `Qt.resolvedUrl("../grain.png")`.

### Minimal Example (`components/Button.qml`)

```qml
import QtQuick
import qs

Rectangle {
    radius: control.radius
    color: control.framed ? Theme.surfaceContainer : "transparent"
    border.width: control.framed || control.lit ? 1 : 0
    border.color: control.lit ? Theme.withAlpha(control.tint, 0.5) : Theme.borderLight

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: control.pressed
            ? Theme.inset
            : Theme.withAlpha(control.tint, 0.28 * control.level)
        Behavior on color { ColorAnimation { duration: Theme.durShort } }
    }
}
```

### Base Component Contract

List only the components you override in `theme.json`'s `"components"` array:

| Component | `control` Properties | Notes |
| --- | --- | --- |
| `Surface` | `radius`, `color`, `shadow`, `headerHeight`, `attachedTop`, `attachedBottom`, `attachedLeft`, `attachedRight`, `attachedSides` | Panel, bar, dialog, and card background. `headerHeight > 0` marks a top title band a theme may style. |
| `Button` | `active`, `framed`, `radius`, `tint`, `hovered`, `pressed`, `lit`, `level`, `restyleContent` | Interactive button face. `lit` is `active \|\| hovered`; `level` (`0–1`) reflects press/hover/active strength. |
| `Highlight` | `tint`, `level`, `bordered`, `radius` | Shared hover/selection highlight for list rows and tiles. |
| `Switch` | `checked`, `hovered`, `pressed`, `activeFocus` | On/off toggle switch. |
| `Slider` | `value`, `shown`, `tone`, `interactive`, `hovered`, `pressed`, `thumbX(thumbWidth)` | Slider or read-only meter (`interactive: false`). Use `shown` (`0–1`) for live drag fill and `Theme.toneColor(control.tone, fallback)` for `"normal"`, `"accent"`, `"warning"`, `"critical"`, `"muted"`. |
| `Field` | `focused`, `prominent` | Text input frame (`prominent: true` on lock/login password fields). |
| `Frame` | `padding`, `radius`, `innerRadius`, `color`, `bordered` | Optional overlay drawn *above* (`z: 1`) clipped avatars and cover art (e.g. glass reflection). |
| `Fill` | `color`, `radius`, `bordered`, `role` | Filled shape where `role` is `"button"`, `"orb"`, or `"badge"`. |
| `Backdrop` | `source`, `role` | Full-screen background for `"lock"` and `"login"` screens (`source` is the wallpaper URL, which may be empty). |
| `Divider` | `strong` | Thin 1px separator line (`strong: true` for emphasized edges). |

## Optional Looks and Effects

In addition to the 10 base components above, themes can provide optional overrides or `MultiEffect` layers by listing their names in `"components"`:

| Name | Where It Applies | Details |
| --- | --- | --- |
| `FilledButton` | `ActionButton` when `filled: true` | Replaces the plain `Theme.buttonDefault` inset fill. Reads `control.radius`, `control.hovered`, and `control.pressed`. |
| `Glow` | `LogonClock` (lock screen and greeter) | Applied as a Qt `layer.effect` (typically a `MultiEffect` shadow/glow). |
| `ActiveContent` | `Button` content while `active: true` | Applied as a `layer.effect` on `Button`'s `content` (e.g. recoloring glyphs on a bright active fill). Skipped when `control.restyleContent` is `false`; children in `plainContent` are never restyled. |

## Bundled Theme Examples

Explore [`themes/`](../themes/) for working references:

| Theme | Techniques Demonstrated |
| --- | --- |
| [`themes/modern/`](../themes/modern/) | Neutral `themeColors` paired with accent-relative `colors` |
| [`themes/aero/`](../themes/aero/) | Glossy glass gradients, custom sheen tokens, `Frame` reflections |
| [`themes/ink/`](../themes/ink/) | Zero-radius paper UI, `paper-grain.png` texture (`Qt.resolvedUrl`), `Glow` clock effect |
| [`themes/liquid/`](../themes/liquid/) | Frosted capsules, light `themeColors`, `ActiveContent` glyph recoloring, helper `GlassEdge.qml` |
| [`themes/metro/`](../themes/metro/) | Flat geometric zero-radius styling with minimal component overrides |
| [`themes/signal/`](../themes/signal/) | Tactile hardware look, `FilledButton`, reusable local subcomponents (`Bevel.qml`, `MetalKnob.qml`) |

For selecting themes at runtime and configuring Hyprland blur for glass themes, see [Configuration Guide — Theme Selection](CONFIGURATION.md#theme-selection) and [Hyprland Compositor Blur](CONFIGURATION.md#hyprland-compositor-blur).
