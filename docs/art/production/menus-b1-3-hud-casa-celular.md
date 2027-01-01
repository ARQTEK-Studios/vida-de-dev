# Menus B1.3 — HUD da casa e início do Celular (fontes A/B)

Escopo: itens 2 e 3 (parte 1) da entrega B1 (ARQ-64), implementados na branch do ARQ-67.
Base: inventário da B1.1 (`menus-b1-inventario.md`); selo de cadeado da B1.2 (`assets/art/ui/celular_v4/icones/selo_cadeado.png`, ARQ-66).

## HUD da casa (`scenes/casa/casa.tscn`, `casa.gd`, `ui/hud_v1/tema_hud_v1.gd`)

- Alvos do rodapé (Celular, Dormir, Trabalhar) e dos controles de tempo com mínimo de 44×44; chips a 10 px da borda (área segura >= 10 px).
- Com os controles de tempo em 44 px, o chip do relógio mede 200×72 (era 200×58); o de indicadores fica em 215×56.
- Fontes do HUD >= 14 px (hora 16, valores 16, selo do celular 14, título do modal de pausa 24 sem Press Start 2P — "JOGO PAUSADO" tem 12 caracteres, fora da regra de títulos <= 10).
- A barra de botões (y 336–380) começa em x 500: o personagem nasce com os pés em ~(422, 350) e a barra não pode cobrir a posição inicial nem interativos da casa.

## Início do celular (`scenes/celular/app_inicio.gd`)

- Grade 3×3 com colunas de 50, 50 e 45 px por 56 px de altura (>= 44×44), ícone 36×36, nome do app no maior tamanho de [16, 15, 14] que cabe em 46 px (mínimo 14; os longos ocupam até 50 px).
- Nome do app sempre em VT323, também no teste B. Em 14 px a Atkinson mede 70 px em "Mensagens" (60 em "Contratos"), medido no Godot 4.8; três colunas não cabem nos 148 px da tela. Usar Atkinson nos nomes exige duas colunas ou fonte abaixo de 14 px: decisão pendente.
- Nome de app bloqueado em #858999 (era #818595, contraste 4,34).
- Paginação e botão Fechar com alvo de 44 px de altura (setas 44×44, Fechar 100×44); selo de não lidas com fonte 14.
- Selo de cadeado (`selo_cadeado.png`, 16×16) no canto inferior direito do ícone dos quatro apps bloqueados (AbreFácil, Imóveis, Casa, Mochila); o aviso ao tocar ("indisponível") não mudou.

## Teste de fonte A/B (ARQ-67 B1.3)

- `autoload/ui_theme.gd` carrega `AtkinsonHyperlegible-Regular.ttf` (OFL, arquivo `assets/fonts/OFL_AtkinsonHyperlegible.txt`) e expõe `tema_fonte_ab()`, um tema parcial só com a fonte escolhida: A = VT323, B = Atkinson Hyperlegible (antialiased). Tamanhos, cores e estilos são os mesmos nas duas; títulos em Press Start 2P não mudam.
- O tema é atribuído somente à raiz das telas B1: HUD da casa (`casa.gd`) e home do celular (`app_inicio.gd`), além das telas da B1.4. Um tema chega aos filhos; a variação de tipo no contêiner, usada antes, não chegava (ARQ-73).
- Chave única: argumento de lançamento `-- --fonte=a|b`. Não entra no save nem nas opções.
- Padrão `a` (VT323, o visual que a B1 sempre mostrou) até o proprietário escolher. Com `b` (Atkinson) o relógio do HUD mede 214×76 (previsto 200×72), os indicadores 215×61 (215×56), o rótulo da bateria encosta na moldura do celular e o cabeçalho do Linkadão mede 24 px de altura (22); se `b` for a escolhida, essas medidas precisam de ajuste antes de virar padrão (ARQ-73).
- Press Start 2P continua restrito a títulos de até 10 caracteres, a 16 ou 24 px.

## Verificação

- `tests/verificar_hud_v11.gd` e `tests/verificar_celular_v4_interacao.gd` atualizados para os novos números (44×44, chips 200×72/215×56, Fechar 100×44, grade 178, ícone 36).
- ARQ-73 (2027-01-01, commit 5baccf5a): suítes rodadas no PC do proprietário, Godot 4.8, com dados isolados; resultado na seção 5 de `menus-b1-inventario.md`. Não há aceite visual.
- ARQ-73 (3ea83db5): os três botões do modal de pausa passaram de 36 para 44 px de altura e a janela foi recentralizada (`scenes/casa/casa.tscn`); a auditoria `verificar_menus_b1.gd` cobre os dois pontos.
- `tools/validar_celular_v4.py` trata `selo_cadeado.png` (16×16) à parte dos 29 PNGs do pacote V4.
