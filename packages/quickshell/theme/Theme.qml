pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Design tokens. Every colour, size, radius, gap, border, shadow and animation
// in the shell comes from here, so appearance.* in Config.qml reaches
// everything.
//
//   Theme.color.text            colour roles (theme/Scheme.qml)
//   Theme.font.md               font sizes: xs sm md lg xl display
//   Theme.radius.lg             corner radii: xs sm md lg xl full
//   Theme.spacing.md            gaps: xs sm md lg xl
//   Theme.size.pill             component sizes (touch-safe targets)
//   Theme.border.width          hairline borders: width, color, strong
//   Theme.elevation.panel       shadow levels for Elevation {}: pill panel popup
//   Theme.anim.normal           durations: fast normal slow exit emphasized
//   Theme.anim.curves.standard  bezier curves for Anim { curve: ... }
Singleton {
    id: root

    readonly property AppearanceConfig cfg: Config.appearance

    // --- Colours ---
    // The active scheme (theme/schemes/<Name>.qml). appearance.scheme picks
    // it, unless the light/dark toggle (services/ThemeMode.qml) has set
    // schemeOverride.
    property Scheme color: fallback
    property string schemeOverride: ""
    readonly property string schemeName: schemeOverride !== "" ? schemeOverride : cfg.scheme

    onSchemeNameChanged: loadScheme()

    function loadScheme(): void {
        const name = schemeName;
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

    // Used when the configured scheme is missing or broken.
    Scheme {
        id: fallback
    }

    // A colour with a different alpha: Theme.alpha(Theme.color.text, 0.08).
    function alpha(c: color, a: real): color {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    // `over` laid on `base` at opacity `a`, as one opaque colour:
    // Theme.mix(Theme.color.card, Theme.color.primary, 0.12).
    function mix(base: color, over: color, a: real): color {
        return Qt.rgba(base.r + (over.r - base.r) * a, base.g + (over.g - base.g) * a, base.b + (over.b - base.b) * a, base.a + (over.a - base.a) * a);
    }

    // Opacities for hover / pressed overlays on interactive elements.
    readonly property real hoverOpacity: 0.08
    readonly property real pressOpacity: 0.12
    readonly property real focusOpacity: 0.10
    // Content of a disabled control.
    readonly property real disabledOpacity: 0.38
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
        readonly property int xs: Math.round(4 * root.cfg.roundingScale)
        readonly property int sm: Math.round(8 * root.cfg.roundingScale)
        readonly property int md: Math.round(14 * root.cfg.roundingScale)
        readonly property int lg: Math.round(18 * root.cfg.roundingScale)
        readonly property int xl: Math.round(24 * root.cfg.roundingScale)
        readonly property int full: 1000
    }

    // --- Borders ---
    // Every surface that sits on another (a panel on the desktop, a card in a
    // panel, a popup) gets a `width` hairline in `color`; `strong` marks
    // hovered or raised edges, and focus rings are `focus` wide in the accent.
    // The colours are translucent, so one value reads on every layer.
    readonly property BorderTokens border: BorderTokens {}

    component BorderTokens: QtObject {
        readonly property int width: root.cfg.borders ? 1 : 0
        readonly property int focus: 2
        readonly property color color: root.color.border
        readonly property color strong: root.color.borderStrong
    }

    // --- Elevation ---
    // Shadow levels for components/Elevation.qml. blur and offset in px.
    readonly property ElevationTokens elevation: ElevationTokens {}

    component ElevationTokens: QtObject {
        readonly property bool enabled: root.cfg.shadows
        // Light schemes need softer shadows than dark ones.
        readonly property real strength: root.color.dark ? 1.0 : 0.55

        readonly property ShadowLevel pill: ShadowLevel { blur: 14; offset: 3; opacity: 0.30 }
        readonly property ShadowLevel popup: ShadowLevel { blur: 24; offset: 5; opacity: 0.34 }
        readonly property ShadowLevel panel: ShadowLevel { blur: 36; offset: 8; opacity: 0.40 }
    }

    component ShadowLevel: QtObject {
        property real blur
        property real offset
        property real opacity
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
        readonly property int fast: scaled(150)       // colour, opacity, small state changes
        readonly property int normal: scaled(250)     // small movement: switches, list rows
        readonly property int slow: scaled(450)       // large movement: panels opening, the pill morph
        readonly property int exit: scaled(300)       // large movement leaving
        readonly property int emphasized: scaled(500) // springy entrances

        function scaled(ms: int): int {
            return enabled ? Math.round(ms / speed) : 0;
        }

        // Plain easing types, for animations that can't take a curve.
        readonly property int standard: Easing.OutCubic
        readonly property int accelerate: Easing.InCubic
        readonly property int pop: Easing.OutBack

        // Material 3 motion curves (Easing.BezierSpline control points).
        // Anim and ColorAnim take one: Anim { curve: Theme.anim.curves.emphasized }.
        readonly property CurveTokens curves: CurveTokens {}
    }

    component CurveTokens: QtObject {
        // Most movement: a quick start and a soft landing.
        readonly property list<real> standard: [0.2, 0, 0, 1, 1, 1]
        readonly property list<real> standardDecel: [0, 0, 0, 1, 1, 1]
        readonly property list<real> standardAccel: [0.3, 0, 1, 1, 1, 1]
        // Large surfaces (panels, the pill morph): a long, confident glide.
        readonly property list<real> emphasized: [0.05, 0, 0.133333, 0.06, 0.166667, 0.4, 0.208333, 0.82, 0.25, 1, 1, 1]
        readonly property list<real> emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
        readonly property list<real> emphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]
        // Small things that should feel springy (switch knobs, popping
        // badges): a slight overshoot.
        readonly property list<real> expressiveFast: [0.42, 1.67, 0.21, 0.9, 1, 1]
        readonly property list<real> expressive: [0.38, 1.21, 0.22, 1, 1, 1]
        // Colour and opacity.
        readonly property list<real> effects: [0.34, 0.8, 0.34, 1, 1, 1]
    }
}
