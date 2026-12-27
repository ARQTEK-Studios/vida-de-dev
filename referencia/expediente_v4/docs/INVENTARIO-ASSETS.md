# Inventário — Expediente V4
As duas imagens em `referencia/` são mockups aprovados, não screenshots nem texturas de produção. Não recortar textos, respostas, avatars nem telas completas dos PNG. A proporção é praticamente a mesma do viewport; a referência é hierarquia, não pixel-perfect identidade de texto.

## Assets incluídos (opcionais)
18 ícones raster originais, 16×16, RGBA com silhueta branca e transparência; prontos para tint via `self_modulate` / `modulate`. Uso 16×16 ou 32×32 por escala inteira, dentro do alvo de toque de 42×42 ou maior, filtro Nearest. Não mover para dentro do jogo se houver ícone existente equivalente aprovado.
- `casa`, `celular`, `pausa`, `menu`: ações globais do quadro.
- `check`, `bug`, `camadas`: status e tipo de card.
- `relogio`, `energia`, `estresse`: HUD.
- `cadeado`, `dica`, `mais_tempo`: habilidades.
- `zlack`, `voltar`, `executar`, `codigo`, `logs`: navegação e evidências.
- `tools/gerar_icones.py` permite reproduzir os pixels (Python + Pillow); não é dependência do jogo.

## Reutilizar do projeto real
- VT323 / Press Start 2P, Paleta, Theme, NinePatch/StyleBoxes já aprovados, sons e Paper Doll existentes. Verificar nomes reais no repo, não inventar caminhos.
- Avatar do jogador por FiguraPersonagem/Paper Doll; pequeno e ancorado pelo rosto. Não usar avatar fixo do mockup.
- Ícones, barras de habilidade, XP, indicadores de saúde e sistema de toast já existentes; reutilizar se equivalentes. O nome e a disponibilidade de cada poder vêm do sistema atual.
- Ícone de energia, estresse, celular, relógio e pausa do HUD atual se existir. Não duplicar arte.
- Layout e cores em arquivos JSON; produzir UI dinâmica com MarginContainer, HBoxContainer, VBoxContainer, PanelContainer, ScrollContainer, Label/RichTextLabel, Button e StyleBoxFlat. Tema local à tela; não modificar aparência global.

## Não precisamos comprar/gerar
Nenhum cenário, personagem, background, fonte, mockup recortado, som ou vídeo novo. O editor usa código/logs/evidências como dados; não são imagens. Barras, linhas, cards, estados, rádios e scroll são desenhados pelo Godot. Proibido usar o mockup como fundo com texto sobreposto.
