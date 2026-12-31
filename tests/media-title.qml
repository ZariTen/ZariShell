import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "TestHelpers.js" as T

ShellRoot {
    id: root

    Bar { id: bar }
    MediaPanel { id: mediaPanel; player: mockPlayer }

    QtObject {
        id: mockPlayer
        property bool isPlaying: false
        property string trackTitle: ""
        property string trackArtist: ""
        property string trackAlbum: ""
        property string trackArtUrl: ""
        property string identity: "Browser"
        property bool lengthSupported: false
        property real length: 0
        property real position: 0
        property bool volumeSupported: false
        property bool canControl: false
        property real volume: 1
        property bool canSeek: false
        property bool canGoNext: false
        property bool canGoPrevious: false
        property bool canTogglePlaying: false
        property bool shuffleSupported: false
        property bool shuffle: false
        property bool loopSupported: false
        property int loopState: MprisLoopState.None
    }

    QtObject {
        id: mockLock
        property bool busy: false
        property string errorText: ""
        signal failed
        function tryUnlock(secret) {}
    }

    Window {
        id: lockHost
        width: 1280
        height: 720
        visible: false
        LockSurface {
            id: lockSurface
            anchors.fill: parent
            lock: mockLock
        }
    }

    property var mediaButton: null
    property var mediaTitle: null
    property var lockMediaButton: null
    property var lockMediaTitle: null
    property int phase: 0
    property int attempts: 0

    function assertContained(label, expectTruncated) {
        T.check(mediaButton.visible, label + ": media button must be visible");
        T.check(mediaTitle.visible, label + ": media title must be visible");
        T.check(mediaTitle.textFormat === Text.PlainText, label + ": media title must use PlainText");
        T.check(mediaTitle.lineCount === 1, label + ": media title must stay single-line, got " + mediaTitle.lineCount);
        T.check(mediaTitle.height <= mediaButton.height, label + ": media title height must stay inside button");
        T.check(mediaTitle.width <= mediaButton.maxTitleWidth + 0.5, label + ": title width must respect maxTitleWidth");
        T.check(mediaTitle.paintedWidth <= mediaTitle.width + 1, label + ": painted text (" + mediaTitle.paintedWidth + ") escaped title width (" + mediaTitle.width + ")");
        T.check(mediaTitle.truncated === expectTruncated, label + ": expected truncated=" + expectTruncated + ", got " + mediaTitle.truncated);
        var maxButtonWidth = mediaButton.artSize + Theme.spacingS + mediaButton.maxTitleWidth + mediaButton.horizontalPadding * 2;
        T.check(mediaButton.width <= maxButtonWidth + 1, label + ": button width (" + mediaButton.width + ") exceeded max (" + maxButtonWidth + ")");
        var titlePos = mediaTitle.mapToItem(mediaButton, 0, 0);
        T.check(titlePos.x + mediaTitle.paintedWidth <= mediaButton.width - mediaButton.horizontalPadding + 1, label + ": painted text escaped right padding of button");
    }

    Timer {
        interval: 60
        running: true
        repeat: true
        onTriggered: {
            try {
                T.check(++attempts < 60, "Timed out in media title regression phase " + phase);

                if (phase === 0) {
                    // Unit checks on metadata text normalization.
                    T.check(ShellState.mediaText("a\n\nb\r\nc\td\u2028e\u2029f\u0085g") === "a b c d e f g", "mediaText must collapse all line breaks and whitespace");
                    T.check(ShellState.mediaText("\n  \t \n") === "", "whitespace-only mediaText must normalize to empty");
                    T.check(ShellState.mediaText(null) === "" && ShellState.mediaText(undefined) === "", "nullish mediaText must normalize to empty");
                    T.check(ShellState.mediaTitle({ trackTitle: "\n  \n", identity: "  Web\nPlayer  " }) === "Web Player", "whitespace-only trackTitle must fall back to identity");

                    var barWindow = bar.windows[0];
                    if (!barWindow)
                        return;
                    mediaButton = T.find(barWindow.contentItem, item => typeof item.maxTitleWidth === "number" && typeof item.titleText === "string");
                    T.check(mediaButton !== null, "Bar must mount BarMediaButton");
                    mediaTitle = T.find(mediaButton, item => item.textFormat === Text.PlainText && item.maximumLineCount === 1);
                    T.check(mediaTitle !== null, "BarMediaButton must expose its single-line PlainText title");

                    lockMediaButton = T.find(lockSurface, item => typeof item.maxTitleWidth === "number" && typeof item.titleText === "string");
                    T.check(lockMediaButton !== null, "LockSurface must mount its media button");
                    lockMediaTitle = T.find(lockMediaButton, item => item.textFormat === Text.PlainText && item.maximumLineCount === 1);
                    T.check(lockMediaTitle !== null, "LockSurface media button must expose its single-line PlainText title");
                    lockMediaButton.player = mockPlayer;

                    mediaButton.player = mockPlayer;
                    mockPlayer.trackTitle = "You can see enemies through walls & terrain and mark them for your teammates to see where they are going right now";
                    phase = 1;
                } else if (phase === 1) {
                    assertContained("gigantic single-line title", true);
                    mockPlayer.trackTitle = "Top line\n\nYou can see enemies through walls & terrain and mark them for your teammates to see where they are going\n\nBottom line";
                    phase = 2;
                } else if (phase === 2) {
                    assertContained("gigantic 5-line title", true);
                    T.check(mediaTitle.text.indexOf("\n") === -1, "multiline title must collapse newlines");
                    mockPlayer.trackTitle = "\n\nYou can see enemies\u2028through walls & terrain and mark them for your teammates to see where\n ";
                    phase = 3;
                } else if (phase === 3) {
                    assertContained("leading blank lines and U+2028", true);
                    T.check(mediaTitle.text.indexOf("You can see enemies through") === 0, "leading blank lines must be trimmed");
                    mockPlayer.trackTitle = "<h1>You can see enemies</h1><br><p>through walls & terrain and mark them for your teammates to see where</p>";
                    phase = 4;
                } else if (phase === 4) {
                    assertContained("HTML-like tags in title", true);
                    T.check(mediaTitle.text.indexOf("<h1>") === 0, "HTML tags must stay literal PlainText");
                    mockPlayer.trackTitle = "Short";
                    phase = 5;
                } else if (phase === 5) {
                    assertContained("short title after gigantic title", false);
                    T.check(mediaButton.width < 180, "button must shrink back for short titles, got " + mediaButton.width);
                    mockPlayer.trackTitle = "\n   \t\n";
                    mockPlayer.identity = "Firefox\nBrowser";
                    phase = 6;
                } else if (phase === 6) {
                    assertContained("whitespace-only title fallback", false);
                    T.check(mediaTitle.text === "Firefox Browser", "expected sanitized identity fallback, got: " + mediaTitle.text);
                    mockPlayer.trackTitle = "You can see enemies through walls & terrain and mark them for your teammates to see where they are going";
                    mediaButton.width = 160;
                    phase = 7;
                } else if (phase === 7) {
                    assertContained("narrow explicit button width", true);
                    T.check(mediaTitle.width <= 160 - mediaButton.horizontalPadding * 2 - mediaButton.artSize - Theme.spacingS + 1, "title must shrink when button width is constrained");

                    // Also verify MediaPanel metadata stays contained for multiline + HTML metadata.
                    mockPlayer.trackTitle = "\n\nYou can see enemies through walls & terrain and mark them for your teammates to see where they are going right now";
                    mockPlayer.trackArtist = "<b>Artist</b><br>Second line that is far too long for the media panel metadata column width";
                    mockPlayer.trackAlbum = "Album line 1\nAlbum line 2 that is far too long for the media panel metadata column width";
                    ShellState.panel = "media";
                    phase = 8;
                } else {
                    if (!mediaPanel.open || !mediaPanel.window || !mediaPanel.window.contentItem)
                        return;
                    var content = mediaPanel.window.contentItem;
                    var panelTitle = T.find(content, item => typeof item.text === "string" && item.text.indexOf("You can see enemies") === 0);
                    var panelArtist = T.find(content, item => typeof item.text === "string" && item.text.indexOf("<b>Artist</b>") === 0);
                    var panelAlbum = T.find(content, item => typeof item.text === "string" && item.text.indexOf("Album line 1") === 0);
                    if (!panelTitle || !panelArtist || !panelAlbum || panelTitle.width <= 0)
                        return;
                    T.check(panelTitle.textFormat === Text.PlainText && panelTitle.lineCount <= 2 && panelTitle.paintedWidth <= panelTitle.width + 1, "MediaPanel title must stay bounded as PlainText");
                    T.check(panelArtist.textFormat === Text.PlainText && panelArtist.lineCount === 1 && panelArtist.paintedWidth <= panelArtist.width + 1 && panelArtist.truncated, "MediaPanel artist must elide on one line");
                    T.check(panelAlbum.textFormat === Text.PlainText && panelAlbum.lineCount === 1 && panelAlbum.paintedWidth <= panelAlbum.width + 1 && panelAlbum.truncated, "MediaPanel album must elide on one line");
                    T.check(lockMediaButton.visible && lockMediaTitle.textFormat === Text.PlainText && lockMediaTitle.lineCount === 1, "LockSurface media title must stay single-line PlainText");
                    T.check(lockMediaButton.implicitWidth <= lockMediaButton.maxTitleWidth + Theme.iconPx(16) + Theme.spacingS + Theme.spacingM * 2 + 8, "LockSurface media button implicitWidth must be bounded");
                    ShellState.close();
                    console.log("PASS QML regression tests: media title normalization, elision, and containment");
                    Qt.quit();
                }
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
                Qt.exit(1);
            }
        }
    }
}
