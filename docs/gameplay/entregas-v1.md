# Sprint, deploy, rollback e sustentação V1

Lote 3 de Carreira e Produção V1, em 2026-12-27. **Implementado, CANDIDATA A ACEITE VISUAL/FUNCIONAL.** Decisões no [ADR 0030](../decisions/v1/0030-entregas-deploy-rollback.md).

A flag `feature_flags.entregas_v1`, em `data/carreira/d20_v1.json`, vem ligada desde 2026-12-27, a pedido do proprietário, e é independente de `piloto_d20`. Para desligar, defina a flag como `false` nesse arquivo. Com ela desligada, é possível ativar somente numa sessão:

```bash
godot --path . -- --entregas-v1
```

Com a flag ligada, o quadro do expediente mostra **Release e sustentação**. Desligada, o quadro mantém o card anterior **Deploy da sprint**. Uma sprint de save antigo que já concluiu esse card termina pela regra anterior.

| Arquivo | Uso |
|---|---|
| `core/releases.gd` | Estados, releases, estratégias, produção, rollback e sustentação. |
| `data/expediente_v2/entregas_v1.json` | Cenários, estratégias, tempos, energia, limites, atividades e textos. |
| `autoload/game.gd` | `executar_entrega`: executa e grava; desfaz o estado se a operação ou a gravação falhar. |
| `ui/painel_entregas.gd` | Telas de resumo, preparação, rolagem, resultado, rollback, sustentação e histórico. Estende `ui/painel_d20.gd` e usa a arte D20 V1. |

## 3A — Sprint e estados da release

Novas sprints duram cinco dias corridos ([ADR 0033](../decisions/v1/0033-sprint-cinco-dias-corridos.md)). Os dias restantes dessas sprints também são corridos.

As estimativas Fibonacci continuam: 1 ponto = 4 horas, 2 = 1 dia, 3 = 2 dias, 5 = 3 dias, 8 = 4 dias, 13 = 5 dias e 21 = uma sprint. Respostas corretas, parciais e incorretas, bugs, retrabalho e XP seguem o [ADR 0025](../decisions/v1/0025-expediente-v2.md).

O resumo mostra pontos planejados, concluídos, restantes e de retrabalho; bugs abertos, corrigidos e em produção; dias restantes; e o estado da release. Ao concluir todas as atividades planejadas, o jogador pode preparar a release. A sprint continua até o fim do seu calendário, antes e depois da publicação.

- **Preparar release**: 10 minutos e 1 de energia. A release passa para em preparação.
- **Confirmar estratégia**: a release fica pronta para deploy. A produção ainda não mudou.
- **Publicar**: rola o D20. Só o sucesso publica a versão.

`Releases.TRANSICOES` define as transições permitidas:

| Estado | Pode ir para |
|---|---|
| `em_desenvolvimento` | `em_preparacao` |
| `em_preparacao` | `pronta_para_deploy`, `em_desenvolvimento` |
| `pronta_para_deploy` | `em_preparacao`, `deploy_em_andamento`, `em_desenvolvimento` |
| `deploy_em_andamento` | `publicada`, `falha_publicacao` |
| `falha_publicacao` | `em_preparacao` |
| `publicada` | `rollback_em_andamento`, `em_sustentacao` |
| `em_sustentacao` | `rollback_em_andamento` |
| `rollback_em_andamento` | `rollback_concluido`, `em_sustentacao` |
| `rollback_concluido` | nenhum; uma release corretiva recebe outro id |

Os nove estados foram mantidos porque cada um permite operações diferentes. `deploy_em_andamento` e `rollback_em_andamento` ficam persistidos quando a daily interrompe a operação; nos demais casos, a operação termina na mesma ação. Adiar, investigar e ampliar a exposição ficam registrados sem criar estados adicionais. Mudar o escopo de uma release pronta devolve-a para em preparação.

Cada release tem id único, versão, contrato, empresa, sprint, cenário, escopo, tickets, bugs conhecidos, tentativas, histórico de transições e referência à versão anterior. A produção inicial do contrato é `v1.0.0`. A primeira release da sprint N é `v1.N.0`; as corretivas são `v1.N.1`, `v1.N.2` e assim por diante. Tickets concluídos e não publicados, ou revertidos, entram na release da sprint seguinte.

## 3B — Estratégias, deploy e rollback

Os cenários se alternam por sprint: monólito com três instâncias, servidor único, microsserviços com ambientes paralelos e sistema legado com migração irreversível. O cenário é copiado para a release quando ela é criada.

| Estratégia | Tempo | Exposição |
|---|---|---|
| Deploy direto | 15 min | 100% |
| Rolling update | 40 min | Primeiro lote com 34%, 25% ou 50%, conforme o cenário; ao concluir, 100% |
| Canary | 50 min | 10%, até o jogador ampliar |
| Blue-green | 45 min | 100%, com troca para o ambiente paralelo |
| Feature flags | 35 min | 25% ou 20% para a primeira funcionalidade; defeitos das outras afetam 100% |
| Adiar publicação | 5 min | 0% de nova exposição; sem rolagem, disponível no dia seguinte |

O servidor único permite somente deploy direto e adiamento. Blue-green só existe nos microsserviços. Ampliar a exposição de canary ou feature flags leva 15 minutos.

