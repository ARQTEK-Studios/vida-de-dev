# ADR 0041 — Gestão de equipe (6E)

| Campo | Valor |
|---|---|
| Identificador | ADR-0041 |
| Versão de destino | V1 |
| Status da decisão | Escopo definido pelo pedido do proprietário em 2026-12-29. Balanceamento e recompensa de liderança CANDIDATOS |
| Status de execução | IMPLEMENTADA, flag desligada até aceite |
| Aceite visual | PENDENTE |
| Relacionados | [0008](../0008-npcs-por-dados.md), [0029](0029-motor-d20.md), [0030](0030-entregas-deploy-rollback.md), [0031](0031-eventos-dinamicos-incidentes.md), [0033](0033-sprint-cinco-dias-corridos.md), [0034](0034-rpg-social-jornada-banco.md), [0036](0036-desempenho-profissional.md), [0039](0039-continuidade-expediente-energia.md), [0040](0040-responsabilidades-por-cargo.md) |

## Decisão

- Flag `equipe_v1`, desligada por padrão. Depende de `responsabilidades_v1` e `continuidade_v1` (que depende de `entregas_v1`). `godot -- --equipe-v1` liga as quatro na sessão.
- `core/equipe.gd` é o domínio reutilizável. Trabalha sobre um dicionário de equipe e uma lista de cards e guarda quem controla a empresa (`jogo` ou `jogador`). Não conhece o cargo do jogador. `core/equipe_expediente.gd` liga esse domínio ao expediente.
- Todos os parâmetros ficam em `data/expediente_v2/equipe_v1.json`.
- A equipe nasce quando o cargo tem `delegar` (Tech Lead, Engineering Manager e CTO). Se o jogador passa a um cargo com `ver_equipe`, a equipe continua e as ações respeitam as novas permissões. Sem `ver_equipe`, as atividades voltam ao quadro e o histórico fica guardado.
- Integrantes são gerados com `Aparencia.gerar_npc` e só usam combinações prontas do Paper Doll. O id é persistente.
- Delegar não conclui a atividade. Um card tem um único responsável, e o contador `revisao` impede ações repetidas. Sobrecarga só acontece com confirmação explícita do jogador.
- Os NPCs trabalham em passos de 5 minutos alinhados ao relógio, em dias úteis e dentro da própria jornada. Hora extra de NPC existe como regra explícita e está desligada.
- O resultado usa o D20 operacional (`MotorD20.previa_ator` e `MotorD20.calcular`) e a qualidade de `QuadroSprint.aplicar_resultado`. Cada tentativa tem id próprio e fica em `trabalho.equipe.rolagens`.
- Revisões e impedimentos se resolvem sozinhos depois de uma espera configurável, e falhas repetidas terminam em entrega com bugs, para a sprint não travar.
- Trabalho executado por NPC não dá XP técnico ao jogador. Se o jogador retoma um card começado pela equipe, recebe só a parte que faltava.
- A recompensa de liderança é registrada e não é aplicada (`lideranca.aplicar = false`).
- Cards da equipe entram no quadro existente, na mesma sprint de cinco dias corridos e no mesmo ciclo de deploy e refinamento. Não há novo limite de refinamento nem descarte de backlog.
- O desempenho individual ignora os cards da equipe. O desempenho da equipe é um indicador separado.
- Um card do jogador delegado guarda a marca `proprio` e volta a ser do jogador em qualquer caminho que o devolva ao quadro sem entrega (`Equipe.liberar`). `progresso_equipe` permanece.
- Card próprio delegado e pendente no fim da sprint continua contando na meta e no desempenho individual (`Equipe.fora_da_meta`). A escolha impede que delegar sirva para escapar da meta. Entregue pelo NPC, o card passa a contar só para a equipe. Enquanto delegado, ocupa a capacidade do NPC no planejamento seguinte.
- Os oito eventos de equipe usam `EventosDinamicos` e a rolagem de `RpgSocial`. Com `rpg_social_v1` desligada, a mesma fórmula social é usada e o resultado fica só no evento. Cada opção exige uma permissão do cargo.
- A interface é um painel dentro do expediente (`ui/painel_equipe.gd`). Nenhum app novo no celular.
- Dados opcionais em `trabalho.equipe` e nos cards. Schema 17, sem migração. `Game.executar_equipe` desfaz a mudança se a gravação falhar.

## Fora deste lote

Contratação, folha salarial própria, abertura de empresas, AbreFácil, múltiplos contratos e minigames do 6F. Aprovar aumento registra a decisão no integrante, sem valor salarial.

## Detalhe

[Responsabilidades e equipe](../../gameplay/responsabilidades-equipe.md).
