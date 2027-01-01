"""Draw the Saúde V2 Cinema and Academia icons on a 32x32 grid.

Deterministic: no randomness, no third-party packages.
Usage (from the repository root): python3 referencia/icones_saude_v2/gerar_icones.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png  # noqa: E402

OUT = "assets/art/ui/saude_v2/icones"
SIZE = 32


def colour(hexa):
    return (*bytes.fromhex(hexa), 255)


CLEAR = (0, 0, 0, 0)
OUTLINE = colour("140a08")
GOLD_LIGHT, GOLD, GOLD_DARK = colour("ffe27a"), colour("fcb813"), colour("c47a08")
LILAC_LIGHT, LILAC, LILAC_DARK = colour("d9bcff"), colour("a97be8"), colour("6c45a8")
CREAM, SLATE = colour("f8edcc"), colour("2b2148")


def blank():
    return [[CLEAR] * SIZE for _ in range(SIZE)]


def block(img, x0, y0, x1, y1, light, fill, dark):
    """Inclusive rectangle with clipped corners, lit from the top left."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if x in (x0, x1) and y in (y0, y1):
                continue
            tone = fill
            if y == y1 or x == x1:
                tone = dark
            elif y == y0 or x == x0:
                tone = light
            img[y][x] = tone


def outline(img):
    out = [row[:] for row in img]
    for y in range(SIZE):
        for x in range(SIZE):
            if img[y][x] != CLEAR:
                continue
            near = (
                img[j][i]
                for j in range(max(0, y - 1), min(SIZE, y + 2))
                for i in range(max(0, x - 1), min(SIZE, x + 2))
            )
            if any(p != CLEAR for p in near):
                out[y][x] = OUTLINE
    return out


def stripe(x, y):
    return CREAM if (x + y) % 10 < 5 else SLATE


def cinema():
    img = blank()
    # Open clapper arm: rises to the right from the hinge.
    for x in range(2, 30):
        top = 8 - (x - 2) * 6 // 27
        for y in range(top, top + 5):
            img[y][x] = stripe(x, -y)
    # Fixed stripe bar.
    for y in range(14, 19):
        for x in range(2, 30):
            img[y][x] = stripe(x, y)
    # Board.
    block(img, 2, 19, 29, 29, LILAC_LIGHT, LILAC, LILAC_DARK)
    for y in range(21, 28):
        for x in range(4, 28):
            img[y][x] = SLATE
    for y, end in ((22, 24), (25, 18)):
        for x in range(7, end + 1):
            img[y][x] = CREAM
    # Hinge.
    block(img, 2, 10, 6, 13, GOLD_LIGHT, GOLD, GOLD_DARK)
    return outline(img)


def academia():
    img = blank()
    gold = (GOLD_LIGHT, GOLD, GOLD_DARK)
    lilac = (LILAC_LIGHT, LILAC, LILAC_DARK)
    block(img, 12, 14, 19, 18, *lilac)  # handle
    for x0, x1, y0, y1 in ((8, 12, 5, 27), (3, 6, 9, 23), (2, 2, 14, 18)):
        tones = lilac if x0 == x1 else gold
        for a, b in ((x0, x1), (31 - x1, 31 - x0)):
            block(img, a, y0, b, y1, *tones)
    return outline(img)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, draw in (("cinema", cinema), ("academia", academia)):
        rows = [bytes(v for pixel in row for v in pixel) for row in draw()]
        png.write(os.path.join(OUT, name + ".png"), SIZE, SIZE, rows)


if __name__ == "__main__":
    main()
