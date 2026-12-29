# RPG Social V1, jornada flexível e banco de horas

Lote de 2026-12-28. **Implementado, flags desligadas, candidato a aceite.** Decisão no [ADR 0034](../decisions/v1/0034-rpg-social-jornada-banco.md).

## Flags

Em `data/carreira/d20_v1.json`:

- `rpg_social_v1`
- `jornada_flexivel_v2`
- `banco_horas_v1`

As três vêm `false`. Na sessão: `godot -- --rpg-social-v1 --jornada-flexivel-v2 --banco-horas-v1`. Com as flags desligadas, entrevista, daily e fechamento do expediente seguem o comportamento anterior.

## Motor social

`core/rpg_social.gd` reutiliza o sorteio de `MotorD20`. Faces 1 a 4: falha crítica. Face 20: sucesso crítico. Entre 5 e 19, o total com carisma e contexto decide. A rolagem não aparece na tela e não altera fato técnico.

Dificuldades em `data/carreira/rpg_social_v1.json`: conversa 8, daily 12, PO e prazo 14, gestor 16, salário, horas extras e banco 18.

Na entrevista, `DialogoEntrevista.escolher` soma o modificador social ao delta técnico e limita o resultado a −3…+5. Exemplos: +5 com falha crítica vira +3; −3 com sucesso crítico vira −1.

## Jornada

Com `jornada_flexivel_v2`, ao chegar o horário final o relógio pausa e o painel oferece **Encerrar expediente** e **Continuar trabalhando**. Continuar registra só o trabalho efetivo depois do fim. Encerrar vale no quadro, fora de daily, desafio, justificativa e onboarding. Às 23:00 o dia fecha.

Desgaste do trabalho em hora extra: 1,00x até 2 h consecutivas, 1,25x acima de 2 h até 4 h, 1,50x acima de 4 h. Pausa e almoço não contam como hora extra e reiniciam a sequência.

## Fechamento e banco

Ao dormir no virar do mês, as horas extras do mês fechado abrem uma reunião. Resultados:

| Resultado | Efeito |
|---|---|
| Falha crítica | Horas pendentes até o próximo fechamento |
| Falha | Converte em banco, 1:1 |
| Sucesso | Paga 1,5x o valor-hora |
| Sucesso crítico | Paga 2x o valor-hora |

Teste de referência: salário R$ 8.000, 160 h, valor-hora R$ 50, 20 h extras → R$ 1.500, R$ 2.000, 20 h no banco ou 20 h pendentes.

No app Contratos, com as flags ligadas, **Banco de horas** e **Negociar salário** aparecem no contrato ativo, com um ou vários contratos. O pedido de banco usa o dia seguinte. Negado não gasta saldo. Aprovado debita uma vez e entra na Agenda.

A negociação salarial tem flag própria e está em [Negociação Salarial V1](negociacao-salarial.md). Cada intervalo de hora extra guarda o valor-hora da época em `faixas`.

## Save

Campos opcionais em `trabalho`, schema 17. A face, a dificuldade, os modificadores e o resultado ficam gravados. Recarregar não sorteia de novo.

## Continuidade e energia (ADR 0039, candidato)

O refinamento usa `RpgSocial.previa` e `MotorD20.calcular_social` mesmo com `rpg_social_v1` desligada. Com `continuidade_v1`, os custos novos passam pelo multiplicador de hora extra uma única vez. Ver [Continuidade do expediente](continuidade-expediente.md).
