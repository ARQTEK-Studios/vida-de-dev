# ADR 0034 — RPG Social V1, jornada flexível e banco de horas

| Campo | Valor |
|---|---|
| Identificador | ADR-0034 |
| Versão de destino | V1 |
| Status da decisão | CONFIRMADA pelo proprietário em 2026-12-28 quanto às regras deste lote |
| Status de execução | IMPLEMENTADA, flags desligadas até aceite |
| Aceite visual | PENDENTE |
| Relacionados | [0023](0023-entrevista-v2-dialogos.md), [0025](0025-expediente-v2.md), [0029](0029-motor-d20.md), [0030](0030-entregas-deploy-rollback.md), [0031](0031-eventos-dinamicos-incidentes.md), [0033](0033-sprint-cinco-dias-corridos.md) |

## Contexto

O motor D20 (ADR 0029) resolve ações operacionais com falha crítica só no 1 natural. Entrevista, daily e reuniões não tinham rolagem social. O expediente encerrava sozinho no horário final. Não havia hora extra, fechamento mensal nem banco de horas.

## Decisão

- Reutilizar `MotorD20.sortear` e persistir a tentativa. A política social é outra: faces 1 a 4 são falha crítica (20%); 5 a 19 seguem dificuldade e modificadores; 20 natural é sucesso crítico (5%). `MotorD20.calcular` operacional permanece intacto. O sistema de promoção não foi alterado; o lote 6 ainda não existe no código.
- A rolagem social é invisível. Não usa a animação do D20.
- Dificuldades: conversa e entrevista 8, daily 12, PO e prazo 14, gestor 16, salário, hora extra e banco de horas 18. Bônus de carisma: `floor(carisma / 10)`. Energia baixa e estresse alto repetem a penalidade −2 do D20. Nenhum atributo novo.
- Entrevista: o impacto técnico continua entre −3 e +5. O modificador social é −2, −1, +1 ou +2. `impressao_final = clamp(tecnico + social, -3, 5)`. A classificação técnica, o nervoso derivado do delta técnico e as habilidades obrigatórias da proposta não mudam.
- Daily, PO, gestor, prazo e interrupção: o fato técnico já decidido permanece. A rolagem só acrescenta a reação.
- Com `jornada_flexivel_v2` ligada, o expediente não fecha sozinho no horário. O jogador escolhe encerrar ou continuar. Hora extra é só o tempo efetivamente trabalhado depois do fim. Almoço, pausa, daily e tempo fora do expediente não entram. O relógio para às 23:00. Com a flag desligada, o dia continua fechando no horário.
- Desgaste das duas primeiras horas extras consecutivas usa os custos atuais. Depois: 1,25x acima de 2 h até 4 h e 1,50x acima de 4 h, só no desgaste do trabalho daquela faixa. Almoço e pausa zeram a sequência. Sono e autocuidado não mudam. A linha `hora_extra` de `Balanceamento` não é somada de novo.
- No primeiro dia do mês seguinte, se `banco_horas_v1` e a jornada flexível estiverem ligadas, as horas do mês fechado viram um conjunto com id único e reunião com o gestor (dificuldade 18).
- Falha crítica: horas pendentes até o ciclo seguinte, sem pagamento e sem apagar o saldo. Falha: 1 h trabalhada = 1 h de banco. Sucesso: pagamento `horas × valor-hora × 1,5`. Sucesso crítico: `× 2`, no lugar do 1,5. Valor-hora = remuneração mensal / horas regulares do período, gravado por intervalo em `faixas` (revisão do ADR 0035). Crédito único no extrato, categoria `hora_extra`.
- Banco de horas: o jogador pede entrar mais tarde, sair mais cedo, folga parcial ou um dia. Pedido negado não debita. Pedido aprovado debita uma vez. A mesma chave não rerrola. A Agenda recebe o período aprovado, sem penalidade de atraso, falta ou saída antecipada nesse intervalo.
- Negociação salarial: o comportamento provisório deste lote foi substituído pelo [ADR 0035](0035-negociacao-salarial.md).
- Flags `rpg_social_v1`, `jornada_flexivel_v2` e `banco_horas_v1` em `data/carreira/d20_v1.json`, todas `false`. Ligar na sessão: `-- --rpg-social-v1`, `-- --jornada-flexivel-v2`, `-- --banco-horas-v1`.
- Dados opcionais em `trabalho.rpg_social`, `trabalho.jornada_flexivel` e `trabalho.banco_horas`, e a tentativa também em `s.d20`. Schema 17, sem migração. Uma rolagem por decisão confirmada. Carregar o save não rerrola.

## Fora deste lote

Múltiplos contratos. Reajuste salarial (tratado depois no ADR 0035). Promoção. Animação do D20 nas conversas.

## Aceite

Aceite visual e funcional, e a decisão de ligar as flags, ficam PENDENTES.
