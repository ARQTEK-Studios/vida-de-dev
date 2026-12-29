# Eventos dinâmicos e incidentes V1

Lote 4 de Carreira e Produção V1, em 2026-12-27. **Implementado, CANDIDATO A ACEITE VISUAL/FUNCIONAL.** Decisões no [ADR 0031](../decisions/v1/0031-eventos-dinamicos-incidentes.md).

A flag `feature_flags.eventos_v1`, em `data/carreira/d20_v1.json`, vem ligada desde 2026-12-27, a pedido do proprietário. Ela depende de `entregas_v1`. Para desligar, defina a flag como `false` nesse arquivo. Com ela desligada, é possível ativar as duas somente numa sessão:

```bash
godot --path . -- --eventos-v1
```

| Arquivo | Uso |
|---|---|
| `core/eventos_dinamicos.gd` | Geração, contexto, decisões, mudanças de escopo, investigação e resolução de incidentes. |
| `data/expediente_v2/eventos_v1.json` | Catálogo de eventos, condições, pesos, opções, tempos, limites, perfis de empresa e proposta de balanceamento. |
| `core/releases.gd` | Releases corretivas, rollback existente e autorização de publicação com bugs. |
| `core/trabalho.gd` | Integração com o expediente, a daily, a troca de sprint e a troca de contrato. |
| `autoload/game.gd` | Pausa automática e `executar_evento_dinamico`, que grava a ação e restaura o estado se a gravação falhar. |
| `ui/controlador_eventos.gd` | Abre os eventos no trabalho, em casa e no celular. |
| `ui/painel_eventos.gd` | Lista, detalhes, investigação, previsão e resultado do D20, histórico e indicadores. Estende `ui/painel_entregas.gd`. |
| `ui/videochamada_trabalho.gd` | Daily contextual. As reuniões com PO e gestor usam a mesma `VideochamadaV3`. |

## 4A — Motor e catálogo

Cada evento guarda um contexto com empresa, cargo, nível, sprint, prazo, pontos, release, produção, bugs e infraestrutura. O perfil da empresa define a quantidade simulada de usuários, a criticidade e o peso dos pedidos do PO. Empresas sem perfil explícito recebem um perfil estável pelo seu identificador. Cargos sêniores, tech lead e especialista aumentam o peso das reuniões com o gestor; a stack DevOps aumenta o peso do evento de ambiente. Esses perfis não alteram a evolução das empresas.

A escolha é determinística a partir da semente da partida, do contrato, do dia e da sequência de eventos. Incidentes de produção têm prioridade.

- No máximo 2 eventos por dia, com 120 minutos entre eles. A daily não entra nesse limite. Incidente que nasceria P0/P1 não é bloqueado por esse limite (revisão de 2026-12-28).
- Os eventos surgem a partir de 90 minutos depois do início do expediente e até 90 minutos antes do fim.
- Não surgem durante a daily, um desafio técnico ou uma ação interrompida.
- Só há um evento comum aberto por vez, mas um incidente ainda pode surgir. No máximo 2 incidentes ficam abertos.
- Cada evento comum ocorre uma vez por sprint. A daily não repete o mesmo assunto específico no dia seguinte.
- **Cumprir restante** para no próximo horário em que um evento pode surgir.
- Eventos comuns sem decisão expiram no fim do expediente. Incidentes continuam abertos nos dias seguintes.

Catálogo: solicitação emergencial do PO, mudança de escopo, pedido do PO para publicar com bugs conhecidos, reunião com o gestor sobre prazo, reunião com o gestor sobre qualidade, ambiente de homologação instável, atualização de dependência, conflito de integração, cinco assuntos de daily e incidente em produção.

As reuniões com PO e gestor e os incidentes P0 e P1 congelam o relógio até uma decisão. No incidente, o jogador pode escolher **Atender depois**, liberando o relógio; o incidente continua na lista **Eventos**. Eventos técnicos opcionais podem ficar sem atendimento.

## 4B — Dailys, PO e gestores

A daily escolhe o assunto de maior peso entre os disponíveis: incidente, bugs, prazo, acompanhamento da release ou planejamento do dia. As respostas podem mover uma atividade para a próxima sprint, ativar ajuda do time, dar +1 ao próximo deploy, ativar o monitoramento ou aumentar a dívida técnica. A duração e o horário da daily continuam os mesmos.

Todas as solicitações do PO permitem aceitar, negociar, recusar ou propor uma alternativa:

