# Sprint de cinco dias corridos

DEV Lab V2A, 2026-12-27. **Implementado e ativo. CANDIDATO A ACEITE VISUAL/FUNCIONAL.** Decisão: [ADR 0033](../decisions/v1/0033-sprint-cinco-dias-corridos.md).

## Calendário

Toda sprint nova dura cinco dias corridos. Uma sprint iniciada na segunda-feira termina na sexta; iniciada na sexta, termina na terça. A próxima começa no dia seguinte, inclusive em fim de semana ou feriado.

A primeira sprint de um contrato começa quando o contrato começa, se o quadro for criado antes disso.

O contrato define os dias de trabalho. Nos dias de descanso, o calendário da sprint avança sem falta e sem daily. Se a sprint terminar num dia de trabalho, o review acontece no fim do expediente. Se terminar num dia de descanso, acontece quando o jogador dorme.

## Planejamento

`QuadroSprint.calcular_capacidade` considera a duração da jornada, os dias de trabalho do contrato, os feriados, a daily, o almoço, o onboarding pendente e uma reserva de 25 minutos para release. A capacidade fica gravada na criação da sprint.

| Dias de trabalho (9h–18h) | Capacidade |
|---|---:|
| 0 | 0 |
| 1 | 2 |
| 2 | 4 |
| 3 | 6 |
| 4 | 8 |
| 5 | 10 |

Os pontos continuam representando complexidade. Cada atividade continua sendo executada em um bloco de 90 minutos com um desafio. As estimativas Fibonacci aprovadas foram mantidas: 1 = 4 h, 2 = 1 dia, 3 = 2 dias, 5 = 3 dias, 8 = 4 dias, 13 = 5 dias e 21 = uma sprint.

## Encerramento e pendências

Concluir todas as atividades libera a preparação da release e a sustentação. O deploy não encerra a sprint antes do quinto dia.

Atividades e bugs pendentes, suas features e o backlog de eventos passam para a sprint seguinte. Se as pendências ocuparem toda a capacidade, nenhuma atividade nova é adicionada. Releases seguem o encerramento existente de `Releases.encerrar_sprint`.

Uma sprint sem nenhum dia de trabalho termina sem alterar confiança, humor ou estresse.

Os eventos de prazo das sprints novas podem surgir quando restam até 2 dias.

## Interface

O quadro mostra o dia atual da sprint e a data de término. A dica dos indicadores detalha o período, os dias de trabalho e a capacidade. A dica de cada card separa complexidade, estimativa de planejamento e execução de 90 minutos. A Agenda mostra o fim da sprint, inclusive quando cai num dia de descanso.

## Saves

Sprints já existentes terminam com a duração e as regras com que foram criadas. Depois delas, a próxima sprint tem cinco dias corridos. O schema continua 17.

## Testes

`tests/test_sprint_cinco_dias.gd`, `tests/test_sprint_v2.gd` e `tests/verificar_sprint_cinco_dias.gd`.

## Continuidade e energia (ADR 0039, candidato)

Com `continuidade_v1`, a sprint pode ter um refinamento por ciclo válido, sem limite fixo. O calendário de cinco dias corridos não muda, e o excedente vai para o backlog da sprint seguinte. Ver [Continuidade do expediente](continuidade-expediente.md).
