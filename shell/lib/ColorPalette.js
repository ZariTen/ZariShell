.pragma library

// Pure color math, WCAG contrast checks, and wallpaper/pastel palette
// derivation shared by Theme.qml (shell and greeter).

function clamp(value, minValue, maxValue) {
    return Math.max(minValue, Math.min(maxValue, value));
}

function withAlpha(colorValue, alphaValue) {
    if (alphaValue === colorValue.a)
        return colorValue;
    return Qt.rgba(colorValue.r, colorValue.g, colorValue.b, clamp(alphaValue, 0, 1));
}

function tone(hueValue, saturation, lightness, alpha) {
    return Qt.hsla(((hueValue % 1) + 1) % 1, saturation, lightness, alpha === undefined ? 1 : alpha);
}

// themeSpec[sectionName][key], or fallbackValue when that theme does not set it.
function specValue(themeSpec, sectionName, key, fallbackValue) {
    var section = themeSpec ? themeSpec[sectionName] : null;
    if (section !== null && typeof section === "object" && section[key] !== undefined)
        return section[key];
    return fallbackValue;
}

// Legacy manifests may ask for wallpaper. Only the user's Wallpaper option samples it.
function specAccent(themeSpec) {
    if (themeSpec && typeof themeSpec.accent === "string" && themeSpec.accent !== "" && themeSpec.accent !== "wallpaper")
        return themeSpec.accent;
    return "#7a9cc6";
}

function relativeLuminance(value) {
    function linear(channel) {
        return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4);
    }
    return 0.2126 * linear(value.r) + 0.7152 * linear(value.g) + 0.0722 * linear(value.b);
}

function contrastRatio(foreground, background) {
    var fg = relativeLuminance(Qt.tint(background, foreground));
    var bg = relativeLuminance(background);
    return (Math.max(fg, bg) + 0.05) / (Math.min(fg, bg) + 0.05);
}

function readableText(surface, panel, fill, preferred, alternate) {
    // Resolve translucent faces against the panel before comparing contrast.
    var background = Qt.tint(Qt.tint(surface, panel), fill);
    if (contrastRatio(preferred, background) >= 4.5)
        return preferred;
    if (contrastRatio(alternate, background) >= 4.5)
        return alternate;
    return relativeLuminance(background) > 0.179 ? Qt.rgba(0, 0, 0, 1) : Qt.rgba(1, 1, 1, 1);
}

function readableStatusText(foreground, background) {
    var toward = relativeLuminance(background) > 0.179 ? 0 : 1;
    for (var step = 0; step <= 10; step++) {
        var tint = step === 0 ? foreground : Qt.tint(foreground, Qt.rgba(toward, toward, toward, step / 10));
        if (contrastRatio(tint, background) >= 4.5)
            return tint;
    }
    return Qt.rgba(toward, toward, toward, 1);
}

function wallpaperSeed(wallpaperColor, wallpaperHue) {
    // Fade weak chroma to neutral: tiny color differences in dark pixels are not a useful hue.
    var chroma = Math.max(wallpaperColor.r, wallpaperColor.g, wallpaperColor.b)
        - Math.min(wallpaperColor.r, wallpaperColor.g, wallpaperColor.b);
    return tone(wallpaperHue, wallpaperColor.hslSaturation * clamp((chroma - 0.02) / 0.10, 0, 1), wallpaperColor.hslLightness);
}

// Accent of a theme whose own accent is themeAccentValue: the accent
// setting wins over the theme's, and "wallpaper" is a tone of the
// wallpaper hue. { mode, seed, hue } plus, when the setting replaces
// it, the theme's own seed (base) that its tones are written against.
function resolveAccent(themeAccentValue, legacyWallpaper, userAccentOverride, wallpaperColor, wallpaperHue) {
    var mode = userAccentOverride !== "" ? userAccentOverride : themeAccentValue;
    var seed = mode === "wallpaper" ? wallpaperSeed(wallpaperColor, wallpaperHue) : Qt.lighter(mode, 1);
    // Keep the authored lightness of legacy decorative tokens when Wallpaper is explicit.
    var base = null;
    if (mode !== themeAccentValue && !(legacyWallpaper && mode === "wallpaper"))
        base = legacyWallpaper ? tone(0, 0.6, 0.6) : Qt.lighter(themeAccentValue, 1);

    return {
        "mode": mode,
        "seed": seed,
        "hue": mode === "wallpaper" ? wallpaperHue : Math.max(0, seed.hslHue),
        "pastel": userAccentOverride === "wallpaper" && seed.hslLightness >= 0.76 && relativeLuminance(seed) >= 0.50,
        "base": base
    };
}

