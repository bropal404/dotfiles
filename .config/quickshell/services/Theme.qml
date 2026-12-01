pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Material You tokens. Colours live in colors.json, written by matugen from the
// wallpaper; the file is watched so re-running matugen re-themes the shell live.
//   matugen image <wallpaper> -m dark --source-color-index 0
Singleton {
    id: theme

    property var c: ({})

    FileView {
        id: file
        path: Quickshell.shellDir + "/colors.json"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: {
            try { theme.c = JSON.parse(text()); } catch (e) { console.warn("Theme: bad colors.json", e); }
        }
    }
    Component.onCompleted: {
        try { c = JSON.parse(file.text()); } catch (e) {}
    }

    function col(name, fallback) { return c[name] ?? fallback; }

    // ── colour roles ──
    readonly property color primary:                 col("primary", "#ffb68d")
    readonly property color fgPrimary:               col("on_primary", "#532201")
    readonly property color primaryContainer:        col("primary_container", "#6f3813")
    readonly property color fgPrimaryContainer:      col("on_primary_container", "#ffdbc9")
    readonly property color secondary:               col("secondary", "#e5bfa9")
    readonly property color secondaryContainer:      col("secondary_container", "#5c4131")
    readonly property color fgSecondaryContainer:    col("on_secondary_container", "#ffdbc9")
    readonly property color tertiary:                col("tertiary", "#cdc991")
    readonly property color tertiaryContainer:       col("tertiary_container", "#4b4a1d")
    readonly property color fgTertiaryContainer:     col("on_tertiary_container", "#eae5ab")
    readonly property color error:                   col("error", "#ffb4ab")
    readonly property color fgError:                 col("on_error", "#690005")
    readonly property color errorContainer:          col("error_container", "#93000a")
    readonly property color fgErrorContainer:        col("on_error_container", "#ffdad6")
    readonly property color surface:                 col("surface", "#1a120d")
    readonly property color surfaceContainerLowest:  col("surface_container_lowest", "#140d08")
    readonly property color surfaceContainerLow:     col("surface_container_low", "#221a15")
    readonly property color surfaceContainer:        col("surface_container", "#271e19")
    readonly property color surfaceContainerHigh:    col("surface_container_high", "#322823")
    readonly property color surfaceContainerHighest: col("surface_container_highest", "#3d332d")
    readonly property color fgSurface:               col("on_surface", "#f0dfd7")
    readonly property color fgSurfaceVariant:        col("on_surface_variant", "#d7c2b8")
    readonly property color outline:                 col("outline", "#a08d84")
    readonly property color outlineVariant:          col("outline_variant", "#52443c")
    readonly property color inverseSurface:          col("inverse_surface", "#f0dfd7")
    readonly property color inverseOnSurface:        col("inverse_on_surface", "#382e29")
    readonly property color shadow:                  col("shadow", "#000000")
    // Dune extras
    readonly property color sky:                     col("sky", "#161924")      // night sky over Arrakis
    readonly property color flare:                   col("flare", "#fff4ec")    // the eclipse flare point
    readonly property color spice:                   primary
    readonly property color sand:                    fgSurface

    // Arrakeen palette: fixed, not from the wallpaper (override any of them in colors.json)
    readonly property color obsidian:  col("dune_obsidian", "#0E0C0A")   // drawer body
    readonly property color basalt:    col("dune_basalt", "#161310")     // recessed cards, pills
    readonly property color ridge:     col("dune_ridge", "#2B231D")      // hairlines, borders, unlit ticks
    readonly property color ochre:     col("dune_ochre", "#D98A3C")      // data accents, active state
    readonly property color sandstone: col("dune_sandstone", "#E6DCD2")  // numbers, headers
    readonly property color silt:      col("dune_silt", "#8A7D70")       // secondary labels
    readonly property color bronze:    col("dune_bronze", "#A67B5B")     // weekends
    readonly property color ibad:      col("dune_ibad", "#3B8EA5")       // rare: critical, pinned
    readonly property color crimson:   col("dune_crimson", "#C2452D")    // heat alarm
    readonly property string monoFont: "JetBrains Mono"                  // HUD tags

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t); }

    // ═══ BUREAU ═══  instrument roles mapped onto the Arrakeen palette (override with bureau_* keys in colors.json)
    // ground
    readonly property color night:     col("bureau_night", obsidian)      // panel body
    readonly property color slate:     col("bureau_slate", basalt)      // wells, recessed
    readonly property color graphite:  col("bureau_graphite", surfaceContainerHigh)   // raised keys
    readonly property color rule:      col("bureau_rule", ridge)       // hairlines
    // stone (text)
    readonly property color ivory:     col("bureau_ivory", sandstone)      // numerals, primary text
    readonly property color limestone: col("bureau_limestone", fgSurfaceVariant)  // secondary
    readonly property color dust:      col("bureau_dust", silt)       // tags, labels
    // signal
    readonly property color amber:     col("bureau_spice", ochre)      // needle, lit lamp
    readonly property color ember:     col("bureau_ember", secondary)
    // metal
    readonly property color brass:     col("bureau_bronze", bronze)
    readonly property color verdigris: col("bureau_verdigris", secondary)  // healthy / downlink
    // state (sparingly)
    readonly property color signal:   col("bureau_spice", ochre)       // info / selected / uplink
    readonly property color alarm:     col("bureau_alarm", crimson)      // critical

    // type: Michroma for display, Plex Mono for data, Lexend for prose, Fira Condensed for dense caps
    readonly property string fDisplay: "Michroma"
    readonly property string fData: "BlexMono Nerd Font"
    readonly property string fBody: "Lexend"
    readonly property string fCaps: "Fira Sans Condensed"
    readonly property int sDisplay: 26
    readonly property int sTitle: 12
    readonly property int sBody: 12
    readonly property int sData: 11
    readonly property int sTag: 9

    // geometry
    readonly property int chamfer: 7          // 45° corner cut on panels
    readonly property int chamferS: 4         // on keys
    readonly property int hair: 1

    // motion: shutter open, faster close, mechanical springs that actually stop (epsilon)
    readonly property int durShutter: motion ? 380 : 0
    readonly property int durClose: motion ? 200 : 0
    // Material 3 emphasized easing: arrive gently, leave quickly
    readonly property var easeDecel: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var easeMorph: [0.2, 0, 0, 1, 1, 1]
    readonly property var easeAccel: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property int stagger: motion ? 35 : 0
    readonly property real springK: 4.2
    readonly property real springDamp: 0.34

    // ── type / shape / motion ──  (Dune: thin, wide, tracked caps; near-square shapes; slow motion)
    readonly property string font: "Lexend"                 // body text
    readonly property string displayFont: "Michroma"        // ultra-wide titles / clock
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"
    readonly property real tracking: 2.2                    // letter spacing for caps labels
    readonly property real trackingWide: 6

    readonly property int barHeight: 36
    readonly property int gap: 8
    // square corners everywhere
    readonly property int radiusFull: 0
    readonly property int radiusPill: 0
    readonly property int radiusXL: 0
    readonly property int radiusL: 0
    readonly property int radiusM: 0
    readonly property int radiusS: 0

    // Motion runs on AC and on battery. Choosing Saver turns it off: every duration is 0,
    // panels open and change instantly, nothing animates, nothing loops.
    readonly property bool motion: PowerMode.override !== "saver"
    readonly property int durShort: motion ? 200 : 0
    readonly property int durMedium: motion ? 420 : 0
    readonly property int durLong: motion ? 700 : 0
    // long, settling ease-out (like sand coming to rest)
    readonly property var curve: [0.16, 1, 0.3, 1, 1, 1]
}
