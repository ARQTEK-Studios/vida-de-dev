# Caminhada V3C.2 — integração

Status: **CANDIDATO A ACEITE VISUAL/FUNCIONAL**. Aceite do proprietário: PENDENTE.

Pacote: `vida-de-dev-caminhada-v3c2-completo.zip`. Produção copiada para `assets/art/personagem/paper/caminhada_v3c/` (570 PNGs + manifesto). Referências em `referencia/caminhada_v3c/`. A imagem `referencia-artistica-aprovada.png` não entra como spritesheet. V3A, V3B e V3B.1 ficam no disco.

Importação: Nearest, sem mipmap, `compress/mode=0`, `fix_alpha_border=false`.

`CatalogoCaminhada` resolve o look `sexo_corpo_altura_roupa`. A casa usa `Settings.caminhada_casa`, já ligada. Não há flag nova. A pausa da HUD congela a rota; ao retomar, o percurso continua.

Validadores: `python3 tools/validar_caminhada_v3c.py`, `godot --headless -s tests/verificar_caminhada_v3c.gd`.
