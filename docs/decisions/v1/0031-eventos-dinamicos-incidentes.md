# ADR 0031 — Eventos dinâmicos e incidentes

| Campo | Valor |
|---|---|
| Identificador | ADR-0031 |
| Versão de destino | V1 |
| Data | 2026-12-27 |
| Status da decisão | Sistema solicitado pelo proprietário. Tabela de confiança, reputação e estresse APLICADA desde a revisão de 2026-12-28 (Lote 5). |
| Status de execução | IMPLEMENTADA, CANDIDATA A ACEITE VISUAL/FUNCIONAL |
| Aceite visual | PENDENTE |
| Relacionados | [0003](../0003-persistencia-versionada.md), [0025](0025-expediente-v2.md), [0029](0029-motor-d20.md), [0030](0030-entregas-deploy-rollback.md) |

## Contexto

A daily tinha respostas fixas, e o expediente não apresentava mudanças de escopo nem incidentes derivados dos bugs publicados. O lote 3 registrou releases, exposição e bugs em produção, permitindo criar esses eventos sobre os dados existentes.

## Decisão

- Criar `core/eventos_dinamicos.gd` e o catálogo `data/expediente_v2/eventos_v1.json`.
- Gerar incidentes somente a partir de bugs publicados, expostos e não corrigidos, referenciando os bugs e as releases existentes.
- Publicar hotfix e roll-forward como releases corretivas e reutilizar o rollback de `Releases`.
- Usar `MotorD20` nas ações operacionais incertas. Decisões de negociação são determinísticas. Uma decisão tecnicamente incorreta não resolve o incidente, independentemente do dado.
- Limitar a frequência a 2 eventos por dia, com intervalo de 120 minutos, além da daily.
- Congelar o relógio nas decisões obrigatórias.
- Usar a flag `eventos_v1`, dependente de `entregas_v1`. Começou desligada para validação e foi ligada por padrão em 2026-12-27, a pedido do proprietário.
- Guardar dados opcionais em `trabalho.eventos_dinamicos`, mantendo o schema 17.
- Registrar indicadores para os lotes futuros e guardar as alterações propostas de confiança, reputação e estresse sem aplicá-las.

Detalhes em [eventos V1](../../gameplay/eventos-v1.md).

## Diferenças em relação às regras anteriores

| Regra anterior | Com `eventos_v1` ligada |
|---|---|
| A daily apresentava respostas fixas | A daily apresenta um assunto e respostas conforme o contexto |
| O escopo da sprint não mudava por solicitação do PO | O PO pode adicionar atividades, alterar escopo e mover atividades não iniciadas |
| Nenhum evento autorizava publicação excepcional | O PO pode autorizar publicação com bugs conhecidos, inclusive com exposição limitada |
| Bugs publicados não geravam incidentes | Bugs publicados e expostos geram incidentes de P0 a P3 |

Com a flag desligada, valem as regras anteriores.

## Revisão 2026-12-28 — regras finais do Lote 4

Pedido do proprietário no Lote 5 ("Finalizar a validação do Lote 4").

- A tabela de balanceamento apresentada passa a ser a configuração inicial (`aplicar_balanceamento: true`). Cada decisão aplica confiança, estresse e reputação uma vez, quando é registrada. O item em `balanceamento_pendente` ganha `id`, `aplicado: true` e `efetivo` (o que de fato mudou depois dos limites). A revisão do estado continua impedindo que um clique repetido registre de novo; salvar e carregar não reaplica.
- A reputação passa a existir no contrato atual, em `trabalho.eventos_dinamicos.reputacao`, começando em 50. Estados antigos sem o campo leem 50 (`EventosDinamicos.reputacao_atual`).
- Confiança, estresse e reputação ficam entre 0 e 100.
- Recompensa sem incentivo a criar bugs: abrir um incidente custa o mesmo que resolvê-lo rende (`abertura_incidente` no JSON). P0/P1: confiança −2, estresse +1, reputação −1. P2/P3: confiança −1, estresse +1. Se a severidade piora para P0/P1, cobra só a diferença, uma vez. Abrir e resolver nunca dá saldo positivo. Os valores de abertura são PROPOSTOS; a tabela de resolução é a aprovada.
- Consequências pelo resultado real: falha e falha crítica continuam usando as linhas de falha da tabela, nunca a de sucesso.
- Incidente P0/P1 não é descartado pelo limite diário: com um bug em produção que nasceria P0/P1, os limites `por_dia` e `intervalo` não bloqueiam o incidente, e outros eventos esperam. O limite de incidentes abertos e a janela de horário continuam valendo.
- Energia, estresse fora da tabela e XP não mudaram.
- Testes: os dois asserts de `test_eventos_dinamicos.gd` que exigiam "proposta não aplicada" passaram a conferir a soma do que foi aplicado (a regra mudou). Novo `tests/test_eventos_lote4_final.gd` com 9 testes.

## Alternativas

- Criar entidades próprias para bugs de incidentes: descartado porque duplicaria os bugs das releases.
- Sortear eventos a cada atualização: descartado porque salvar e carregar poderia mudar ou repetir eventos.
- Aplicar imediatamente mudanças de confiança, reputação e estresse: descartado até a aprovação da proposta.

## Consequências e compatibilidade

Saves existentes continuam válidos. O histórico cresce durante o contrato e é arquivado na troca de contrato. O jogo continua com um contrato ativo.

## Pendências

Aceite visual e funcional, aprovação do balanceamento, decisão sobre ativar a flag e testes em Android e iOS. Evolução das empresas, promoções e múltiplos contratos não fazem parte deste lote.
