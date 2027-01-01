"""Preview the new icons next to three neighbours, at 44x42 and at 6x.

Usage (from the repository root): python3 referencia/icones_saude_v2/gerar_previa.py
Order: cinema, academia, passeio, comunicacao, carinho.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import png  # noqa: E402

NEW = "assets/art/ui/saude_v2/icones"
OLD = "assets/art/ui/novo_jogo_v2/icones"
FILES = [
    f"{NEW}/cinema.png",
    f"{NEW}/academia.png",
    f"{OLD}/passeio.png",
    f"{OLD}/comunicacao.png",
    f"{OLD}/carinho.png",
]
# Saude V2 card: FUNDO #0C1426 lerped 35% towards CARD #172442 (tema_saude_v2.gd).
BACKGROUND = (16, 26, 48)


def place(canvas, pixels, left, top, width, height):
    """Nearest-neighbour blit sampling at destination pixel centres."""
    src_w, src_h = len(pixels[0]), len(pixels)
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[(2 * y + 1) * src_h // (2 * height)][(2 * x + 1) * src_w // (2 * width)]
            canvas[top + y][left + x] = tuple(
                (c * a + k * (255 - a)) // 255 for c, k in zip((r, g, b), BACKGROUND)
            )


def main():
    cell = 32 * 6 + 16
    width, height = cell * len(FILES), 42 + 32 * 6 + 48
    canvas = [[BACKGROUND] * width for _ in range(height)]
    for index, path in enumerate(FILES):
        _, _, pixels = png.read(path)
        # 44x42 box, keep aspect centred: a 42x42 image offset by 1 px.
        place(canvas, pixels, index * cell + (cell - 44) // 2 + 1, 16, 42, 42)
        place(canvas, pixels, index * cell + 8, 42 + 32, 32 * 6, 32 * 6)
    rows = [bytes(v for p in row for v in (*p, 255)) for row in canvas]
    png.write(os.path.join(HERE, "previa.png"), width, height, rows)


if __name__ == "__main__":
    main()
