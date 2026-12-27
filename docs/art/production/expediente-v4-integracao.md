# Expediente V4 e Editor de Gambiarra: integração

Status: **CANDIDATA A ACEITE VISUAL E FUNCIONAL** (2026-12-25). Os mockups aprovados são referência de direção, não o aceite desta integração. Decisão: [ADR 0025](../../decisions/v1/0025-expediente-v2.md).

Pacote: `vida-de-dev-expediente-v4-grok.zip`, recebido na raiz e copiado para `_arquivo_local/pacotes/recebidos/`. Referência em `referencia/expediente_v4/`. Nada de `referencia/` é carregado pelo jogo. Ícones de produção em `assets/art/ui/expediente_v4/icones/`, 16×16, Nearest, sem compressão destrutiva, sem mipmap, `fix_alpha_border=false`.

## O que mudou

| Peça | Arquivo | Papel |
|---|---|---|
| Quadro e editor | `ui/computador_trabalho.gd` | Apresenta o palco V4 e emite `agir` e `navegar` |
| Tema local | `ui/expediente_v4/tema_expediente_v4.gd` | Cores da `Paleta`, alvos de 42 px nas ações principais |
| Cena | `scenes/trabalho/trabalho.gd` | Quadro e editor ocupam 844×390; rodapé global some nessas fases |
| Domínio | `core/trabalho.gd` | `voltar_desafio` preserva o desafio; prazo vencido no quadro ainda resolve |
| Toast | `ui/toast_progresso.gd` | Faixa da daily no expediente V4, sem cobrir o rodapé |

Regras de Fibonacci, XP, bugs, daily, poderes e catálogo continuam em `QuadroSprint`, `DesafiosTrabalho`, `AgendaTrabalho` e `Trabalho`. O exemplo RabbitMQ do mockup não entrou em produção. Schema do save: 16, sem campo novo.

## Voltar

O domínio não tinha abandono do desafio. `voltar_desafio` só muda a fase para `quadro`. Seleção, prazo e ticket permanecem. Reabrir o mesmo card retoma o desafio. Nenhuma avaliação, bug ou XP acontece ao voltar.

## Rollback local

Sem commit nesta entrega. Para desfazer só este lote, restaure:

- `ui/computador_trabalho.gd`
- `scenes/trabalho/trabalho.gd`
- `core/trabalho.gd`
- `ui/toast_progresso.gd`
- os verificadores alterados em `tests/`

e remova `ui/expediente_v4/`, `assets/art/ui/expediente_v4/`, `tests/test_expediente_v4.gd` e `tests/verificar_expediente_v4.gd`. Não reverta `ui/devlab/` nem o schema 16.

## Pendências

Aceite humano. Teste em Android e iOS. Evidência de código e log reais depende de conteúdo novo no catálogo, que este lote não alterou. Lote 4 não começou.
