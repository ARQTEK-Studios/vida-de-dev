# Agenda V2: integração

Estado: **CANDIDATA A ACEITE VISUAL/FUNCIONAL** (2026-12-27). Pedido independente do proprietário; o lote 4 do Expediente V2 continua não iniciado. Decisões nos ADRs [0004](../../decisions/0004-celular-menu.md) e [0025](../../decisions/v1/0025-expediente-v2.md).

## Interface

`scenes/celular/app_agenda.gd` mantém a rota `agenda` e usa `painel_cheio()`, como o Linkadão, para ocupar o painel esquerdo de 584×354. O telefone continua à direita em (624,18,190,354).

- Cabeçalho com o ícone existente, nome Agenda, mês e ano, mês anterior, próximo mês e Hoje.
- Calendário à esquerda, começando na segunda-feira, com quatro, cinco ou seis semanas. Hoje tem contorno ciano e sublinhado; o dia selecionado tem fundo dourado. Fins de semana e feriados usam lilás; feriado também mostra `F`. Até quatro indicadores mostram os compromissos do dia. A célula inteira recebe o toque.
- Lista à direita, com rolagem independente. Eventos de dia inteiro vêm primeiro, depois os eventos em ordem de horário; reuniões ativas sem horário registrado ficam no fim. Cada cartão mostra horário, categoria, duração quando disponível, nome, detalhes, status, ação permitida e frase satírica.
- Rodapé fixo com Voltar e Fechar painel. Os dois fecham o painel e mantêm o telefone aberto, como no rodapé compartilhado.
- Setas do teclado mudam o dia e atravessam meses; Page Up e Page Down mudam o mês; Tab percorre os controles; Enter ou Espaço aciona o controle focado; Esc segue o fluxo do celular.
- Tema local em `ui/celular_v4/tema_agenda_v2.gd`, com VT323 e cores da `Paleta`. Textos em `data/celular_v4/agenda_v2.json`. Avisos do celular aparecem no lugar da legenda enquanto a Agenda está aberta.
- O fade de abertura respeita `Settings.reduzir_movimento`.

## Dados

`core/agenda_calendario.gd` (`AgendaCalendario`) monta uma consulta somente leitura a cada atualização. Não grava dados e não chama `Trabalho.preparar`.

| Categoria | Fonte |
|---|---|
| Expediente | `Trabalho.dia_util_em`, `Trabalho.horario`, jornada atual e `trabalho.historico` |
| Daily | `jornada.agenda_daily` hoje; horário do contrato nos dias futuros; última falta registrada no passado |
| Reuniões | Fases atuais de onboarding, justificativa e interrupção |
| Atividades e sprint | Atividades no prazo da feature em `QuadroSprint`; fim da sprint calculado pelos dias úteis restantes |
| Entrevistas e prazos | `GameState.candidaturas`, `ProcessoSeletivo` e `Contratacao` |
| Contas | `GameState.contas` e previsão dos ciclos de 30 dias do `Banco` |
| Pagamentos | Créditos de salário no extrato, parcelas pendentes das folhas e previsão de `Contratacao.proximos_pagamentos` para meses sem folha |
| Feriados | `Feriados` |

Cada evento tem um identificador único. A navegação começa em janeiro de 2024, início do calendário do jogo. Trocar de mês mantém o número do dia ou usa o último dia do mês de destino.

## Ações

A ação só aparece quando permitida e é verificada de novo no clique. Daily usa `Game.acao_trabalho("entrar_daily")`; expediente usa `iniciar` ou abre a cena existente; o presencial abre a Garagem; entrevista e teste abrem suas cenas; proposta abre Empregos; conta pede confirmação e usa `Game.pagar_conta`. Pausa manual e fim de jogo bloqueiam as ações. A distribuição inicial de atributos bloqueia as ações de trabalho.

## Compatibilidade e limites

Schema 16 sem alteração. O mês e o dia selecionados não entram no save. O jogo guarda apenas os últimos 30 resumos de expediente do vínculo atual e somente a última falta de daily; por isso, o histórico anterior é parcial. Atividades não têm prazo próprio e aparecem no prazo da feature. Contas e salários ainda não emitidos aparecem como previstos. Não há reunião com PO no jogo.

## Validação

```bash
godot --headless -s tests/rodar_testes.gd
godot --headless -s tests/verificar_agenda_v2.gd
godot -s tests/verificar_agenda_v2.gd -- --escala=1 --capturas --gif
godot -s tests/verificar_agenda_v2.gd -- --escala=2 --capturas
```

Saída em `/tmp/agenda-v2/`. Resultados em [testing.md](../../technical/testing.md).
