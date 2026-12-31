# ADR 0039 — Continuidade do expediente, refinamento e consumo de energia

| Campo | Valor |
|---|---|
| Identificador | ADR-0039 |
| Versão de destino | V1 |
| Status da decisão | Fluxo e regras de energia definidos pelo pedido do proprietário em 2026-12-29. Tabela de energia e balanceamento CANDIDATOS |
| Status de execução | IMPLEMENTADA, flag desligada até aceite |
| Aceite visual | PENDENTE |
| Relacionados | [0018](0018-remoto-e-minigames.md), [0029](0029-motor-d20.md), [0030](0030-entregas-deploy-rollback.md), [0031](0031-eventos-dinamicos-incidentes.md), [0033](0033-sprint-cinco-dias-corridos.md), [0034](0034-rpg-social-jornada-banco.md), [0036](0036-desempenho-profissional.md) |

## Decisão

- O lote inteiro fica atrás de `continuidade_v1` em `data/carreira/d20_v1.json`, desligada por padrão. Revisão com `godot -- --continuidade-v1`. Com a flag desligada, o comportamento anterior permanece.
- O ciclo é atividades → quadro vazio → release → deploy → refinamento → novas atividades. A sprint continua com cinco dias corridos e não termina antes do prazo.
- O ciclo depende de `entregas_v1` e de uma sprint de dias corridos. As regras de energia valem sempre que `continuidade_v1` está ligada.
- Release e deploy reutilizam `Releases` e o D20 operacional. `Releases` já aceitava mais de uma release por sprint para correções; `Releases.abrir_ciclo` cria a release do próximo ciclo com versão de patch livre e mantém as anteriores.
- A capacidade restante é calculada pelo tempo livre até o fim da sprint, na mesma proporção de `QuadroSprint`. O excedente vai inteiro para o backlog, sem teto fixo e sem descarte, e é transportado para as sprints seguintes.
- Contra farm de XP: um refinamento por ciclo válido, e um ciclo só vale com atividade concluída desde o refinamento anterior. Os tickets do quadro cabem no tempo restante da sprint, cada um custa um bloco de 90 minutos e energia, o XP é pago uma vez por ticket e a reunião não dá XP. Sem capacidade e com backlog já existente, não há novo refinamento. Não há limite fixo de refinamentos por sprint.
- Tickets refinados durante a sprint não derrubam a meta original.
- O refinamento usa a Videochamada V3 e o PO gerado das reuniões de eventos. A rolagem usa `RpgSocial.previa` e `MotorD20.calcular_social` mesmo com `rpg_social_v1` desligada, e fica gravada no próprio registro do refinamento. Assim a reunião funciona sozinha e não altera o histórico do RPG Social.
- `Game.refinar` grava antes de mostrar a resposta e desfaz a mudança se a gravação falhar. O id `refinamento:<vínculo>:<sprint>:<ciclo>` impede geração duplicada.
- A energia é `s.energia`. Até 5% bloqueia atividades profissionais e estudos; abaixo do custo, a execução não começa. Os custos novos substituem os antigos e passam pelo multiplicador de hora extra uma única vez.
- Desenvolvimento simples (1 e 2 pontos) custa 4. Estudos custam 4, 8 ou 12 conforme a faixa do DevLab. Rollback custa 8 em qualquer origem.
- Daily, onboarding, call do colega e refinamento têm a saída "Avisar que estou sem energia", disponível só quando falta energia para aquela reunião. Ela não tira confiança, não deixa `daily_pendente` e não gera justificativa no dia seguinte.
- O quadro mostra uma única mensagem de energia insuficiente. Cards bloqueados usam o ícone `cadeado`, o custo e um tooltip.
- Decisões obrigatórias de PO e gestor não cobram energia. Cumprir restante nunca é bloqueado.
- Recuperação de energia e estresse não mudou.
- Dados opcionais em `trabalho.continuidade`. Schema 17, sem migração.

## Ajustes finais (2026-12-29)

1. Sem limite de três refinamentos por sprint.
2. Sem teto de 13 pontos de backlog. Com a capacidade esgotada, o quadro indica o próximo objetivo.
3. Desenvolvimento simples com custo 4.
4. Estudos básico, intermediário e avançado com 4, 8 e 12.
5. Rollback unificado em 8. Investigação e as demais resoluções de incidente mantêm custos próprios.
6. Ausência ou cancelamento de reunião por falta de energia não penaliza.
7. Aviso único de energia no quadro.
8. Hora extra neutra no desempenho ([ADR 0036](0036-desempenho-profissional.md)).
9. Integração com todas as flags relacionadas em `tests/verificar_integracao_expediente.gd`. Correções: eventos dinâmicos esperam o resultado do ticket e as telas do controlador de jornada; o piloto D20 espera uma decisão obrigatória pendente; uma decisão obrigatória sem resposta possível até o fim do expediente expira, para não travar o encerramento do dia. Essas três correções valem sempre que `eventos_v1` está ligada.

## Commit aa05cc89

O commit `aa05cc89` ("desempenho", Italo Guglielmini, 2026-12-29 15:41, horário de Fortaleza) tem 88 arquivos, 7961 inserções e 99 remoções. Ele foi mantido. Contém:

- Promoções e carreira 6A–6C: `core/desempenho.gd`, `core/promocoes.gd`, `data/carreira/desempenho_v1.json`, `data/carreira/promocoes_v1.json`, a interface em `scenes/celular/`, os ADRs 0036, 0037 e 0038, `docs/gameplay/promocoes-carreira.md` e os testes e verificadores desses sublotes.
- A primeira versão deste lote, ainda em andamento: `core/continuidade_expediente.gd`, `core/energia_atividade.gd`, `data/expediente_v2/continuidade_v1.json`, as integrações em `core/`, `autoload/game.gd` e `ui/`, e os testes `apoio_continuidade`, `test_continuidade`, `test_energia_atividade` e `verificar_continuidade`.
- O isolamento de `eventos_v1` em `verificar_d20.gd`, `verificar_expediente_v4.gd` e `verificar_expediente_lote3.gd`.
- Cinco arquivos de cache do editor em `.godot/`.

Este ADR, `docs/gameplay/continuidade-expediente.md`, os retoques finais da primeira versão e os ajustes finais ficaram fora desse commit, sem commit novo.

## Fora deste lote

6D, 6E, 6F, AbreFácil e múltiplos contratos. 6D e 6E foram tratados depois nos [ADR 0040](0040-responsabilidades-por-cargo.md) e [ADR 0041](0041-gestao-de-equipe.md).

## Detalhe

[Continuidade do expediente](../../gameplay/continuidade-expediente.md).

## Aceite

Aceite visual e funcional, tabela de energia e a decisão de ligar a flag ficam PENDENTES.
