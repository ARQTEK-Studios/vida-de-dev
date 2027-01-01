# ADR 0028 — Carreira V1: cargos e compatibilidade técnica

| Campo | Valor |
|---|---|
| Identificador | ADR-0028 |
| Versão de destino | V1 |
| Data | 2026-12-27 |
| Status da decisão | CONFIRMADA pelo proprietário quanto ao bloqueio, às equivalências e ao desenvolvimento dos sete cargos novos. Balanceamento PROPOSTO. |
| Status de execução | IMPLEMENTADA, CANDIDATA A ACEITE VISUAL/FUNCIONAL |
| Aceite visual | PENDENTE |
| Relacionados | [0003](../0003-persistencia-versionada.md), [0013](../0013-linkadao-v1.md), [0015](0015-progressao-origens-e-atributos.md), [0017](0017-recrutamento-entrevista-e-estagio.md) |

## Contexto

A especificação Carreira e Produção V1 pede dez cargos, elegibilidade pelas habilidades da Evolução e senioridade por contrato. O Linkadão permitia qualquer candidatura, e o feed gerava apenas júnior, pleno e sênior. Na primeira entrega, o bloqueio ficou desligado e os cargos novos ficaram somente no catálogo, aguardando aprovação. O proprietário aprovou a continuidade em 2026-12-27.

## Decisão

- Catálogo em `data/carreira/cargos_v1.json`, conteúdo dos cargos novos em `data/carreira/conteudo_cargos_v1.json`, leitura em `core/catalogo_cargos.gd`, regras em `core/carreira.gd`, apresentação em `ui/linkadao/requisitos_carreira_v4.gd`.
- A Evolução (`GameState.progressao`) é a fonte oficial de conhecimento técnico. As habilidades técnicas são Front-end, Back-end, DevOps, IA e QA. Não há atributo novo nem conversão de `s.stacks`.
- O bloqueio fica em `ProcessoSeletivo.candidatar`, ponto comum de todas as candidaturas, e está ativo (`exigir_requisitos: true`). Todas as vagas continuam visíveis. O nível geral não bloqueia. Candidaturas anteriores e contratos existentes são preservados. A interface informa as habilidades que faltam. Esta decisão altera o ADR 0013.
- Requisitos configuráveis por cargo, especialidade e empresa. Nenhuma empresa tem ajuste inicial.
- Equivalências: Mobile usa Front-end como principal e Back-end e QA como complementares; Full Stack usa Front-end e Back-end como principais; Ciência de Dados usa IA como principal e Back-end e QA como complementares; Engenharia de Dados usa Back-end como principal e DevOps e IA como complementares.
- A matriz completa é apresentada como proposta antes de consolidar o balanceamento.
- Estagiário, Especialista, Tech Lead, Arquiteto de Software, Principal Engineer, Engineering Manager e CTO têm salário, processo seletivo, entrevistas e atividades próprios. Cada um tem uma feature flag, inicialmente desligada. Um cargo sem conteúdo completo não entra no feed.
- A senioridade é lida de cada contrato e da candidatura que o originou. Não há campo novo nem migração; o schema continua 16.
- O detalhe da vaga mostra as habilidades técnicas em um resumo na última seção, somente com os valores exigidos. As responsabilidades ficam no início do detalhe. Quando a candidatura está bloqueada, o motivo aparece logo após o resumo da vaga.

Detalhes, tabelas e demonstração de alcance: [Carreira V1](../../gameplay/career-v1.md).

## Alternativas

- **Liberar todos os cargos novos de uma vez.** Descartada para permitir liberação gradual e avaliação do balanceamento.
- **Gravar a senioridade em todos os contratos.** Exigiria migração sem acrescentar informação, porque os dados já existem.
- **Converter automaticamente as stacks antigas.** Depende de uma estratégia aprovada.

## Consequências

O jogador precisa desenvolver as habilidades técnicas para se candidatar a uma vaga nova. Todas as 90 combinações de cargo e especialidade são alcançáveis em uma partida nova de qualquer origem.

Múltiplos contratos são a experiência final desejada, mas continuam como [proposta de migração](../../architecture/multiple-contracts-proposal.md). A [transição das stacks antigas](../../gameplay/legacy-stacks-transition.md) e o [lote 2, motor D20](../../architecture/d20-proposal.md), também aguardam aprovação.

## Reversão

Desligar `exigir_requisitos` libera novamente as candidaturas por habilidade. Desligar uma feature flag impede novas candidaturas ao cargo correspondente. Nenhum save precisa ser convertido.

## Revisão 2026-12-27 (2) — candidatura livre e compatibilidade técnica

Decisão do proprietário: **revogado o bloqueio de candidaturas por habilidades técnicas.** O jogador pode se candidatar a qualquer vaga disponível, independentemente do nível geral ou dos pontos nas habilidades. A liberdade de candidatura do [ADR 0013](../0013-linkadao-v1.md) volta a valer.

