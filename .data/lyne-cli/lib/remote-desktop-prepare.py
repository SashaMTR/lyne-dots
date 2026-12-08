#!/usr/bin/env python3
"""Install the AZERTY key mapping into the downloaded noVNC tree.

noVNC normally forwards KeyboardEvent.key, which depends on the browser
layout. Remote wayvnc runs with the host layout, but a client/remote
mismatch still produces QWERTY output. With ?layout=fr this maps the
physical KeyboardEvent.code through a French AZERTY table instead, and
lets AltGr, Ctrl and Meta combinations fall through untouched.
"""
import os
import re
import sys

START = "// LYNE_FR_START"
END = "// LYNE_FR_END"
OLD = "// Lyne: physical AZERTY mapping"

BLOCK = r'''// LYNE_FR_START
// Lyne: physical AZERTY mapping, enabled by ?layout=fr
const LYNE_LAYOUT = new URLSearchParams(window.location.search).get("layout") || "";
// Android already maps the physical keyboard through its own layout (and
// handles Caps Lock itself), so leave its KeyboardEvent.key untouched.
const LYNE_ANDROID = /Android/i.test(navigator.userAgent);
const LYNE_FR_LAYOUT = {
    Backquote: ["²", "²"],
    Digit1: ["&", "1"], Digit2: ["é", "2"], Digit3: ["\"", "3"],
    Digit4: ["'", "4"], Digit5: ["(", "5"], Digit6: ["-", "6"],
    Digit7: ["è", "7"], Digit8: ["_", "8"], Digit9: ["ç", "9"],
    Digit0: ["à", "0"], Minus: [")", "°"], Equal: ["=", "+"],
    KeyQ: ["a", "A"], KeyW: ["z", "Z"], KeyA: ["q", "Q"], KeyZ: ["w", "W"],
    Semicolon: ["m", "M"], Quote: ["ù", "%"], Backslash: ["*", "µ"],
    KeyM: [",", "?"], Comma: [";", "."], Period: [":", "/"],
    Slash: ["!", "§"], IntlBackslash: ["<", ">"],
    BracketLeft: ["^", "¨"], BracketRight: ["$", "£"]
};
function lyneFrenchKeysym(evt) {
    if (evt.ctrlKey || evt.altKey || evt.metaKey) return null;
    const pair = LYNE_FR_LAYOUT[evt.code];
    if (!pair) return null;
    const text = evt.shiftKey ? pair[1] : pair[0];
    if (text === "") return null;
    return keysyms.lookup(text.charCodeAt(0));
}
// LYNE_FR_END'''

HOOK_OLD = "export function getKeysym(evt) {\n    const key = getKey(evt);"
HOOK_NEW = ('export function getKeysym(evt) {\n'
            '    if (LYNE_LAYOUT === "fr" && !LYNE_ANDROID) {\n'
            '        const fr = lyneFrenchKeysym(evt);\n'
            '        if (fr !== null) return fr;\n'
            '    }\n'
            '    const key = getKey(evt);')


def main():
    if len(sys.argv) != 2:
        print("usage: remote-desktop-prepare.py WEB_DIR", file=sys.stderr)
        return 1
    path = os.path.join(sys.argv[1], "core", "input", "util.js")
    if not os.path.isfile(path):
        print("noVNC util.js not found", file=sys.stderr)
        return 1
    with open(path, encoding="utf-8") as f:
        text = f.read()
    original = text

    if START in text and END in text:
        text = re.sub(re.escape(START) + r".*?" + re.escape(END), BLOCK, text, count=1, flags=re.S)
    else:
        # Drop a block from an older version of this script, if present.
        if OLD in text:
            start = text.index(OLD)
            anchor = text.find("// Get 'KeyboardEvent.code'", start)
            if anchor != -1:
                text = text[:start] + text[anchor:]
        anchor = 'import * as browser from "../util/browser.js";\n'
        if anchor not in text:
            print("noVNC util.js anchor not found", file=sys.stderr)
            return 1
        text = text.replace(anchor, anchor + "\n" + BLOCK + "\n", 1)

    if "lyneFrenchKeysym(evt)" not in text.split("export function getKeysym", 1)[-1][:200]:
        if HOOK_OLD not in text:
            print("noVNC getKeysym anchor not found", file=sys.stderr)
            return 1
        text = text.replace(HOOK_OLD, HOOK_NEW, 1)

    # Upgrade the hook installed by an older version of this script.
    old_hook = '    if (LYNE_LAYOUT === "fr") {\n'
    new_hook = '    if (LYNE_LAYOUT === "fr" && !LYNE_ANDROID) {\n'
    if old_hook in text:
        text = text.replace(old_hook, new_hook, 1)

    if text != original:
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        print("AZERTY mapping installed in noVNC")
    else:
        print("AZERTY mapping already up to date")
    return 0


if __name__ == "__main__":
    sys.exit(main())
