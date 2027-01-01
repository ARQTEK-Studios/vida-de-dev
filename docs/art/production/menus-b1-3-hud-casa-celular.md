# Menus B1.3 — HUD da casa e início do Celular (fontes A/B)

Escopo: itens 2 e 3 (parte 1) da entrega B1 (ARQ-64), implementados na branch do ARQ-67.
Base: inventário da B1.1 (`menus-b1-inventario.md`); selo de cadeado da B1.2 (`assets/art/ui/celular_v4/icones/selo_cadeado.png`, ARQ-66).

## HUD da casa (`scenes/casa/casa.tscn`, `casa.gd`, `ui/hud_v1/tema_hud_v1.gd`)

- Alvos do rodapé (Celular, Dormir, Trabalhar) e dos controles de tempo com mínimo de 44×44; chips a 10 px da borda (área segura >= 10 px).
- Com os controles de tempo em 44 px e a fonte Atkinson, o chip do relógio mede 214×76 e o de indicadores 215×61.
- Fontes do HUD >= 14 px (hora 16, valores 16, selo do celular 14, título do modal de pausa 24 sem Press Start 2P — "JOGO PAUSADO" tem 12 caracteres, fora da regra de títulos <= 10).
- A barra de botões (y 336–380) começa em x 500: o personagem nasce com os pés em ~(422, 350) e a barra não pode cobrir a posição inicial nem interativos da casa.

## Início do celular (`scenes/celular/app_inicio.gd`)

- Grade 3×3 com colunas de 50, 50 e 45 px por 56 px de altura (>= 44×44), ícone 36×36, nome do app no maior tamanho de [16, 15, 14] que cabe em 46 px (mínimo 14; os longos ocupam até 50 px).
- Nome do app sempre em VT323, também com a Atkinson. Em 14 px a Atkinson mede 70 px em "Mensagens" (60 em "Contratos"), medido no Godot 4.8; três colunas não cabem nos 148 px da tela. O proprietário escolheu a Atkinson sabendo que os nomes dos apps continuam pixelados (ARQ-73).
- Nome de app bloqueado em #858999 (era #818595, contraste 4,34).
- Paginação e botão Fechar com alvo de 44 px de altura (setas 44×44, Fechar 100×44); selo de não lidas com fonte 14.
- Selo de cadeado (`selo_cadeado.png`, 16×16) no canto inferior direito do ícone dos quatro apps bloqueados (AbreFácil, Imóveis, Casa, Mochila); o aviso ao tocar ("indisponível") não mudou.

## Teste de fonte A/B (ARQ-67 B1.3)

- `autoload/ui_theme.gd` carrega `AtkinsonHyperlegible-Regular.ttf` (OFL, arquivo `assets/fonts/OFL_AtkinsonHyperlegible.txt`) e expõe `tema_fonte_ab()`, um tema parcial só com a fonte escolhida: A = VT323, B = Atkinson Hyperlegible (antialiased). Tamanhos, cores e estilos são os mesmos nas duas; títulos em Press Start 2P não mudam.
- O tema é atribuído somente à raiz das telas B1: HUD da casa (`casa.gd`) e home do celular (`app_inicio.gd`), além das telas da B1.4. Um tema chega aos filhos; a variação de tipo no contêiner, usada antes, não chegava (ARQ-73).
- Chave única: argumento de lançamento `-- --fonte=a|b`. Não entra no save nem nas opções.
- Padrão `b` (Atkinson), escolhido pelo proprietário em 2027-01-01 (ARQ-73). `-- --fonte=a` mostra a VT323 só para comparação. Ajustes que a Atkinson exigiu: chips do HUD 214×76 e 215×61; hora e bateria do celular em (28,24,58,19) e (113,24,49,19); "LINKADÃO" e "|" do cabeçalho em 16 px; larguras do rodapé do Kanban 126/110/156/92/102/98/92; linha de botões do cabeçalho do Kanban redistribuída para "Release e sustentação" caber em uma linha.
- Press Start 2P continua restrito a títulos de até 10 caracteres, a 16 ou 24 px.

## Verificação

- `tests/verificar_hud_v11.gd` e `tests/verificar_celular_v4_interacao.gd` atualizados para os novos números (44×44, chips 214×76/215×61, Fechar 100×44, grade 178, ícone 36).
- ARQ-73 (2027-01-01, commit 5baccf5a): suítes rodadas no PC do proprietário, Godot 4.8, com dados isolados; resultado na seção 5 de `menus-b1-inventario.md`. Não há aceite visual.
- ARQ-73 (3ea83db5): os três botões do modal de pausa passaram de 36 para 44 px de altura e a janela foi recentralizada (`scenes/casa/casa.tscn`); a auditoria `verificar_menus_b1.gd` cobre os dois pontos.
- ARQ-73 (Atkinson como padrão, commits 8fb6b847 e 164d0106): em 8fb6b847, import, 15 suítes, `validar_celular_v4.py` e a auditoria de menus nas três resoluções no PC do proprietário, com dados isolados; falharam `verificar_refinamento_visual` (as mesmas 2 checagens da `main`) e `verificar_celular_v4_interacao` (status do celular sobre o recorte da câmera), corrigido em 164d0106, onde passaram de novo `verificar_celular_v4_interacao`, `verificar_linkadao`, `rodar_testes` e a auditoria 844×390. Não há aceite visual.
- `tools/validar_celular_v4.py` trata `selo_cadeado.png` (16×16) à parte dos 29 PNGs do pacote V4.
