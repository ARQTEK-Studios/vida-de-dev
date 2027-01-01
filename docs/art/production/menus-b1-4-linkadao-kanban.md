# Menus B1.4 — Linkadão e Kanban do expediente (fontes A/B)

Escopo: itens 2 e 3 (parte 2) da entrega B1 (ARQ-64), implementados na branch do ARQ-68.
Base: B1.3 (`menus-b1-3-hud-casa-celular.md`), que criou as variações de tema `FonteA`/`FonteB` e o argumento `-- --fonte=a|b` (padrão `b`).

## Linkadão V4 (`scenes/celular/app_vagas.gd`, `ui/linkadao/`)

- As quatro telas fixas do app (lista de vagas, detalhe da vaga, candidaturas e detalhe da candidatura) usam `theme_type_variation = UiTheme.variacao_fonte_ab()`, igual às telas B1.3.
- Faixas locais com controles de 44 px de altura: abas (24,46), busca (24,94), lista (24,142,536,140), detalhe (24,46,536,236) e rodapé (32,286,520,44), dentro do interior de `painel.png`, sem tocar nas constantes compartilhadas de `TemaCelularV4` usadas pelo celular e pela Agenda com 24 px.
- Cartões, chips, linhas de candidatura e detalhes com fontes >= 14 px (antes 13 em vários pontos).
- `autoload/ui_theme.gd` estende as variações `FonteA`/`FonteB` para `LineEdit` e `OptionButton` (busca e filtros do Linkadão), sem mudar os tipos fora das telas B1.

## Kanban do expediente (`ui/computador_trabalho.gd`, `scenes/trabalho/trabalho.gd`)

- O conteúdo do quadro usa a variação de tema do teste de fonte A/B.
- Botões com altura mínima de 44 px (Zlack, Voltar, abas de evidência, rodapé); fontes dos rótulos, indicadores, daily, avisos e custo de energia >= 14 px (antes 12–13).
- Botões de ação da casa em `trabalho.gd` com 44 px de altura mínima.

## Verificação

- `tests/verificar_menus_b1.gd` estendido para cobrir as 4 telas fixas do Linkadão no painel do celular; rode duas vezes, com `-- --fonte=a` e `-- --fonte=b`.
- ARQ-73 (2027-01-01, commit 5baccf5a): suítes rodadas no PC do proprietário; resultado na seção 5 de `menus-b1-inventario.md`. Não há aceite visual.
