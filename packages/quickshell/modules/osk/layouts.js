.pragma library

// Key layout data for the on-screen keyboard (GNOME Shell-style, US English).
//
// Schema
//   A key is either:
//   - a one-character string: a character key. On the letters page the shifted
//     form is text.toUpperCase().
//   - an object:
//       { type: "char", text: "'", shifted: "\"", width: 1 }   (shifted defaults to text)
//       { type: "backspace" | "enter" | "shift" | "space" | "hide" | "tab" | "esc" |
//         "ctrl" | "alt" | "super" | "left" | "right" | "up" | "down" |
//         "home" | "end", width: N }
//       { type: "page", page: "letters" | "symbols" | "more", label: "?123", width: N }
//   width is in key units (default 1). Every row of a page sums to 11 units.
//
// Exports: pages (letters / symbols / more, 4 rows each), extraRow, alts.

// The bottom row, shared by every page so Ctrl, Super and Alt are always in
// reach: page(1.25) + ctrl(1) + super(1) + alt(1) + space(3.5) + comma(1) +
// period(1) + hide(1.25) = 11.
function bottomRow(pageKey, comma, period) {
    return [pageKey,
        { type: "ctrl", width: 1 },
        { type: "super", width: 1 },
        { type: "alt", width: 1 },
        { type: "space", width: 3.5 },
        comma,
        period,
        { type: "hide", width: 1.25 }];
}

var pages = {
    letters: [
        // 10 + backspace(1) = 11
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p",
            { type: "backspace", width: 1 }],
        // 9 + "'"(1) + enter(1) = 11
        ["a", "s", "d", "f", "g", "h", "j", "k", "l",
            { type: "char", text: "'", shifted: "\"", width: 1 },
            { type: "enter", width: 1 }],
        // shift(1.5) + 7 + "-"(1) + shift(1.5) = 11
        [{ type: "shift", width: 1.5 },
            "z", "x", "c", "v", "b", "n", "m",
            { type: "char", text: "-", shifted: "_", width: 1 },
            { type: "shift", width: 1.5 }],
        bottomRow({ type: "page", page: "symbols", label: "?123", width: 1.25 },
            { type: "char", text: ",", shifted: "!", width: 1 },
            { type: "char", text: ".", shifted: "?", width: 1 })
    ],

    symbols: [
        // 10 + backspace(1) = 11
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0",
            { type: "backspace", width: 1 }],
        // 10 + enter(1) = 11
        ["@", "#", "$", "%", "&", "-", "_", "+", "(", ")",
            { type: "enter", width: 1 }],
        // =\<(1.5) + 7 + "/"(1) + =\<(1.5) = 11
        [{ type: "page", page: "more", label: "=\\<", width: 1.5 },
            ",", "\"", "'", ":", ";", "!", "?",
            "/",
            { type: "page", page: "more", label: "=\\<", width: 1.5 }],
        bottomRow({ type: "page", page: "letters", label: "ABC", width: 1.25 }, ",", ".")
    ],

    more: [
        // 10 + backspace(1) = 11
        ["~", "`", "|", "•", "√", "π", "÷", "×", "¶", "∆",
            { type: "backspace", width: 1 }],
        // 10 + enter(1) = 11
        ["£", "¢", "€", "¥", "^", "°", "=", "{", "}", "\\",
            { type: "enter", width: 1 }],
        // ?123(1.5) + 8 + ?123(1.5) = 11
        [{ type: "page", page: "symbols", label: "?123", width: 1.5 },
            "©", "®", "™", "℅", "[", "]", "<", ">",
            { type: "page", page: "symbols", label: "?123", width: 1.5 }],
        bottomRow({ type: "page", page: "letters", label: "ABC", width: 1.25 }, ",", ".")
    ]
};

// Optional terminal row: 8 special keys + 3 chars, each width 1 = 11.
var extraRow = [
    { type: "esc", width: 1 },
    { type: "tab", width: 1 },
    { type: "home", width: 1 },
    { type: "end", width: 1 },
    { type: "left", width: 1 },
    { type: "down", width: 1 },
    { type: "up", width: 1 },
    { type: "right", width: 1 },
    "|",
    "/",
    "~"
];

// Long-press alternatives, keyed by lowercase base character.
// Values are lowercase; the UI uppercases them when shift is active.
var alts = {
    "a": ["à", "á", "â", "ä", "æ", "ã", "å", "ā"],
    "e": ["è", "é", "ê", "ë", "ē", "ė", "ę"],
    "i": ["ì", "í", "î", "ï", "ī", "į"],
    "o": ["ò", "ó", "ô", "ö", "õ", "ø", "œ", "ō"],
    "u": ["ù", "ú", "û", "ü", "ū", "ů"],
    "y": ["ý", "ÿ"],
    "c": ["ç", "ć", "č"],
    "n": ["ñ", "ń", "ň"],
    "s": ["ß", "ś", "š"],
    "z": ["ź", "ż", "ž"],
    "l": ["ł"],
    "g": ["ğ"],
    "'": ["\"", "‘", "’", "“", "”"],
    "-": ["–", "—", "·", "_"],
    ".": ["…", "?", "!", ":", ";"],
    ",": [";", ":", "!", "?"],
    "?": ["¿"],
    "!": ["¡"],
    "$": ["€", "£", "¥", "¢"],
    "0": ["°"]
};