| Solicitação | Aceitar | Negociar | Recusar | Alternativa |
|---|---|---|---|---|
| Emergencial | Adiciona atividade de 3 pontos | Move uma atividade não iniciada para a próxima sprint e adiciona a solicitação de 3 pontos | Registra a solicitação para a próxima sprint | Adiciona versão reduzida de 1 ponto |
| Mudança de escopo | Aumenta a estimativa da atividade para o próximo valor Fibonacci, até 21 | Registra mudança de 2 pontos para a próxima sprint | Mantém os requisitos | Adiciona ajuste separado de 1 ponto |
| Publicar com bugs conhecidos | Autoriza a publicação dos bugs atuais | Autoriza somente canary ou feature flags que exponham no máximo 50% dos usuários, sem permitir ampliar a exposição | Mantém o bloqueio da publicação | Revisa os testes em 30 minutos e aumenta a cobertura em 10; os bugs continuam exigindo correção |

O gestor pode pedir replanejamento quando há trabalho pendente e restam até 2 dias corridos nas sprints novas (até 4 dias nas sprints anteriores). Também pode propor cards de refatoração (2 pontos) ou code review (1 ponto) quando há dívida técnica ou bugs. Os novos cards usam o quadro e os desafios existentes.

As opções não indicam qual é a correta. Uma opção indisponível mostra o motivo, como uma atividade que já foi iniciada.

## 4C — Incidentes

Um incidente referencia um bug existente na produção. Só são elegíveis bugs com exposição maior que zero e ainda não corrigidos. Cada bug tem no máximo um incidente aberto. Um incidente encerrado só volta se um rollback reintroduzir o defeito.

A severidade soma pontos:

| Fator | Pontos |
|---|---|
| Impacto: quantidade de defeitos | 1 com menos de 2; 2 com 2 a 9; 3 com 10 ou mais |
| Usuários expostos | 0 abaixo de 20%; 1 a partir de 20%; 2 a partir de 40%; 3 a partir de 75% |
| Criticidade | 2 para a primeira funcionalidade da release ou para empresa de operação crítica; 1 para as demais |
| Duração em horário de trabalho | 0 abaixo de 120 minutos; 1 a partir de 120; 2 a partir de 360 |

Com 8 pontos ou mais, o incidente é **P0**, indisponibilidade crítica, desde que haja pelo menos 10 defeitos e 50% de exposição; sem essas condições, fica em P1. Com 6 ou 7 pontos é **P1**, impacto relevante; com 4 ou 5, **P2**, funcionalidade degradada; abaixo disso, **P3**, problema localizado. A severidade é recalculada enquanto o incidente está aberto.

O jogador vê os sintomas e consulta logs (10 minutos) e métricas (10 minutos). Os logs mostram bug, funcionalidade, versão, migração, infraestrutura e compatibilidade com a versão anterior. As métricas mostram exposição, usuários afetados, criticidade e duração. A resolução exige consultar os logs.

| Estratégia | Disponibilidade | Tempo e dificuldade | Efeito do sucesso |
|---|---|---|---|
| Hotfix | Sempre, depois dos logs | 40 min; dificuldade 12; habilidade da stack | Publica uma release corretiva e corrige o bug |
| Mitigação | Infraestrutura com feature flags; exige métricas | 15 min; dificuldade 10; DevOps | Zera a exposição. O bug continua aberto até uma correção ou rollback |
| Rollback | Versão anterior sem o mesmo bug e rollback permitido pelas regras de releases | Tempo e dificuldade do rollback existente; DevOps | Restaura a versão anterior. O bug revertido precisa ser corrigido antes de uma nova publicação |
| Roll-forward | Correção já feita no quadro, falha anterior de hotfix ou rollback, migração irreversível, dados incompatíveis ou ausência de rollback | 60 min, ou 30 min se a correção já foi feita; dificuldade 11; DevOps | Publica uma nova versão corrigida, preservando os dados atuais |

A opção **Reiniciar e encerrar o chamado** leva 10 minutos, não rola o D20, mantém o incidente aberto e aumenta a dívida técnica em 1.

Uma falha no D20 mantém o incidente e exige nova investigação. A falha crítica também aumenta a dívida técnica em 1. São permitidas 3 tentativas de resolução por incidente por dia. Reverter uma release corretiva reabre o bug que ela havia corrigido. Uma correção de incidente publicada em uma sprint posterior preserva a release atual dessa sprint.

## D20 e recompensas

As ações operacionais incertas usam `MotorD20`. Dívida técnica a partir de 3 dá −1; cobertura de testes a partir de 80% dá +1. Nos incidentes, monitoramento ativo, correção já concluída no quadro (+2 no hotfix), métricas analisadas (hotfix e mitigação) e apoio combinado na daily também podem somar modificadores.

As atividades técnicas elegíveis mantêm 50 XP por ponto, uma única vez. Os cards de refatoração e code review criados pelo gestor têm desafio técnico e pontos válidos, e seguem essa regra. Deploy, rollback, monitoramento, investigação e correções de bugs não geram XP adicional por este sistema.

