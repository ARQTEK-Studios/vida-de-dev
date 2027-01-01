#!/usr/bin/env python3
"""Valida os assets de produção da caminhada V3C.2 no submódulo. Não modifica arquivos."""
from pathlib import Path
import hashlib
import json
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PACOTE = ROOT / "assets/art/personagem/paper/caminhada_v3c"
REF = ROOT / "referencia/caminhada_v3c"
n = 0
falhas = 0


def ck(ok, msg):
    global n, falhas
    n += 1
    if not ok:
        falhas += 1
        print("FALHA:", msg)


def main():
    manifesto = json.loads((PACOTE / "manifesto.json").read_text())
    ck(len(manifesto.get("looks", [])) == 72, "72 looks no manifesto")
    pngs = list(PACOTE.rglob("*.png"))
    ck(len(pngs) == 570, "570 PNGs de produção, veio %d" % len(pngs))
    hashes = json.loads((REF / "hashes-frontais.json").read_text()).get("hashes", {})
    ck(len(hashes) == 504, "504 hashes frontais")
    for look in manifesto.get("looks", []):
        pasta = PACOTE / "looks" / look["sexo"] / look["corpo"] / look["altura"] / look["roupa"]
        ck(pasta.is_dir(), "pasta %s" % pasta)
        for camada in ("corpo", "roupa", "calca", "calcado", "corpo_mapa", "roupa_mapa", "calca_mapa"):
            caminho = pasta / ("%s.png" % camada)
            ck(caminho.is_file(), "arquivo %s" % caminho)
            if not caminho.is_file():
                continue
            img = Image.open(caminho).convert("RGBA")
            ck(img.size == (512, 1024), "%s 512x1024" % caminho)
            rel = str(caminho.relative_to(PACOTE))
            if rel in hashes:
                frente = img.crop((0, 0, 512, 256)).tobytes()
                ck(hashlib.sha256(frente).hexdigest() == hashes[rel], "frente preservada %s" % rel)
    ck((REF / "referencia-artistica-aprovada.png").is_file(), "referência artística em referencia/")
    ck(not (PACOTE / "referencia-artistica-aprovada.png").exists(), "referência artística fora de assets")
    print("validar_caminhada_v3c: %d verificações, %d falhas" % (n, falhas))
    return 1 if falhas else 0


if __name__ == "__main__":
    raise SystemExit(main())
