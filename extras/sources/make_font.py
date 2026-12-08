"""Construit PixelGlassIcons.ttf à partir des grilles de glyphs.py."""
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

sys.path.insert(0, __file__.rsplit("/", 1)[0])
from glyphs import G  # noqa: E402

UPM = 1100
PX = 100
TOP = 1000  # haut de la grille
ADV = 1300


def glyph_from_rows(rows):
    pen = TTGlyphPen(None)
    for r, row in enumerate(rows):
        x = 0
        while x < 12:
            if row[x] == "#":
                x0 = x
                while x < 12 and row[x] == "#":
                    x += 1
                xa, xb = x0 * PX + 50, x * PX + 50
                yt = TOP - r * PX
                yb = yt - PX
                # sens horaire (contour extérieur TrueType)
                pen.moveTo((xa, yb))
                pen.lineTo((xa, yt))
                pen.lineTo((xb, yt))
                pen.lineTo((xb, yb))
                pen.closePath()
            else:
                x += 1
    return pen.glyph()


def empty():
    return TTGlyphPen(None).glyph()


def build(out):
    order = [".notdef", "space"] + [G[cp][0] for cp in sorted(G)]
    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(order)
    cmap = {0x20: "space"}
    cmap.update({cp: G[cp][0] for cp in G})
    fb.setupCharacterMap(cmap)
    glyphs = {".notdef": empty(), "space": empty()}
    for cp, (name, rows) in G.items():
        glyphs[name] = glyph_from_rows(rows)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({n: (ADV, 0) for n in order})
    fb.setupHorizontalHeader(ascent=1000, descent=-200)
    fb.setupNameTable({"familyName": "PixelGlass Icons", "styleName": "Regular",
                       "uniqueFontIdentifier": "PixelGlassIcons-Regular",
                       "fullName": "PixelGlass Icons", "psName": "PixelGlassIcons-Regular",
                       "version": "Version 1.0", "copyright": "PixelGlass, CC0"})
    fb.setupOS2(sTypoAscender=1000, sTypoDescender=-200, sTypoLineGap=0,
                usWinAscent=1000, usWinDescent=200, achVendID="PXGL")
    fb.setupPost()
    fb.save(out)


if __name__ == "__main__":
    build(sys.argv[1])