- **Nada bloqueia por habilidade.** O CTA "Candidatar-se" fica habilitado. Continuam só as restrições que já existiam: candidatura duplicada, espera de 30 dias após reprovação ou prazo perdido, vaga encerrada e cargo ainda não liberado por feature flag. A chave `exigir_requisitos` foi removida de `data/carreira/cargos_v1.json`; `Carreira.motivo_bloqueio` só recusa cargo indisponível.
- **Compatibilidade técnica** substitui elegibilidade (`Carreira.avaliar`): percentual = soma de max(0, min(atual, exigido) − 1) ÷ soma de max(0, exigido − 1) nas cinco habilidades da Evolução. Faixas em `cargos_v1.json → compatibilidade.faixas` (valores propostos e ajustáveis):

| Faixa | Compatibilidade | Segundos por pergunta | Ajudas no teste | Nota mínima | Nervosismo inicial |
|---|---|---|---|---|---|
| Normal | 100% | 0 | todas | +0 pp | +0 |
| Moderada | 75 a 99% | −3 | metade | +5 pp | +5 |
| Alta | 50 a 74% | −6 | um quarto | +10 pp | +10 |
| Muito alta | abaixo de 50% | −9 | nenhuma | +15 pp | +15 |

  A nota mínima tem teto de 100%. O tempo continua com o piso de 12 s. A faixa é registrada na candidatura no envio (`compatibilidade`, `dificuldade`), sem nova versão de save.
- **Fluxo mantido:** candidatura → análise (resposta da empresa) → teste técnico → entrevista → avaliação final → proposta ou reprovação. Por decisão do proprietário, o teste continua eliminando por desempenho (ADR 0017); a falta de habilidade nunca elimina antes da avaliação final.
- **Avaliação final** (`ProcessoSeletivo.registrar_entrevista`): teste já aprovado, impressão mínima do cargo e habilidades exigidas, relidas da Evolução no momento da decisão. Sem as habilidades não há proposta, mesmo com teste e entrevista perfeitos. Ter todas as habilidades não garante aprovação.
- **Reprovações satíricas** em `data/carreira/reprovacoes_v1.json` (`CatalogoReprovacoes`), por motivo real (teste, entrevista, habilidades, entrevista e habilidades), cargo e especialidade. A frase é fixa por candidatura, vai para a mensagem do RH junto com o motivo factual e aparece no card e no fim da entrevista. Só texto: não altera a decisão.
- **Interface:** o detalhe da vaga mostra "Compatibilidade técnica", o percentual com um comentário, a dificuldade estimada, cada habilidade com valor atual e exigido e a nota mínima do teste ajustada.
- **Preservado:** candidaturas enviadas antes desta revisão não têm o registro de compatibilidade, então seguem a regra de quando foram feitas (sem dificuldade extra nem avaliação final técnica). Contratos existentes não mudam. Nenhum atributo, habilidade ou sistema de Evolução novo.
- **Testes:** os testes de bloqueio de `test_carreira.gd` e `verificar_carreira.gd` foram substituídos pelos de candidatura livre; novo `test_compatibilidade_carreira.gd` cobre os critérios de aceite.

Aceite: PENDENTE.

## Revisão 2026-12-27 (3) — finalização do lote 1

O proprietário aprovou as regras funcionais do lote 1 com orientações finais.

- A compatibilidade anterior não descontava o valor base 1. Agora desconta 1 de cada habilidade atual e exigida, mantendo a razão entre as somas. Com todos os requisitos iguais a 1, a compatibilidade é 100%.
- Se faltar algum requisito, o percentual exibido é no máximo 99%. Candidaturas já enviadas mantêm a faixa registrada no envio.
- Limites mantidos: mínimo de 12 segundos por pergunta e nota mínima de até 100%. Quem acerta todas as perguntas passa no teste, se responder dentro do tempo.
- O erro de parse de `tests/verificar_introducao.gd` vinha da ausência de `CatalogoReprovacoes` no cache de classes do Godot. `core/processo_seletivo.gd` e `ui/celular_v4/status_candidatura_v4.gd` passaram a carregar o catálogo por caminho explícito.
- As 41 frases de `data/carreira/reprovacoes_v1.json` e a seleção por motivo foram preservadas. A candidatura continua livre.
- Alvos de toque menores que 44 px registrados em [pendências](../../roadmap/known-issues.md) para futura adequação mobile.

## Nota 2026-12-27 — apresentação do D20

O lote 2 recebeu a apresentação do pacote D20 V1, conforme o [ADR 0029](0029-motor-d20.md). As regras de carreira, candidatura e habilidades deste ADR permanecem as mesmas.

## Revisão 2027-01-01 — posição da compatibilidade no detalhe

Aprovada pelo proprietário (ARQ-77, item 2). O painel de compatibilidade técnica saiu da última seção do detalhe e passou a vir logo após o resumo da vaga (e do motivo de bloqueio, quando houver), antes das responsabilidades, para ficar visível ao abrir a vaga. Só a ordem mudou: o conteúdo e as regras são os mesmos.
