# B1 icon sheet (ARQ-66)

Real-size review sheet for Isaac: `icon-sheet-*.png`, each page 2400x1080. View at 100% on the phone.

- A: current in-game size and nearest filter. B: native size, nearest. C: native size, linear.
- Scale factor 2.77 (844x390 canvas on 2400x1080).
- Rendered offline with a stdlib Python resampler, **not by Godot**. Pixel rounding may differ by 1 px from the engine.
- Pause menu icon size (28 logical) is estimated from button height and margins, not measured.
- Panel backgrounds are flat approximations.

Regenerate (from the repository root, Python 3 only, `assets/` initialised):

    python3 referencia/icones_b1/gerar_folha.py . referencia/icones_b1

## Judgement

| Group | Files | Verdict | Suggested fix |
| --- | --- | --- | --- |
| Linkadão glyphs (32 px shown at 14-20) | 12: maleta, prancheta, calendario, aguardando, positivo, negativo, contratado, rejeitado, proxima-etapa, filtro, voltar, busca | Jagged, detail lost | Redraw at the displayed size |
| HUD energia, humor (32 px shown at 16) | 2 | Jagged | Redraw at 16 (a 16 px `expediente_v4/icones/energia.png` already exists) |
| Phone home (44 px shown at 38) | 13 | Mildly jagged: uneven outlines | Optional: show at 44 (layout change) or redraw at 38 |
| 16 px HUD and Kanban icons, `icone_filtro`, wordmark | - | Acceptable | None |
| Company logos (32 px shown at 40) | 60 | Acceptable: flat shapes | None |

## Redraw estimate (estimate only, nothing was generated)

- Required: **14 icons** (12 Linkadão + 2 HUD). Hand-authored pixel grids: 0 generation credits.
- Optional: **13 phone home icons**. Scenario catalog medians: 9-12 CU per redraw plus 5 CU pixel cleanup,
  about 180-220 CU for one pass, up to about 440 CU with one retry each. Not a quote (no dry run).

## Lock seal

`assets/art/ui/celular_v4/icones/selo_cadeado.png`: 16x16, shown 1:1 (16x16 logical), bottom-right corner of the
38 px icon. It must not inherit the grey `modulate` of the locked icon. **Not wired into the game yet**, and its
Godot `.import` file has not been generated.
