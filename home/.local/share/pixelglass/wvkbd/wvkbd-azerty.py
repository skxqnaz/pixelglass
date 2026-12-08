#!/usr/bin/env python3
"""PixelGlass — ajoute une disposition AZERTY française (« azerty ») au clavier à l'écran wvkbd.

Usage : wvkbd-azerty.py <dossier source wvkbd>   (avant `make wvkbd-mobintl`)
Disposition : rangée d'accents (é è ê à ç ù â î ô œ), chiffres, AZERTY, apostrophe, et le reste comme d'habitude.
Les lettres ont gardé leur appui long (accents / variantes) de wvkbd.
"""
import sys

path = sys.argv[1].rstrip("/") + "/layout.mobintl.h"
s = open(path, encoding="utf-8").read()
if "keys_azerty" in s:
    print("déjà patché")
    sys.exit(0)


def must_replace(old, new):
    global s
    if old not in s:
        sys.exit(f"wvkbd-azerty : motif introuvable : {old[:50]!r}")
    s = s.replace(old, new, 1)


def letter(ch, compose=None):
    up = ch.upper()
    comp = f", &layouts[Compose{up}]" if compose is None else (f", &layouts[{compose}]" if compose else "")
    return f'  {{"{ch}", "{up}", 1.0, Code, KEY_{up}{comp}}},'


def accent(lo, up):
    return f'  {{"{lo}", "{up}", 1.0, Copy, 0x{ord(lo):04X}, 0, 0x{ord(up):04X}}},'


rows = []
rows += [accent(a, b) for a, b in zip("éèêàçùâîôœ", "ÉÈÊÀÇÙÂÎÔŒ")]
rows.append('  {"", "", 0.0, EndRow},')
nums = [("1", "!"), ("2", "@"), ("3", "#"), ("4", "$"), ("5", "%"), ("6", "^"), ("7", "&"), ("8", "*"), ("9", "("), ("0", ")")]
for n, sh in nums:
    comp = ", &layouts[ComposeBracket]" if n in "90" else ""
    sh = sh.replace('"', '\\"')
    rows.append(f'  {{"{n}", "{sh}", 1.0, Code, KEY_{n}{comp}}},')
rows.append('  {"", "", 0.0, EndRow},')
rows += [letter(c, "Emoji" if c == "a" and False else None) for c in "azertyuiop"]
rows.append('  {"", "", 0.0, EndRow},')
rows += [letter(c, "Emoji" if c == "q" else None) for c in "qsdfghjklm"]
rows.append('  {"", "", 0.0, EndRow},')
rows.append('  {"⇧", "⇫", 1.5, Mod, Shift, .scheme = 1},')
rows += [letter(c) for c in "wxcvbn"]
rows.append('  {"\'", "\\"", 1.0, Code, KEY_APOSTROPHE, &layouts[ComposeBracket]},')
rows.append('  {"⌫", "⌫", 1.5, Code, KEY_BACKSPACE, .scheme = 1},')
rows.append('  {"", "", 0.0, EndRow},')
rows += [
    '  {"⌨͕", "⌨͔", 1.5, NextLayer, .scheme = 1},',
    '  {"Cmp", "Cmp", 1.0, Compose, .scheme = 1},',
    '  {",", "\'", 1.0, Code, KEY_COMMA, &layouts[ComposeMath]},',
    '  {"", "Tab", 4.0, Code, KEY_SPACE},',
    '  {".", "?", 1.0, Code, KEY_DOT, &layouts[ComposePunctuation]},',
    '  {"Entrée", "Entrée", 1.5, Code, KEY_ENTER, .scheme = 1},',
    '',
    '  /* end of layout */',
    '  {"", "", 0.0, Last},',
]
block = "static struct key keys_azerty[] = {\n" + "\n".join(rows) + "\n};\n\n"

must_replace("\tFull = 0,\n", "\tFull = 0,\n\tAzerty,\n")
must_replace("static struct key keys_full[], ", "static struct key keys_full[], keys_azerty[], ")
must_replace('  [FullWide] = {keys_full_wide, "latin", "fullwide", true},',
             '  [Azerty] = {keys_azerty, "latin", "azerty", true},\n  [FullWide] = {keys_full_wide, "latin", "fullwide", true},')
must_replace("static struct key keys_full_wide[] = {", block + "static struct key keys_full_wide[] = {")
open(path, "w", encoding="utf-8").write(s)
print("disposition azerty ajoutée")
