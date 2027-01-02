pragma Singleton
import QtQuick
import Quickshell
import qs

// Shared minute-precision clock and locale/settings-aware date/time formatting.
Singleton {
    id: root

    readonly property alias now: clock.date
    readonly property string timePattern: Settings.get("clockFormat", Quickshell.env("QS_GREETER_CLOCK_FORMAT") || "")
    readonly property string datePattern: Settings.get("dateFormat", Quickshell.env("QS_GREETER_DATE_FORMAT") || "")
    readonly property string longDatePattern: Settings.get("longDateFormat", Quickshell.env("QS_GREETER_LONG_DATE_FORMAT") || "")

    function time(value, locale) {
        var language = locale || Qt.locale();
        return language.toString(value, timePattern || language.timeFormat(Locale.ShortFormat));
    }

    function date(value, longForm, locale) {
        var language = locale || Qt.locale();
        var pattern = longForm ? longDatePattern : datePattern;
        return language.toString(value, pattern || language.dateFormat(longForm ? Locale.LongFormat : Locale.ShortFormat));
    }

    function timeParts(value, locale) {
        var formatted = time(value, locale).trim();
        var match = /^(\d{1,2})[:.](\d{2})(?:\s*(.+))?$/.exec(formatted);
        if (!match)
            return { primary: formatted, secondary: "", suffix: "" };
        return {
            primary: match[1],
            secondary: match[2],
            suffix: match[3] ? match[3].trim() : ""
        };
    }

    function compactDate(value, locale) {
        var language = locale || Qt.locale();
        var pattern = datePattern || language.dateFormat(Locale.ShortFormat);
        // Strip year tokens and their adjacent separator for narrow vertical bars.
        var stripped = pattern
            .replace(/(?:^|[\s./,-]+)y+(?:年|\s*년)|(?:^|[\s./,-]+)y+(?=$|[\s./,-]+)/g, "")
            .replace(/^[\s./,-]+|[\s./,-]+$/g, "")
            .trim();
        return language.toString(value, stripped || pattern);
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
