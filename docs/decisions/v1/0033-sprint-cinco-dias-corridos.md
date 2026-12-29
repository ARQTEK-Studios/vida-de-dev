# ADR 0033 — Sprint de cinco dias corridos

| Campo | Valor |
|---|---|
| Identificador | ADR-0033 |
| Versão de destino | V1 |
| Status da decisão | CONFIRMADA pelo proprietário em 2026-12-27 quanto à duração e à preservação das sprints existentes. Valores de capacidade são CANDIDATOS a balanceamento. |
| Status de execução | IMPLEMENTADA (DEV Lab V2A) |
| Aceite visual | PENDENTE |
| Relacionados | [0025](0025-expediente-v2.md), [0030](0030-entregas-deploy-rollback.md), [0031](0031-eventos-dinamicos-incidentes.md) |

## Contexto

As sprints do Expediente V2 duravam 10 dias úteis e planejavam 21 pontos. O card de deploy anterior às entregas V1 podia encerrar a sprint antes do prazo.

## Decisão

- Toda sprint nova dura cinco dias corridos, incluindo início e fim. Segunda termina na sexta; sexta termina na terça.
- A primeira sprint do contrato começa no dia atual ou no início do contrato, o que for posterior. A seguinte começa no dia imediatamente posterior ao fim da anterior.
- Fins de semana e feriados contam no calendário. O contrato continua definindo os dias de trabalho. Dia de descanso não gera falta, daily nem penalidade.
- No último dia útil, o review ocorre ao encerrar o expediente. No último dia de descanso, ocorre ao dormir.
- Concluir as atividades libera preparação de release e sustentação. Nenhum deploy encerra antecipadamente uma sprint nova.
- Pendências, bugs e backlog de eventos passam para a próxima sprint pelas regras existentes, mesmo acima da nova capacidade.
- Sprints existentes, sem `calendario: "corridos"`, mantêm duração, contagem e regras até terminarem. Só a sprint seguinte usa cinco dias corridos.
- A regra está ativa, sem flag.

## Capacidade

`QuadroSprint.calcular_capacidade` soma a jornada dos dias de trabalho da sprint e desconta daily (15 min), almoço (60 min), onboarding pendente (30 min) e, com entregas V1, 25 min para preparar e publicar a release. Essa reserva é só de planejamento e não consome tempo.

Os minutos disponíveis viram pontos pela proporção anterior: 21 pontos para 10 jornadas de 465 minutos disponíveis. O resultado é arredondado e limitado a 21. Com jornada de 9h às 18h, segunda a sexta planeja 10 pontos e sexta a terça planeja 6.

As pendências ocupam a capacidade primeiro. O espaço restante recebe features Fibonacci, em combinações variadas pela semente, sem criar mais cards do que blocos de 90 minutos disponíveis. Pontos representam complexidade; cada card continua sendo um bloco de 90 minutos.

As features novas começam no primeiro dia da sprint, porque o jogador escolhe qualquer card. O prazo de cada feature continua usando a tabela de estimativas aprovada.

## Eventos

Nas sprints novas, eventos de prazo podem ocorrer quando restam até 2 dias. Nas anteriores, o limite continua 4.

## Save

Dados opcionais dentro de `trabalho.sprint`: `calendario`, `fim_dia`, `capacidade` e `planejamento`. A `versao` do quadro continua 2 e o schema continua 17. Carregar um save não altera a sprint existente.

## Proposta de rebalanceamento (não implementada)

| Pontos | Estimativa atual | Proposta |
|---|---|---|
| 13 | 5 dias | Manter 13 pontos de complexidade e tratar como épico dividido em features de até 8 pontos. Alternativa: estimar em 4 dias úteis. |
| 21 | 1 sprint | Tratar como épico de duas ou mais sprints, dividido antes do planejamento em features de até 8 pontos. Alternativa: limitar a 13 pontos o maior item planejável numa sprint. |

Com a capacidade atual, features novas de 13 e 21 pontos não são planejadas nas sprints padrão. As existentes continuam no backlog quando pendentes.

## Proposta para os próximos sublotes (não implementada)

V2B: catálogo JSON offline e motor em `core/`, com seleção pela especialidade e senioridade do contrato, variações, histórico por personagem separado entre trabalho e estudo, e desafio persistido. A avaliação devolve correta, parcial ou incorreta para `QuadroSprint.aplicar_resultado`. V2C: Layout Builder, Code Builder, Debug Lab e SQL Lab. V2D: Pipeline Builder, Architecture Lab, AI Lab e Test Lab. V2E: expansão gradual do catálogo e balanceamento.