Deploy e rollback usam `MotorD20` com a habilidade DevOps da Evolução: `floor(habilidade / 10)`, −2 com energia abaixo de 30, −2 com estresse a partir de 80, 1 natural como falha crítica e 20 natural como sucesso crítico. A dificuldade do deploy é 11, mais 1 quando há migração. Cada estratégia soma os modificadores do catálogo conforme compatibilidade de versões, migração, cobertura de testes, capacidade de rollback, monitoramento, dívida técnica, complexidade e bugs. Dívida a partir de 3 e bugs conhecidos dão −1 cada; manual do time lido, recuperação e code review dão +1 cada. A interface mostra a probabilidade calculada pelo motor, separada da exposição.

`Game.executar_entrega` grava a rolagem e as consequências antes da animação. Cada tentativa tem id único. A revisão enviada pela interface impede que um clique repetido execute outra ação.

| Resultado do deploy | Efeito |
|---|---|
| Sucesso ou sucesso crítico | Publica a versão e os bugs que ela contém. O crítico não corrige bugs. |
| Falha | Para antes da produção. A versão ativa não muda. Investigar leva 15 minutos. |
| Falha crítica | Para nos testes finais, antes da produção, e dá +2 de estresse. Investigar leva 30 minutos. |

Deploy e rollback consomem 3 de energia. Depois de investigar, o jogador escolhe novamente a estratégia e faz uma nova tentativa independente, com +1. Limite: 3 tentativas de deploy por release por dia e 2 de rollback por dia.

Bugs conhecidos impedem a publicação normal. `Releases.autorizar_publicacao_excepcional(s, release_id, origem, motivo)` registra uma autorização para a lista atual de bugs. Se essa lista mudar, a autorização deixa de valer. Com `eventos_v1` ligada, o PO pode autorizar essa publicação; a autorização negociada limita a publicação a canary ou feature flags. Ver [eventos V1](eventos-v1.md).

A produção registra versão ativa, versão anterior, estratégia, resultado, bugs publicados e exposição inicial e atual. Corrigir um bug já publicado remove o defeito da produção somente quando uma release corretiva é publicada.

### Rollback

O rollback é bloqueado sem versão anterior, com migração irreversível, com dados incompatíveis ou sem suporte da infraestrutura. Nesses casos, a tela orienta hotfix ou publicação de uma correção à frente.

A dificuldade é 10, mais 2 se o serviço estiver degradado. Blue-green leva 15 minutos e dá +2; canary e feature flags levam 20 minutos e dão +1; deploy direto leva 30 minutos; rolling update leva 35. Monitoramento, documentação e investigação dão +1 cada; migração reversível dá −2; dívida a partir de 2 dá −1.

Um rollback bem-sucedido restaura a produção anterior e a exposição dos defeitos dela, preserva releases, tentativas, tickets concluídos e XP, e mantém os bugs da versão revertida. A próxima publicação exige corrigir esses bugs ou, se a reversão ocorreu sem bugs registrados, a ação **Corrigir causa** (30 minutos). Um rollback malsucedido mantém a versão atual e exige investigação; a falha crítica também deixa o serviço degradado e dá +2 de estresse. A produção restaurada não permite outro rollback para uma versão ainda mais antiga.

## 3C — Sustentação e atividades complementares

Depois de concluir as atividades planejadas, o jogador pode fazer até quatro atividades complementares por sprint, cada uma no máximo uma vez.

| Atividade | Tempo | Disponibilidade e efeito |
|---|---|---|
| Code review | 30 min | Antes da publicação; +1 no próximo deploy |
| Refatoração | 45 min | Com dívida técnica; reduz 1 |
| Documentação | 30 min | +1 nos rollbacks da sprint |
| Correção de bugs | 90 min | Com bug aberto no quadro; abre o desafio existente |
| Monitoramento | 30 min | Com uma release do jogador em produção; ativa o monitoramento na sprint |
| Revisão de testes | 40 min | Com cobertura abaixo de 100%; aumenta 20 pontos |
| Ajuda a colegas | 30 min | Ativa a ajuda existente para o próximo bloco de trabalho do dia |
| Refinamento de backlog | 30 min | Reduz em 1 a complexidade da próxima release |

As atividades complementares, exceto a correção de bugs, consomem 2 de energia. Deploy, rollback, repetição da animação e atividades complementares não concedem XP novo. A correção de bugs segue as regras existentes do card.

## Tempo e reuniões

As ações usam `Trabalho.gastar_tempo_entrega`, que chama a mesma função de tempo das outras ações do expediente. A ação precisa caber no expediente, contando a daily. Se cruzar a daily, o painel fecha, a reunião é convocada e o efeito espera o fim da reunião e o restante do tempo. O resultado do D20 já registrado é mantido. Se o expediente terminar com uma operação interrompida, ela é concluída uma vez com o mesmo resultado. O painel pausa o relógio durante as decisões. A animação não altera o tempo simulado e respeita `Settings.reduzir_movimento`.

## Persistência

Os dados ficam no campo opcional `trabalho.entregas`, criado somente com a flag ligada. O schema continua 17. Na troca de contrato, os dados anteriores vão para `trabalho.entregas_anteriores`. Todas as entidades novas guardam `contrato_id` e `empresa_id`; continua existindo um único contrato ativo. Desligar a flag preserva os dados salvos.

## Validação

Ver [testes](../technical/testing.md). Evidências por sublote em `_arquivo_local/relatorios_validacao/entregas_v1/`.

## Continuidade e energia (ADR 0039, candidato)

Com `continuidade_v1`, cada ciclo de refinamento abre uma nova release na mesma sprint por `Releases.abrir_ciclo`. Os custos de energia vêm de `data/expediente_v2/continuidade_v1.json`, o rollback custa 8 e entregas podem ocorrer em hora extra. Ver [Continuidade do expediente](continuidade-expediente.md).
