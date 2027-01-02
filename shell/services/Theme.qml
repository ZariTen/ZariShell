pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Design tokens and component looks for the shell and the greeter.
//
// A theme is a folder: theme.json (tokens) plus optional components/<Name>.qml
// files that replace the look of a generic component (Backdrop, Button,
// Divider, Field, Fill, Frame, Highlight, Slider, Surface, Switch) or add an
// optional effect (Glow). theme.json lists those names in "components".
//
// Active theme: the folder at <XDG_CONFIG_HOME>/zarishell/current (a symlink
// updated by the theme picker or `quickshell -c shell ipc call theme ...`),
// else the packaged themes/<$ZARISHELL_THEME or "modern"> next to this file.
// Missing tokens fall back to the neutral defaults below.
//
// theme.json colors accept "#rrggbb" / "#aarrggbb", [r, g, b, a] (0..1),
// "accent" (the accent seed) or { "h", "s", "l", "a" }: a tone whose hue is
// offset by h from the accent hue, and whose saturation and lightness follow
// the accent setting (see ColorPalette.js). "accent" is "wallpaper" (hue
// sampled from the current wallpaper) or a color. Every token is listed in
// docs/THEMES.md.
//
// A theme sets colors, corner radii, motion and component looks.
// Font preferences, sizes, spacing and bar layout come from user settings.
// Shell code only ever reads Theme.*.
Singleton {
    id: root

    // -- Active theme identity and discovered themes ------------------------
    property var themes: []

    readonly property string dir: registry.activeTheme.dir
    readonly property var spec: registry.activeTheme.spec
    readonly property string currentId: registry.activeTheme.id
    readonly property string name: typeof spec.name === "string" && spec.name !== "" ? spec.name : currentId

    // -- Colors (neutral defaults: flat translucent slate, white text) ------
    readonly property color surface: color("surface", "#24282e")              // desktop behind the wallpaper
    readonly property color themeBar: color("bar", [0.21, 0.23, 0.26, 0.92])
    readonly property color themePanel: color("panel", [0.24, 0.26, 0.30, 0.96])
    readonly property color bar: withAlpha(themeBar, Settings.get("barOpacity", themeBar.a))         // taskbar
    readonly property color panel: withAlpha(themePanel, Settings.get("panelOpacity", themePanel.a)) // panels, dialogs, toasts
    readonly property color panelError: color("panelError", [0.55, 0.16, 0.13, 0.94])
    readonly property color accent: color("accent", "accent")                 // accent icons and text
    readonly property color highlight: color("highlight", "accent")           // hover / selection / active fill
    readonly property color primary: color("primary", "accent")
    readonly property color primaryIndicator: accentState.wallpaperOverride || lightSurfaces ? accent : primary
    readonly property color textPrimary: {
        var preferred = color("textPrimary", "#ffffff");
        return accentState.userOverride !== "" ? readableText(primary, preferred, textSurface) : preferred;
    }
    readonly property color primaryContainer: color("primaryContainer", { "h": 0, "s": 0.4, "l": 0.38, "a": 0.9 })
    readonly property color textPrimaryContainer: {
        var preferred = color("textPrimaryContainer", "#ffffff");
        return accentState.wallpaperOverride ? readableText(primaryContainer, preferred, textSurface) : preferred;
    }
    readonly property color surfaceContainer: color("surfaceContainer", [1, 1, 1, 0.08])
    readonly property color surfaceContainerHigh: color("surfaceContainerHigh", [1, 1, 1, 0.14])
    readonly property color surfaceContainerHighest: color("surfaceContainerHighest", [1, 1, 1, 0.12])
    readonly property color inset: color("inset", [0, 0, 0, 0.22])             // recessed wells (tracks, fields)
    readonly property color insetBorder: color("insetBorder", [0, 0, 0, 0.30])
    readonly property color border: color("border", [0, 0, 0, 0.35])           // outer 1px edge
    readonly property color borderLight: color("borderLight", [1, 1, 1, 0.10]) // inner / subtle edge
    readonly property color textSurface: color("textSurface", "#ffffff")
    readonly property bool lightSurfaces: relativeLuminance(textSurface) <= 0.179
    readonly property color textSurfaceVariant: color("textSurfaceVariant", [1, 1, 1, 0.70])
    readonly property color outline: color("outline", [1, 1, 1, 0.45])
    readonly property color outlineVariant: color("outlineVariant", [1, 1, 1, 0.16])
    readonly property color scrim: color("scrim", [0, 0, 0, 0.35])              // dim behind popups
    readonly property color scrimStrong: color("scrimStrong", [0, 0, 0, 0.6])   // dim behind modal dialogs
    readonly property color backdrop: color("backdrop", "#000000")             // behind the lock / login backdrop
    readonly property color divider: color("divider", [1, 1, 1, 0.12])
    readonly property color dividerStrong: color("dividerStrong", [1, 1, 1, 0.22])
    readonly property color outlineFaint: color("outlineFaint", [1, 1, 1, 0.08]) // list cards, inner well edge
    readonly property color insetEdge: color("insetEdge", [1, 1, 1, 0.10])     // edge of framed bar trays
    readonly property color buttonDefault: color("buttonDefault", { "h": 0, "s": 0.4, "l": 0.38, "a": 0.63 }) // default dialog button
    readonly property color textButtonDefault: accentState.wallpaperOverride
        ? readableText(buttonDefault, color("textButtonDefault", textSurface), textPrimary)
        : color("textButtonDefault", readableText(buttonDefault, textSurface, textPrimary))
    readonly property color badge: color("badge", "#d9463a")                   // unread count badge
    readonly property color textSoft: color("textSoft", [1, 1, 1, 0.85])       // secondary display text
    readonly property color textShadow: color("textShadow", "transparent")     // shadow under body text
    readonly property color error: color("error", "#ff6b5e")
    readonly property color textBarError: accentState.wallpaperOverride
        ? ColorPalette.readableStatusText(error, Qt.tint(surface, bar))
        : error
    readonly property color textPanelError: accentState.wallpaperOverride
        ? ColorPalette.readableStatusText(error, Qt.tint(Qt.tint(surface, panel), surfaceContainerHighest))
        : error
    readonly property color success: color("success", "#7fd45a")
    readonly property color warning: color("warning", "#f2c94c")
    readonly property color errorContainer: color("errorContainer", withAlpha(error, 0.22))
    readonly property color errorOutline: color("errorOutline", withAlpha(error, 0.6))
    readonly property color criticalContainer: color("criticalContainer", withAlpha(error, 0.3)) // critical notification card
    readonly property color danger: color("danger", error)                     // destructive action icon
    readonly property color dangerHighlight: color("dangerHighlight", error)   // destructive action hover

    // -- Accent / wallpaper state -------------------------------------------
    readonly property bool wallpaperAccentOverride: accentState.wallpaperOverride
    readonly property bool wallpaperPastel: accentState.active.pastel
    readonly property string accentMode: accentState.active.mode
    readonly property color accentSeed: accentState.active.seed
    readonly property real hue: accentState.active.hue
    readonly property color wallpaperColor: Wallpaper.path !== "" && quantizer.colors.length > 0 ? quantizer.colors[0] : "#808080"
    readonly property real sampledWallpaperHue: wallpaperColor.hslHue

    // -- User scale factors (settings.json; 1 = the defaults below) ---------
    readonly property real uiScale: clamp(Settings.get("scale", 1), 0.5, 2)
    readonly property real radiusScale: clamp(Settings.get("radius", 1), 0, 3)
    readonly property real spacingScale: clamp(Settings.get("spacing", 1), 0.25, 3)
    readonly property int defaultFontSize: 13
    readonly property real fontScale: clamp(Settings.get("fontSize", defaultFontSize) / defaultFontSize, 0.5, 3)
    readonly property real iconScale: clamp(Settings.get("iconSize", 16) / 16, 0.5, 3)
    readonly property real widthScale: clamp(Settings.get("panelWidth", 1), 0.5, 2)
    readonly property real dimLevel: clamp(Settings.get("dim", 0.5), 0.05, 1)
    readonly property real speed: clamp(Settings.get("animationSpeed", 1), 0.1, 5)
    readonly property bool reduceMotion: Settings.get("reduceMotion", false)

    // -- Shape (theme) --------------------------------------------------------
    readonly property int radiusSmall: radiusMetric("radiusSmall", 3)
    readonly property int radius: radiusMetric("radius", 5)
    readonly property int radiusLarge: radiusMetric("radiusLarge", 8)
    readonly property int radiusFull: metric("radiusFull", 999)
    readonly property int radiusFrame: radiusMetric("radiusFrame", 10)   // matted picture frames (avatars)
    // Floating bar and bar pills: at least radiusLarge (edge bars are square).
    readonly property int barRadius: Math.max(radiusMetric("barRadius", 0), radiusLarge)

    // -- Spacing and bar layout (settings, the same in every theme) ---------
    readonly property int spacingXs: spacing(4)
    readonly property int spacingS: spacing(8)
    readonly property int spacingM: spacing(12)
    readonly property int spacingL: spacing(16)
    readonly property int spacingXl: spacing(24)
    readonly property int gap: spacing(8)                                // screen edge / bar to panels
    readonly property int defaultBarHeight: 34
    readonly property int barHeight: px(clamp(Settings.get("barHeight", defaultBarHeight), 24, 96))
    readonly property int barItemHeight: Math.max(px(20), Math.min(px(30), barHeight - px(8)))
    readonly property int barTrayHeight: Math.max(px(20), Math.min(px(32), barHeight - px(6)))
    readonly property int barTrayItemHeight: Math.max(px(18), Math.min(px(26), barTrayHeight - px(4)))
    readonly property int barIconSize: Math.min(iconPx(16), Math.max(iconPx(12), barTrayItemHeight - px(8)))
    readonly property string barPosition: ["top", "bottom", "left", "right"].indexOf(Settings.get("barPosition", "")) >= 0 ? Settings.get("barPosition", "") : "top"
    readonly property bool barVertical: barPosition === "left" || barPosition === "right"
    readonly property string barStyle: Settings.get("barStyle", "full") === "pills" ? "pills" : "full"
    readonly property string workspaceStyle: ["dots", "numbers", "pills", "diamonds", "boxes"].indexOf(Settings.get("workspaceStyle", "")) >= 0 ? Settings.get("workspaceStyle", "") : "dots"
    readonly property bool workspaceBoxes: workspaceStyle === "boxes"
    readonly property bool workspaceBoxNumbers: Settings.get("workspaceBoxNumbers", false)
    readonly property bool barPills: barStyle === "pills"
    readonly property bool barFloating: Settings.get("barFloating", false)
    readonly property int barMargin: barFloating ? px(clamp(Settings.get("barGap", 8), 0, 32)) : 0
    readonly property int barSpace: barHeight + barMargin                // screen edge thickness the bar reserves
    readonly property int barInsetTop: barPosition === "top" ? barSpace : 0
    readonly property int barInsetBottom: barPosition === "bottom" ? barSpace : 0
    readonly property int barInsetLeft: barPosition === "left" ? barSpace : 0
    readonly property int barInsetRight: barPosition === "right" ? barSpace : 0
    readonly property int shadowRoom: px(12)                             // bar window room for a look's shadow (input-masked)
    readonly property int avatarSize: px(clamp(Settings.get("avatarSize", 112), 48, 256)) // lock screen avatar

    // -- Typography ----------------------------------------------------------
    readonly property string defaultFont: "Noto Sans"
    readonly property string font: {
        var family = Settings.get("font", "");
        return typeof family === "string" && family !== "" ? family : defaultFont;
    }
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"
    readonly property int fontSmall: fontPx(11)
    readonly property int fontBody: fontPx(defaultFontSize)
    readonly property int fontTitle: fontPx(15)
    readonly property int fontHeadline: fontPx(22)
    readonly property int fontLarge: fontPx(34)                         // calendar clock
    readonly property int fontDisplay: fontPx(112)                      // lock / login clock
    readonly property int fontDisplayWeight: Font.Light

    // -- Motion (M3 emphasized / standard) ----------------------------------
    readonly property int durShort: dur(motion("durShort", 150))
    readonly property int durMedium: dur(motion("durMedium", 280))
    readonly property int durLong: dur(motion("durLong", 420))
    readonly property var emphasized: motion("emphasized", [0.05, 0, 0.133, 0.06, 0.166, 0.4, 0.208, 0.82, 0.25, 1, 1, 1])
    readonly property var standard: motion("standard", [0.2, 0, 0, 1, 1, 1])

    // -- Public API helpers -------------------------------------------------
    // URL of the look for a generic component: the theme's override when the
    // theme lists it, else the neutral one in base/.
    function component(componentName) {
        var snapshot = registry.activeTheme;
        if (themeProvides(componentName))
            return fileUrl(snapshot.dir + "/components/" + componentName + ".qml") + "?r=" + snapshot.revision;
        return fileUrl(Quickshell.shellDir + "/base/" + componentName + ".qml");
    }

    // Optional layer effect a theme may provide (e.g. "Glow"); null when the
    // theme has none, so `layer.enabled: Theme.effect(..) !== null` is a no-op.
    // Cached per (effectName, url) so Buttons share one QQmlComponent instance.
    function effect(effectName) {
        if (!themeProvides(effectName))
            return null;
        var url = component(effectName);
        var cached = registry.effectCache[effectName];
        if (cached && cached.url === url)
            return cached.component;
        var created = Qt.createComponent(url);
        registry.effectCache[effectName] = { url: url, component: created };
        if (cached && cached.component) {
            var stale = cached.component;
            Qt.callLater(() => stale.destroy());
        }
        return created;
    }

    // Whether the active theme ships its own look for a component or effect.
    function themeProvides(componentName) {
        var componentNames = registry.activeTheme.spec.components;
        return Array.isArray(componentNames) && componentNames.indexOf(componentName) >= 0;
    }

    // State color for a Slider `tone` ("critical", "warning", "muted"); any
    // other tone gets the look's own fallbackColor.
    function toneColor(tone, fallbackColor) {
        if (tone === "critical")
            return error;
        if (tone === "warning")
            return warning;
        return tone === "muted" ? outline : fallbackColor;
    }

    // Theme color by name (also for theme-specific extras used by a theme's
    // own components), with a fallback.
    function color(key, fallbackValue) {
        return ColorPalette.paletteColor(spec, key, fallbackValue, accentState.active, accentState.userOverride);
    }

    // Resolve a color token from an arbitrary theme.json object (used by the
    // theme picker to preview inactive themes), with the same accent the
    // theme would get if it were active.
    function specColor(themeSpec, key, fallbackValue) {
        var state = ColorPalette.resolveAccent(
            ColorPalette.specAccent(themeSpec),
            themeSpec && themeSpec.accent === "wallpaper",
            accentState.userOverride,
            wallpaperColor,
            accentState.wallpaperHue
        );
        var resolved = ColorPalette.paletteColor(themeSpec, key, fallbackValue, state, accentState.userOverride);
        return typeof resolved === "string" ? Qt.lighter(resolved, 1) : resolved;
    }

    function clamp(value, minValue, maxValue) {
        return ColorPalette.clamp(value, minValue, maxValue);
    }

    function withAlpha(colorValue, alphaValue) {
        return ColorPalette.withAlpha(colorValue, alphaValue);
    }

    function specValue(themeSpec, sectionName, key, fallbackValue) {
        return ColorPalette.specValue(themeSpec, sectionName, key, fallbackValue);
    }

    function readableText(fill, preferred, alternate) {
        return ColorPalette.readableText(surface, panel, fill, preferred, alternate);
    }

    function readableStatusText(foreground, background) {
        return ColorPalette.readableStatusText(foreground, background);
    }

    function relativeLuminance(value) {
        return ColorPalette.relativeLuminance(value);
    }

    // Layout size (px at scale 1) at the current UI scale.
    function px(pixels) {
        return Math.round(pixels * uiScale);
    }

    // Icon glyph size: UI scale and the icon size setting.
    function iconPx(pixels) {
        return Math.round(pixels * uiScale * iconScale);
    }

    // Literal text size: UI scale and the font size setting.
    function fontPx(pixels) {
        return Math.round(pixels * uiScale * fontScale);
    }

    // Panel / card width: UI scale and the panel width setting.
    function widthPx(pixels) {
        return Math.round(pixels * uiScale * widthScale);
    }

    // Opacity of a disabled / hint element (baseOpacity = its value at the
    // default dim level 0.5).
    function dim(baseOpacity) {
        return clamp(baseOpacity * dimLevel / 0.5, 0, 1);
    }

    // Transition duration (ms): animation speed, 0 with reduce motion.
    function dur(milliseconds) {
        return reduceMotion ? 0 : Math.round(milliseconds / speed);
    }

    // Nerd Font Material Design glyphs.
    function icon(codepoint) {
        return String.fromCodePoint(codepoint);
    }

    function fileUrl(filePath) {
        return filePath === "" ? "" : "file://" + encodeURIComponent(filePath).replace(/%2F/g, "/");
    }

    function setTheme(nameOrPath) {
        return registry.setTheme(nameOrPath);
    }

    function stepTheme(stepDelta) {
        return registry.stepTheme(stepDelta);
    }

    function reload() {
        return registry.reload();
    }

    function scan() {
        registry.scan();
    }

    // -- Internal token helpers ---------------------------------------------
    function metric(key, fallbackValue) {
        var rawValue = ColorPalette.specValue(spec, "metrics", key);
        return typeof rawValue === "number" ? rawValue : fallbackValue;
    }

    function motion(key, fallbackValue) {
        return ColorPalette.specValue(spec, "motion", key, fallbackValue);
    }

    function radiusMetric(key, fallbackValue) {
        return Math.round(metric(key, fallbackValue) * uiScale * radiusScale);
    }

    function spacing(pixels) {
        return Math.round(pixels * uiScale * spacingScale);
    }

    // -- Internal accent derivation -----------------------------------------
    QtObject {
        id: accentState
        readonly property string userOverride: Settings.get("accent", "")
        readonly property bool wallpaperOverride: userOverride === "wallpaper"
        readonly property real wallpaperHue: Math.max(0, root.sampledWallpaperHue)
        readonly property var active: ColorPalette.resolveAccent(
            ColorPalette.specAccent(root.spec),
            root.spec.accent === "wallpaper",
            userOverride,
            root.wallpaperColor,
            wallpaperHue
        )
    }

    // -- Internal theme discovery and active-theme registry -----------------
    QtObject {
        id: registry

        readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/zarishell"
        readonly property string userThemeLink: configDir + "/current"
        readonly property string userThemesDir: configDir + "/themes"
        readonly property string packagedThemesDir: Quickshell.shellDir + "/themes"
        readonly property string defaultThemeName: "modern"
        readonly property string packagedThemeOverride: Quickshell.env("ZARISHELL_THEME")
        readonly property string packagedThemeName: !packagedThemeOverride || packagedThemeOverride === "base" ? defaultThemeName : packagedThemeOverride
        readonly property string packagedThemePath: packagedThemesDir + "/" + packagedThemeName
        readonly property string themesScriptPath: Quickshell.shellDir + "/scripts/themes.sh"

        // Atomic active-theme snapshot { id, source, dir, spec, revision } so
        // component() never observes a mismatched (dir, spec.components) pair.
        property var loadedThemeState: null
        property var effectCache: ({})
        property bool isReloadingFile: false
        property string pendingSymlinkTarget: ""

        readonly property var initialUserSpec: {
            var parsed = parseThemeJson(activeThemeFile.text(), activeThemeFile.path);
            return isRetiredThemeSpec(parsed) ? null : parsed;
        }
        readonly property var initialPackagedSpec: parseThemeJson(packagedThemeFile.text(), packagedThemeFile.path)
        readonly property var fallbackThemeState: ({
            id: initialUserSpec !== null ? "current" : packagedThemeName,
            source: initialUserSpec !== null ? "user" : "packaged",
            dir: initialUserSpec !== null ? userThemeLink : packagedThemePath,
            spec: (initialUserSpec !== null ? initialUserSpec : initialPackagedSpec) || ({}),
            revision: 0
        })
        readonly property var activeTheme: loadedThemeState !== null ? loadedThemeState : fallbackThemeState

        function parseThemeJson(jsonText, filePath) {
            if (!jsonText || jsonText.trim() === "")
                return null;
            try {
                var parsed = JSON.parse(jsonText);
                if (parsed !== null && typeof parsed === "object" && !Array.isArray(parsed))
                    return parsed;
                return null;
            } catch (parseError) {
                console.warn("Theme: invalid JSON in " + filePath + ": " + parseError);
                return null;
            }
        }

        function directoryName(dirPath) {
            var cleanPath = dirPath.replace(/\/+$/, "");
            var slashIndex = cleanPath.lastIndexOf("/");
            return slashIndex >= 0 ? cleanPath.slice(slashIndex + 1) : cleanPath;
        }

        function classifyThemePath(dirPath) {
            if (dirPath.indexOf(userThemesDir + "/") === 0)
                return "user";
            if (dirPath.indexOf(packagedThemesDir + "/") === 0)
                return "packaged";
            return "custom";
        }

        function isRetiredPackagedTheme(dirPath) {
            // An old Nix generation can keep the removed theme's manifest alive.
            return /^\/nix\/store\/[a-z0-9]{32}-zarishell-(shell|greeter)\/themes\/base\/?$/.test(dirPath);
        }

        function isRetiredThemeSpec(parsedSpec) {
            // FileView follows symlinks without exposing their resolved path.
            // Recognize the unmodified bundled manifest, not just the name Base.
            return parsedSpec !== null && parsedSpec.name === "Base"
                && parsedSpec.description === "Flat, neutral slate" && Object.keys(parsedSpec).length === 2;
        }

        function sortThemes(themeList) {
            themeList.sort(function(first, second) {
                if (first.id === defaultThemeName || second.id === defaultThemeName)
                    return Number(second.id === defaultThemeName) - Number(first.id === defaultThemeName);
                if (first.id < second.id)
                    return -1;
                return first.id > second.id ? 1 : 0;
            });
            return themeList;
        }

        function createThemeEntry(themeId, themePath, realPath, sourceType, parsedSpec) {
            var displayName = typeof parsedSpec.name === "string" && parsedSpec.name !== "" ? parsedSpec.name : themeId;
            var description = typeof parsedSpec.description === "string" ? parsedSpec.description : "";
            return {
                id: themeId,
                name: displayName,
                description: description,
                source: sourceType,
                path: themePath,
                realPath: realPath,
                spec: parsedSpec
            };
        }

        function watchThemeFile(jsonPath) {
            isReloadingFile = true;
            if (activeThemeFile.path !== jsonPath)
                activeThemeFile.path = jsonPath;
            else
                activeThemeFile.reload();
            activeThemeFile.waitForJob();
            isReloadingFile = false;
        }

        function loadThemeDirectory(targetDir, themeId, sourceType, incrementRevision) {
            if (isRetiredPackagedTheme(targetDir))
                return false;
            var jsonPath = targetDir + "/theme.json";
            var previousSnapshot = activeTheme;
            var previousJsonPath = activeThemeFile.path;
            watchThemeFile(jsonPath);

            var parsedSpec = parseThemeJson(activeThemeFile.text(), jsonPath);
            if (parsedSpec === null || isRetiredThemeSpec(parsedSpec)) {
                if (previousJsonPath !== jsonPath)
                    watchThemeFile(previousJsonPath);
                return false;
            }

            var nextRevision = previousSnapshot.revision + (incrementRevision ? 1 : 0);
            loadedThemeState = {
                id: themeId,
                source: sourceType,
                dir: targetDir,
                spec: parsedSpec,
                revision: nextRevision
            };

            var updatedThemes = root.themes.slice();
            var updatedExisting = false;
            for (var i = 0; i < updatedThemes.length; i++) {
                if (updatedThemes[i].id === themeId) {
                    var resolvedPath = updatedThemes[i].realPath || targetDir;
                    updatedThemes[i] = createThemeEntry(themeId, targetDir, resolvedPath, sourceType, parsedSpec);
                    updatedExisting = true;
                    break;
                }
            }
            if (!updatedExisting)
                updatedThemes.push(createThemeEntry(themeId, targetDir, targetDir, sourceType, parsedSpec));
            root.themes = sortThemes(updatedThemes);
            return true;
        }

        function writeThemeSymlink(targetDir) {
            pendingSymlinkTarget = targetDir;
            if (symlinkProcess.running)
                symlinkProcess.running = false;
            symlinkProcess.running = true;
        }

        function setTheme(nameOrPath) {
            var query = (nameOrPath || "").trim();
            if (query === "")
                return root.currentId;

            var candidates = [];
            for (var i = 0; i < root.themes.length; i++) {
                var knownTheme = root.themes[i];
                var queryLower = query.toLowerCase();
                if (knownTheme.id === query
                    || knownTheme.path === query
                    || knownTheme.realPath === query
                    || knownTheme.id.toLowerCase() === queryLower
                    || knownTheme.name.toLowerCase() === queryLower) {
                    candidates.push({ id: knownTheme.id, path: knownTheme.path, source: knownTheme.source });
                    break;
                }
            }

            if (query.indexOf("/") === 0 || query.indexOf("~/") === 0) {
                var expandedPath = query.indexOf("~/") === 0 ? (Quickshell.env("HOME") + query.slice(1)) : query;
                var cleanPath = expandedPath.replace(/\/+$/, "");
                candidates.push({ id: directoryName(cleanPath), path: cleanPath, source: classifyThemePath(cleanPath) });
            } else {
                candidates.push({ id: query, path: userThemesDir + "/" + query, source: "user" });
                candidates.push({ id: query, path: packagedThemesDir + "/" + query, source: "packaged" });
            }

            for (var j = 0; j < candidates.length; j++) {
                var candidate = candidates[j];
                if (loadThemeDirectory(candidate.path, candidate.id, candidate.source, true)) {
                    writeThemeSymlink(candidate.path);
                    return root.currentId;
                }
            }

            console.warn("Theme: unknown or invalid theme '" + query + "'");
            return root.currentId;
        }

        function stepTheme(stepDelta) {
            if (root.themes.length === 0)
                return root.currentId;
            var currentIndex = -1;
            for (var i = 0; i < root.themes.length; i++) {
                if (root.themes[i].id === root.currentId) {
                    currentIndex = i;
                    break;
                }
            }
            var nextIndex = currentIndex >= 0 ? (currentIndex + stepDelta + root.themes.length) % root.themes.length : 0;
            return setTheme(root.themes[nextIndex].id);
        }

        function reload() {
            loadThemeDirectory(activeTheme.dir, activeTheme.id, activeTheme.source, true);
            scan();
            return root.currentId;
        }

        function scan() {
            if (!scanProcess.running)
                scanProcess.running = true;
        }

        function resolveActiveThemeEntry(currentLinkPath, currentRealPath, themesById) {
            if (currentRealPath !== "") {
                for (var i = 0; i < root.themes.length; i++) {
                    var candidate = root.themes[i];
                    if (candidate.realPath === currentRealPath || candidate.path === currentRealPath || candidate.path === currentLinkPath)
                        return candidate;
                }
            }
            if (currentLinkPath !== "") {
                var linkId = directoryName(currentLinkPath);
                if (themesById[linkId])
                    return themesById[linkId];
            }
            if (themesById[packagedThemeName])
                return themesById[packagedThemeName];
            return root.themes.length > 0 ? root.themes[0] : null;
        }

        function applyScannedTheme(matchedTheme, currentLinkPath, currentRealPath) {
            var isFirstLoad = loadedThemeState === null;
            var previousSnapshot = activeTheme;
            var hasUserTheme = initialUserSpec !== null;
            var isSameTarget = false;

            if (isFirstLoad) {
                var matchesUserLink = hasUserTheme && (currentRealPath === matchedTheme.realPath || currentLinkPath === matchedTheme.path);
                var matchesPackagedDefault = !hasUserTheme && matchedTheme.path === packagedThemePath;
                isSameTarget = matchesUserLink || matchesPackagedDefault;
            } else {
                isSameTarget = previousSnapshot.dir === matchedTheme.path
                    && JSON.stringify(previousSnapshot.spec) === JSON.stringify(matchedTheme.spec);
            }

            loadedThemeState = {
                id: matchedTheme.id,
                source: matchedTheme.source,
                dir: matchedTheme.path,
                spec: matchedTheme.spec,
                revision: previousSnapshot.revision + (isSameTarget ? 0 : 1)
            };

            var targetJsonPath = matchedTheme.path + "/theme.json";
            if (activeThemeFile.path !== targetJsonPath)
                watchThemeFile(targetJsonPath);

            var needsSymlinkRepair = currentLinkPath !== ""
                && matchedTheme.path !== ""
                && (currentRealPath === "" || (matchedTheme.source === "packaged" && currentRealPath !== matchedTheme.realPath));
            if (needsSymlinkRepair)
                writeThemeSymlink(matchedTheme.path);
        }

        function ingestScanOutput(outputText) {
            var lines = outputText.split("\n");
            var currentLinkPath = "";
            var currentRealPath = "";
            var discoveredThemes = [];
            var themesById = {};
            var themesByRealPath = {};

            for (var i = 0; i < lines.length; i++) {
                var line = lines[i];
                if (line.indexOf("CURRENT\t") === 0) {
                    var currentParts = line.split("\t");
                    currentLinkPath = currentParts[1] || "";
                    currentRealPath = currentParts[2] || "";
                    continue;
                }
                if (line.indexOf("THEME\t") !== 0)
                    continue;

                var parts = line.split("\t");
                var themePath = parts[1] || "";
                var realPath = parts[2] || themePath;
                if (isRetiredPackagedTheme(realPath))
                    continue;
                var jsonText = parts.slice(3).join("\t");
                var parsedSpec = parseThemeJson(jsonText, themePath + "/theme.json");
                if (parsedSpec === null || isRetiredThemeSpec(parsedSpec))
                    continue;

                var themeId = directoryName(themePath);
                if (themesById[themeId] || themesByRealPath[realPath])
                    continue;

                var entry = createThemeEntry(themeId, themePath, realPath, classifyThemePath(themePath), parsedSpec);
                themesById[themeId] = entry;
                themesByRealPath[realPath] = entry;
                discoveredThemes.push(entry);
            }

            root.themes = sortThemes(discoveredThemes);
            if (symlinkProcess.running)
                return;

            var retiredSelection = isRetiredPackagedTheme(currentLinkPath) || isRetiredPackagedTheme(currentRealPath);
            var matchedTheme = resolveActiveThemeEntry(retiredSelection ? "" : currentLinkPath, retiredSelection ? "" : currentRealPath, themesById);
            if (matchedTheme !== null)
                applyScannedTheme(matchedTheme, currentLinkPath, retiredSelection ? "" : currentRealPath);
        }
    }

    // -- Lifecycle and background objects -----------------------------------
    Component.onCompleted: scan()

    ColorQuantizer {
        id: quantizer
        // Always sampled: the picker previews wallpaper themes even while
        // the active theme has a fixed accent.
        source: root.fileUrl(Wallpaper.path)
        // A single bucket averages the full image, so small vivid details can't win.
        depth: 0
        rescaleSize: 96
    }

    FileView {
        id: activeThemeFile
        path: registry.userThemeLink + "/theme.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: if (!registry.isReloadingFile) root.reload()
    }

    FileView {
        id: packagedThemeFile
        path: registry.packagedThemePath + "/theme.json"
        blockLoading: true
        printErrors: false
    }

    Process {
        id: symlinkProcess
        command: ["sh", registry.themesScriptPath, "link", registry.configDir, registry.pendingSymlinkTarget, registry.userThemeLink]
        onExited: root.scan()
    }

    Process {
        id: scanProcess
        command: ["sh", registry.themesScriptPath, "scan", registry.userThemeLink, registry.userThemesDir, registry.packagedThemesDir]
        stdout: StdioCollector {
            onStreamFinished: registry.ingestScanOutput(text)
        }
    }

    IpcHandler {
        target: "theme"

        function list(): string { return root.themes.map(themeEntry => themeEntry.id).join("\n"); }
        function current(): string { return root.currentId; }
        function set(name: string): string { return root.setTheme(name); }
        function next(): string { return root.stepTheme(1); }
        function prev(): string { return root.stepTheme(-1); }
        function reload(): string { return root.reload(); }
    }
}
