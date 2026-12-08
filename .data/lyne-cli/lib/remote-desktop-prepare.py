#!/usr/bin/env python3
"""Install the AZERTY key mapping into the downloaded noVNC tree.

noVNC normally forwards KeyboardEvent.key, which depends on the browser
layout. Remote wayvnc runs with the host layout, but a client/remote
mismatch still produces QWERTY output. With ?layout=fr this maps the
physical KeyboardEvent.code through a French AZERTY table instead, and
lets AltGr, Ctrl and Meta combinations fall through untouched.

Android handles the physical keyboard layout and Caps Lock itself, so it
keeps noVNC's native KeyboardEvent.key. Android also reserves Alt+Tab,
Super and Caps Lock for its own UI; an on-screen key bar in the page sends
those to the remote instead.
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

HTML_START = "<!-- LYNE_ANDROID_KEYS_START -->"
HTML_END = "<!-- LYNE_ANDROID_KEYS_END -->"

HTML_BLOCK = r'''<!-- LYNE_ANDROID_KEYS_START -->
<style>
#lyne-android-keys {
    display: none;
    position: fixed;
    left: 50%;
    bottom: 10px;
    transform: translateX(-50%);
    z-index: 100000;
    flex-wrap: wrap;
    justify-content: center;
    gap: 6px;
    max-width: 96vw;
    padding: 6px;
    border: 1px solid rgba(255, 255, 255, 0.18);
    border-radius: 12px;
    background: rgba(10, 10, 12, 0.78);
    backdrop-filter: blur(8px);
    font-family: monospace;
}
#lyne-android-keys button {
    min-width: 48px;
    height: 42px;
    padding: 0 10px;
    border: 1px solid rgba(255, 255, 255, 0.25);
    border-radius: 8px;
    background: rgba(255, 255, 255, 0.08);
    color: #fff;
    font-family: inherit;
    font-size: 15px;
    touch-action: manipulation;
}
#lyne-android-keys button.active {
    background: #e8a06a;
    border-color: #e8a06a;
    color: #111;
}
</style>
<div id="lyne-android-keys">
    <button id="lyne-key-caps">Caps</button>
    <button id="lyne-key-ctrl">Ctrl</button>
    <button id="lyne-key-alt">Alt</button>
    <button id="lyne-key-super">Super</button>
    <button id="lyne-key-tab">Tab</button>
    <button id="lyne-key-esc">Esc</button>
    <button id="lyne-key-alttab">Alt+Tab</button>
</div>
<script>
(function () {
    if (!/Android/i.test(navigator.userAgent)) return;
    var bar = document.getElementById('lyne-android-keys');
    bar.style.display = 'flex';
    var canvas = null;
    var held = { ctrl: false, alt: false, super: false };
    var caps = false;

    function key(code, name, down) {
        if (!canvas) return;
        canvas.dispatchEvent(new KeyboardEvent(down ? 'keydown' : 'keyup', {
            key: name,
            code: code,
            bubbles: true,
            cancelable: true,
            composed: true
        }));
    }
    function tap(code, name) {
        key(code, name, true);
        key(code, name, false);
    }
    function toggle(which, code, name, button) {
        held[which] = !held[which];
        key(code, name, held[which]);
        button.classList.toggle('active', held[which]);
    }

    function bind(c) {
        canvas = c;
        var capsBtn = document.getElementById('lyne-key-caps');
        capsBtn.addEventListener('click', function () {
            caps = !caps;
            tap('CapsLock', 'CapsLock');
            capsBtn.classList.toggle('active', caps);
        });
        document.getElementById('lyne-key-tab').addEventListener('click', function () {
            tap('Tab', 'Tab');
        });
        document.getElementById('lyne-key-esc').addEventListener('click', function () {
            tap('Escape', 'Escape');
        });
        var ctrl = document.getElementById('lyne-key-ctrl');
        ctrl.addEventListener('click', function () {
            toggle('ctrl', 'ControlLeft', 'Control', ctrl);
        });
        var alt = document.getElementById('lyne-key-alt');
        alt.addEventListener('click', function () {
            toggle('alt', 'AltLeft', 'Alt', alt);
        });
        var sup = document.getElementById('lyne-key-super');
        sup.addEventListener('click', function () {
            toggle('super', 'MetaLeft', 'Meta', sup);
        });
        document.getElementById('lyne-key-alttab').addEventListener('click', function () {
            var wasAlt = held.alt;
            if (!wasAlt) key('AltLeft', 'Alt', true);
            tap('Tab', 'Tab');
            if (!wasAlt) key('AltLeft', 'Alt', false);
        });
        canvas.focus();
    }

    function find() {
        var c = document.querySelector('#noVNC_screen canvas') || document.querySelector('canvas');
        if (c) bind(c);
        else setTimeout(find, 400);
    }
    find();
})();
</script>
<!-- LYNE_ANDROID_KEYS_END -->'''


def patch_html(web_dir):
    path = os.path.join(web_dir, "vnc.html")
    if not os.path.isfile(path):
        print("noVNC vnc.html not found", file=sys.stderr)
        return False
    with open(path, encoding="utf-8") as f:
        text = f.read()
    if HTML_START in text and HTML_END in text:
        text = re.sub(re.escape(HTML_START) + r".*?" + re.escape(HTML_END), HTML_BLOCK, text, count=1, flags=re.S)
    else:
        anchor = "</body>"
        if anchor not in text:
            print("noVNC vnc.html body anchor not found", file=sys.stderr)
            return False
        text = text.replace(anchor, HTML_BLOCK + "\n" + anchor, 1)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    return True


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

    if not patch_html(sys.argv[1]):
        return 1
    print("Android key bar installed in noVNC")
    return 0


if __name__ == "__main__":
    sys.exit(main())