## Indicadores e proposta de balanceamento

`trabalho.eventos_dinamicos.indicadores` registra eventos, decisões em reuniões e eventos comuns, respostas ao PO, incidentes, incidentes resolvidos, incidentes P0 e P1, tempo até resolver incidentes, transparência, colaboração e riscos assumidos. Esses indicadores ainda não causam evolução de empresa nem promoção.

Desde a revisão de 2026-12-28 (regras finais do Lote 4), as alterações abaixo são **aplicadas** uma vez por decisão e ficam registradas em `balanceamento_pendente` com `aplicado: true` e o valor `efetivo`. Confiança, estresse e reputação ficam entre 0 e 100; a reputação começa em 50 em `trabalho.eventos_dinamicos.reputacao`. Abrir um incidente custa o que resolvê-lo rende (P0/P1: −2/+1/−1; P2/P3: −1/+1/0; piorar para P0/P1 cobra a diferença), então criar bug de propósito nunca compensa. A interface não mostra esses valores antes da escolha.

| Decisão | Confiança | Estresse | Reputação |
|---|---:|---:|---:|
| Aceitar solicitação emergencial | +2 | +3 | 0 |
| Negociar troca | +1 | 0 | +1 |
| Recusar solicitação emergencial | −2 | 0 | 0 |
| Propor versão reduzida | +1 | +1 | +1 |
| Aceitar mudança de escopo | +2 | +2 | 0 |
| Negociar mudança para a próxima sprint | 0 | 0 | +1 |
| Recusar mudança de escopo | −2 | 0 | 0 |
| Propor ajuste separado | +1 | +1 | +1 |
| Aceitar publicar com bugs | +2 | +2 | −1 |
| Negociar publicação limitada | +1 | 0 | +1 |
| Recusar publicar com bugs | −1 | 0 | +1 |
| Revisar testes antes de publicar | 0 | 0 | +1 |
| Replanejar com o gestor | 0 | 0 | +1 |
| Pedir apoio ao gestor | +1 | 0 | 0 |
| Prometer entrega ao gestor | 0 | +3 | −1 |
| Planejar refatoração ou code review | +1 | 0 | +1 |
| Adiar qualidade | 0 | +1 | 0 |
| Corrigir ambiente, atualizar dependência ou integrar com testes | +1 | 0 | +1 |
| Ampliar testes de dependência | 0 | 0 | +1 |
| Reiniciar ambiente sem verificar | 0 | +1 | 0 |
| Integrar sem testar | 0 | +1 | −1 |
| Resolver incidente P0 ou P1 | +2 | −1 | +1 |
| Resolver incidente P2 ou P3 | +1 | −1 | 0 |
| Falhar na resolução de incidente | 0 | +1 | 0 |
| Falha crítica na resolução de incidente | 0 | +2 | 0 |
| Falhar em evento técnico comum | 0 | +1 | 0 |
| Reiniciar e encerrar o chamado | −1 | +1 | 0 |

A proposta soma +1 de estresse ao aceitar uma solicitação do PO com 13 pontos ou mais restantes. Prometer ao gestor com até 2 dias restantes muda a reputação proposta para −2. As demais opções registram zero. As regras anteriores de confiança, reputação e estresse, incluindo as de rollback, continuam valendo.

## Persistência

Os dados ficam no campo opcional `trabalho.eventos_dinamicos`, criado somente com a flag ligada. O schema continua 17. Na troca de contrato, os dados vão para `trabalho.eventos_dinamicos_anteriores`. Desligar a flag preserva os dados. Cada evento tem id único, e a revisão do estado impede que um clique repetido execute a mesma ação. Se a daily interromper uma ação, o resultado do D20 fica salvo e é aplicado uma vez quando a ação termina. Continua existindo um único contrato ativo.

## Validação

```bash
godot --headless -s tests/rodar_testes.gd
godot --headless -s tests/verificar_eventos.gd
godot -s tests/verificar_eventos.gd -- --capturas
```

Testes em `tests/test_eventos_dinamicos.gd`, com cenários em `tests/apoio_eventos.gd`. Ver [testes](../technical/testing.md). Evidências em `_arquivo_local/relatorios_validacao/eventos_v1/`.

## Continuidade e energia (ADR 0039, candidato)

Com `continuidade_v1`, incidentes e eventos opcionais cobram energia. Decisões obrigatórias de PO e gestor continuam sem custo, e o rollback de incidente custa 8. Com `eventos_v1`, eventos esperam o resultado do ticket e as telas do controlador de jornada, e uma decisão obrigatória sem resposta possível até o fim do expediente expira. Ver [Continuidade do expediente](continuidade-expediente.md).
