pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Design tokens. Every colour, size, radius, gap and animation in the shell
// comes from here, so appearance.* in Config.qml reaches everything.
//
//   Theme.color.text            colour roles (theme/Scheme.qml)
//   Theme.font.md               font sizes: xs sm md lg xl display
//   Theme.radius.lg             corner radii: sm md lg xl full
//   Theme.spacing.md            gaps: xs sm md lg xl
//   Theme.size.pill             component sizes (touch-safe targets)
//   Theme.anim.normal           durations: fast normal slow
//   Theme.anim.standard         easing curves: standard accelerate emphasized
Singleton {
    id: root

    readonly property AppearanceConfig cfg: Config.appearance

    // --- Colours ---
    // The active scheme (theme/schemes/<Name>.qml), loaded from appearance.scheme.
    property Scheme color: fallback

    function loadScheme(): void {
        const name = cfg.scheme;
        const file = name.split(/[-_ ]/).map(p => p.charAt(0).toUpperCase() + p.slice(1)).join("");
        const component = Qt.createComponent(Quickshell.shellPath(`theme/schemes/${file}.qml`));
        if (component.status !== Component.Ready) {
            console.warn(`Theme: can't load scheme "${name}" (theme/schemes/${file}.qml): ${component.errorString()}`);
            color = fallback;
            return;
        }
        const previous = color;
        color = component.createObject(root);
        if (previous !== fallback)
            previous.destroy();
    }

    Component.onCompleted: loadScheme()

    Connections {
        target: root.cfg

        function onSchemeChanged(): void {
            root.loadScheme();
        }
    }

    // Used when the configured scheme is missing or broken.
    Scheme {
        id: fallback
    }

    // A colour with a different alpha: Theme.alpha(Theme.color.text, 0.08).
    function alpha(c: color, a: real): color {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    // Opacities for hover / pressed overlays on interactive elements.
    readonly property real hoverOpacity: 0.08
    readonly property real pressOpacity: 0.14
    readonly property real scrimOpacity: cfg.scrimOpacity

    // --- Typography ---
    readonly property FontTokens font: FontTokens {}

    component FontTokens: QtObject {
        readonly property string family: root.cfg.fontFamily
        readonly property string mono: root.cfg.monoFamily
        readonly property string icon: root.cfg.iconFamily

        readonly property int xs: Math.round(10 * root.cfg.fontScale)
        readonly property int sm: Math.round(12 * root.cfg.fontScale)
        readonly property int md: Math.round(14 * root.cfg.fontScale)
        readonly property int lg: Math.round(18 * root.cfg.fontScale)
        readonly property int xl: Math.round(28 * root.cfg.fontScale)
        readonly property int display: Math.round(56 * root.cfg.fontScale)
    }

    // --- Shape ---
    readonly property RadiusTokens radius: RadiusTokens {}

    component RadiusTokens: QtObject {
        readonly property int sm: Math.round(8 * root.cfg.roundingScale)
        readonly property int md: Math.round(14 * root.cfg.roundingScale)
        readonly property int lg: Math.round(18 * root.cfg.roundingScale)
        readonly property int xl: Math.round(24 * root.cfg.roundingScale)
        readonly property int full: 1000
    }

    // --- Spacing ---
    readonly property SpacingTokens spacing: SpacingTokens {}

    component SpacingTokens: QtObject {
        readonly property int xs: Math.round(4 * root.cfg.spacingScale)
        readonly property int sm: Math.round(8 * root.cfg.spacingScale)
        readonly property int md: Math.round(12 * root.cfg.spacingScale)
        readonly property int lg: Math.round(16 * root.cfg.spacingScale)
        readonly property int xl: Math.round(24 * root.cfg.spacingScale)
    }

    // --- Component sizes (all >= 40px so they work as touch targets) ---
    readonly property SizeTokens size: SizeTokens {}

    component SizeTokens: QtObject {
        readonly property int pill: 40          // height of an edge pill
        readonly property int button: 40        // icon buttons
        readonly property int row: 48           // list rows
        readonly property int icon: 18          // icon glyph size inside buttons
    }

    // --- Motion ---
    readonly property AnimTokens anim: AnimTokens {}

    component AnimTokens: QtObject {
        readonly property bool enabled: root.cfg.animations
        readonly property real speed: Math.max(0.1, root.cfg.animationSpeed)

        // Durations in ms; 0 when animations are off.
        readonly property int fast: scaled(150)
        readonly property int normal: scaled(250)
        readonly property int slow: scaled(400)

        function scaled(ms: int): int {
            return enabled ? Math.round(ms / speed) : 0;
        }

        // Easing curves by intent.
        readonly property int standard: Easing.OutCubic      // most movement and fades
        readonly property int accelerate: Easing.InCubic     // things leaving
        readonly property int emphasized: Easing.OutBack     // a little overshoot: "pop"
    }
}
