# ADR 0030 — Releases, deploy, rollback e sustentação

| Campo | Valor |
|---|---|
| Identificador | ADR-0030 |
| Versão de destino | V1 |
| Data | 2026-12-27 |
| Status da decisão | Ciclo solicitado pelo proprietário. Balanceamento do catálogo PROPOSTO. |
| Status de execução | IMPLEMENTADA, CANDIDATA A ACEITE VISUAL/FUNCIONAL |
| Aceite visual | PENDENTE |
| Relacionados | [0003](../0003-persistencia-versionada.md), [0015](0015-progressao-origens-e-atributos.md), [0025](0025-expediente-v2.md), [0029](0029-motor-d20.md) |

## Contexto

Com o backlog concluído antes do prazo, o quadro criava o card **Deploy da sprint**. O sucesso desse card encerrava a sprint no fim do dia. Não havia release versionada, exposição de usuários nem produção persistente.

## Decisão

- Criar `core/releases.gd` com os nove estados solicitados e transições explícitas.
- Separar conclusão das atividades, preparação da release, publicação e fim da sprint. A sprint mantém seu calendário.
- Usar o catálogo `data/expediente_v2/entregas_v1.json`, com estratégias por cenário.
- Usar exclusivamente `MotorD20` para deploy e rollback, com DevOps da Evolução.
- Separar o resultado operacional da qualidade: publicar não corrige bugs, e uma falha anterior à produção preserva a versão ativa.
- Controlar o ciclo pela flag independente `entregas_v1`. Começou desligada para validação e foi ligada por padrão em 2026-12-27, a pedido do proprietário.
- Guardar dados opcionais em `trabalho.entregas`, mantendo o schema 17.
- Não conceder XP novo. Qualquer recompensa adicional depende de aprovação.

Detalhes em [entregas V1](../../gameplay/entregas-v1.md).

## Diferenças em relação às regras anteriores

| Regra anterior | Com `entregas_v1` ligada |
|---|---|
| O card **Deploy da sprint** aparecia quando atividades e bugs terminavam | A release pode ser preparada quando todas as atividades planejadas terminam |
| O deploy bem-sucedido encerrava a sprint no fim daquele dia | A sprint termina no prazo original |
| O deploy era um desafio de pergunta | Deploy e rollback usam o D20 |

Com a flag desligada, valem as regras anteriores.

## Alternativas

- Agrupar os estados em andamento com outros estados: descartado porque uma interrupção pela daily precisa persistir a operação.
- Criar um campo de primeiro nível no save: exigiria migração. O campo opcional dentro de `trabalho` segue o modelo do quadro de sprint.
- Reutilizar o piloto D20: a exposição do piloto pertence ao protótipo. A exposição deste ciclo pertence à release publicada.

## Consequências e compatibilidade

Saves existentes continuam válidos e só recebem os dados novos quando a flag é ligada. O histórico cresce durante o contrato e é arquivado na troca de contrato. Cada entidade guarda contrato e empresa, mas o jogo continua com um contrato ativo.

## Pendências

Aceite visual e funcional, aprovação do balanceamento, decisão sobre ativar a flag e testes em Android e iOS. A publicação excepcional é usada pelos eventos do PO do [ADR 0031](0031-eventos-dinamicos-incidentes.md). Múltiplos contratos, evolução das empresas e promoções não fazem parte deste lote.