// A theme's { h, s, l } tone is written against its own seed. When the
// seed is another color (the accent setting), the tone moves with it:
// hue by the offset h, saturation in proportion, and lightness mapped so
// the theme seed's lightness lands on the new one while 0 and 1 stay put
// (dark tones stay darker than light ones).
function accentTone(accentState, hueOffset, saturation, lightness, alpha) {
    var base = accentState.base;
    var seed = accentState.seed;
    if (base === null) {
        if (accentState.mode === "wallpaper")
            saturation *= seed.hslSaturation;
        return tone(accentState.hue + hueOffset, saturation, lightness, alpha);
    }
    if (base.hslSaturation > 0.01)
        saturation = clamp(saturation * seed.hslSaturation / base.hslSaturation, 0, 1);
    var fromLightness = clamp(base.hslLightness, 0.01, 0.99);
    var toLightness = seed.hslLightness;
    if (lightness <= fromLightness)
        lightness = lightness * toLightness / fromLightness;
    else
        lightness = toLightness + (lightness - fromLightness) * (1 - toLightness) / (1 - fromLightness);
    return tone(accentState.hue + hueOffset, saturation, lightness, alpha);
}

function wallpaperSurfaceLightness(key) {
    switch (key) {
    case "surface":                 return 0.14;
    case "bar":                     return 0.26;
    case "panel":                   return 0.24;
    case "surfaceContainer":        return 0.25;
    case "surfaceContainerHigh":    return 0.27;
    case "surfaceContainerHighest": return 0.29;
    case "inset":                   return 0.11;
    case "backdrop":                return 0.12;
    default:                        return -1;
    }
}

function pastelColor(key, original, seed) {
    function shade(lightness, alpha) {
        return tone(seed.hslHue < 0 ? 0 : seed.hslHue, seed.hslSaturation, clamp(lightness, 0, 1), alpha);
    }
    var lightness = seed.hslLightness;
    switch (key) {
    case "bar":
    case "panel":
    case "panelError": {
        // Pale, translucent fills still need enough coverage over dark windows. Explicit
        // barOpacity/panelOpacity settings are applied separately after this default.
        var opacity = Math.max(Qt.lighter(original, 1).a, 0.76);
        return key === "panelError" ? Qt.hsla(0.97, 0.52, 0.88, opacity) : withAlpha(seed, opacity);
    }
    case "surface":                 return shade(lightness + 0.05, 1);
    case "backdrop":                return shade(lightness - 0.06, 1);
    case "surfaceContainer":        return shade(lightness + 0.02, Qt.lighter(original, 1).a);
    case "surfaceContainerHigh":    return shade(lightness - 0.03, Qt.lighter(original, 1).a);
    case "surfaceContainerHighest": return shade(lightness - 0.06, Qt.lighter(original, 1).a);
    case "inset":                   return shade(lightness - 0.04, Qt.lighter(original, 1).a);
    case "paper":
    case "startScreen":
    case "tileHover":               return shade(lightness - 0.05, Qt.lighter(original, 1).a);
    case "glassFill":               return shade(lightness - 0.15, Qt.lighter(original, 1).a);
    case "accent":                  return shade(0.27, 1);
    case "highlight":               return shade(0.71, 1);
    case "primary":                 return shade(0.74, 1);
    case "primaryContainer":        return shade(0.81, 1);
    case "buttonDefault":           return shade(0.75, 1);
    case "textSurface":             return "#1b1424";
    case "textSurfaceVariant":
    case "textSoft":                return "#2c2235";
    case "textShadow":              return "transparent";
    case "outline":                 return "#675873";
    case "outlineVariant":
    case "outlineFaint":
    case "insetEdge":
    case "insetBorder":
    case "divider":
    case "dividerStrong":           return shade(0.3, 0.26);
    case "error":
    case "danger":
    case "dangerHighlight":         return "#5a1126";
    case "errorOutline":            return withAlpha(Qt.lighter("#5a1126", 1), Qt.lighter(original, 1).a);
    case "errorContainer":          return Qt.hsla(0.97, 0.55, 0.88, 0.8);
    case "criticalContainer":       return Qt.hsla(0.97, 0.58, 0.84, 0.9);
    case "warning":                 return "#633b06";
    case "success":                 return "#1a4d32";
    case "badge":                   return "#e7a5b6";
    default:                        return original;
    }
}

function resolveColorValue(key, rawValue, accentState, wallpaperAccentOverride) {
    // Wallpaper mode owns the accent roles, even when a manifest pins them to literal colors.
    if (wallpaperAccentOverride) {
        function wallpaperTone(saturation, lightness) {
            return tone(accentState.hue, saturation * accentState.seed.hslSaturation, lightness);
        }
        var lift = Math.max(0, accentState.seed.hslLightness - 0.6) * 0.32;
        switch (key) {
        case "accent":           return wallpaperTone(0.70, 0.78 + lift);
        case "highlight":        return wallpaperTone(0.70, 0.74 + lift);
        case "primary":          return wallpaperTone(0.64, 0.34);
        case "primaryContainer": return wallpaperTone(0.40, 0.24);
        // Keep the filled face dark enough for light text even before hover/press darken it.
        case "buttonDefault":    return wallpaperTone(0.46, 0.28);
        }
    }

    if (rawValue === "accent")
        return accentState.seed;
    if (Array.isArray(rawValue)) {
        var alpha = rawValue.length > 3 ? rawValue[3] : 1;
        return Qt.rgba(rawValue[0], rawValue[1], rawValue[2], alpha);
    }
    if (rawValue !== null && typeof rawValue === "object" && rawValue.hslHue === undefined) {
        var hueOffset = rawValue.h || 0;
        var saturation = rawValue.s === undefined ? 0.5 : rawValue.s;
        var lightness = rawValue.l === undefined ? 0.5 : rawValue.l;
        return accentTone(accentState, hueOffset, saturation, lightness, rawValue.a);
    }
    return rawValue;
}

function paletteColor(themeSpec, key, fallbackValue, accentState, userAccentOverride) {
    var wallpaperAccentOverride = userAccentOverride === "wallpaper";
    var rawValue = specValue(themeSpec, "colors", key, fallbackValue);
    if (userAccentOverride === "")
        rawValue = specValue(themeSpec, "themeColors", key, rawValue);
    var colorValue = resolveColorValue(key, rawValue, accentState, wallpaperAccentOverride);
    if (!wallpaperAccentOverride)
        return colorValue;
    if (accentState.pastel)
        return pastelColor(key, colorValue, accentState.seed);

    var darkLightness = wallpaperSurfaceLightness(key);
    if (darkLightness < 0)
        return colorValue;

    // Keep the theme's text polarity and the opacity of each material.
    function foreground(token, fallback) {
        return Qt.lighter(resolveColorValue(token, specValue(themeSpec, "colors", token, fallback), accentState, wallpaperAccentOverride), 1);
    }
    var text = foreground("textSurface", "#ffffff");
    var lightSurface = relativeLuminance(text) <= 0.179;
    var endpoint = lightSurface ? 1 : 0;
    var seed = accentState.seed;
    // Retain some brightness from the wallpaper instead of using a fixed dark tint.
    var depth = darkLightness * clamp(0.12 + 2.65 * seed.hslLightness, 0.36, 1.62);
    var lightness = lightSurface ? 1 - depth : depth;
    var saturation = (lightSurface ? 0.62 : 0.80) * seed.hslSaturation;
    var surfaceTone = tone(accentState.hue, saturation, lightness);
    var neutral = Qt.rgba(endpoint, endpoint, endpoint, 1);
    var pairedText = [text, foreground("textSurfaceVariant", [1, 1, 1, 0.70])];

    var targets = pairedText.map(color => ({ color: color, limit: contrastRatio(color, neutral) }))
        .filter(target => target.limit >= 4.5);
    function fits(tint) {
        return targets.every(target => contrastRatio(target.color, tint) >= (target.limit >= 5 ? 5 : 4.5));
    }
    // Leave margin for gloss and grain without dimming text or shifting status hues.
    if (!fits(surfaceTone)) {
        var low = 0;
        var high = 1;
        for (var step = 0; step < 8; step++) {
            var midpoint = (low + high) / 2;
            if (fits(tone(accentState.hue, saturation, endpoint + (lightness - endpoint) * midpoint)))
                low = midpoint;
            else
                high = midpoint;
        }
        surfaceTone = tone(accentState.hue, saturation, endpoint + (lightness - endpoint) * low);
    }
    return withAlpha(surfaceTone, Qt.lighter(colorValue, 1).a);
}
