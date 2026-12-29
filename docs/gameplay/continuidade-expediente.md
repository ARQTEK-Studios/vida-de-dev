# Continuidade do expediente, refinamento e energia

Status: **CANDIDATO A ACEITE VISUAL/FUNCIONAL**. [ADR 0039](../decisions/v1/0039-continuidade-expediente-energia.md).

Flag `continuidade_v1` desligada em `data/carreira/d20_v1.json`. Para revisar numa sessão: `godot -- --continuidade-v1`. Com a flag desligada, o jogo mantém o comportamento anterior.

| Parte | Código |
|---|---|
| Ciclo, capacidade, refinamento, backlog e histórico | `core/continuidade_expediente.gd` |
| Custos e bloqueios de energia | `core/energia_atividade.gd` |
| Configuração e textos | `data/expediente_v2/continuidade_v1.json` |
| Gravação do refinamento | `Game.refinar` |
| Interface | `ui/computador_trabalho.gd`, `ui/videochamada_trabalho.gd`, `ui/controlador_jornada.gd`, `ui/painel_entregas.gd`, `ui/painel_eventos.gd`, `ui/convite_daily.gd`, `ui/devlab/devlab.gd` |

## Ciclo de trabalho

Atividades → quadro vazio → release → deploy → refinamento → novas atividades → quadro vazio de novo.

O ciclo só roda com `entregas_v1` e numa sprint de cinco dias corridos. O quadro é considerado vazio quando não há card pendente. A ação aparece dentro da coluna A fazer, sem mudar o layout do expediente.

| Situação | Ação contextual |
|---|---|
| Incidente aberto | Investigar incidente |
| Falha de publicação, rollback ou correção pendente | Continuar recuperação |
| Entregas aguardando publicação | Preparar deploy |
| Release publicada ou sem entrega elegível | Iniciar refinamento |
| Capacidade esgotada com backlog, ou ciclo sem entrega | Só o próximo objetivo |

Release e deploy usam `Releases` e o D20 operacional. `Releases` já tinha mais de uma release por sprint para correções. `Releases.abrir_ciclo` passa a release publicada para sustentação e cria a próxima com versão `v1.<sprint>.<patch>` livre. Tickets já publicados não entram de novo. O histórico de releases continua no painel de entregas, que também mostra o backlog e os tickets concluídos de sprints anteriores (até 200).

A sprint não termina antes do prazo. Tickets criados durante a sprint não derrubam a meta original.

### Capacidade e backlog

A capacidade restante usa os minutos livres de hoje depois do refinamento, menos o almoço se ainda não foi feito, e os dias úteis seguintes da sprint, reservando o tempo da próxima release. A conversão para pontos é a mesma de `QuadroSprint`. Cada ticket também ocupa um bloco de 90 minutos.

O que não cabe vai para o backlog. Não há teto fixo e nenhum ticket é descartado. Na virada da sprint, o backlog entra no quadro seguinte dentro da capacidade dele; o restante continua no backlog. Se houver backlog e capacidade no próximo refinamento, os tickets do backlog entram primeiro. Se eles ocuparem toda a capacidade, nenhum ticket novo é criado.

Com capacidade zero e backlog vazio, a reunião avisa "sem capacidade: tudo vai para o backlog". Depois dela, ou sempre que não houver capacidade e já existir backlog, o quadro mostra o próximo objetivo: o primeiro ticket do backlog e a data de início da próxima sprint. Sem backlog, o objetivo é a própria próxima sprint.

### Contra farm de XP

- Um refinamento por ciclo, identificado por `refinamento:<vínculo>:<sprint>:<ciclo>`.
- O ciclo só é válido se ao menos uma atividade foi concluída desde o refinamento anterior.
- Só entram no quadro tickets que cabem no tempo restante da sprint. Cada ticket consome um bloco de 90 minutos e energia.
- O XP é o normal do expediente e é pago uma vez por ticket. A reunião não dá XP.
- Sem capacidade e com backlog existente, não há outro refinamento. O backlog só rende XP quando for executado.

### Casos sem saída

| Caso | Tratamento |
|---|---|
| Publicação adiada ou limite diário de deploys | Além de Preparar deploy, aparece "Refinar para o backlog". Os tickets vão direto para o backlog. |
| Nenhuma entrega elegível | O refinamento fica disponível e o PO usa uma abertura sem menção a deploy. |
| Bug conhecido sem card no quadro | O card volta ao quadro para correção. |
| Ticket concluído fora de qualquer release | Preparar deploy abre uma nova release. |
| Incidente ativo | Investigar incidente abre o painel do incidente. |
| Fim do expediente | A ação fica desabilitada com o motivo. Cumprir restante continua disponível. |
| Reunião sem energia | Saída "Avisar que estou sem energia", sem penalidade. Ver Reuniões sem energia. |
| Decisão obrigatória de PO ou gestor | Não cobra energia. |

## Refinamento

Reunião de 30 minutos na Videochamada V3 com o mesmo PO gerado das reuniões de eventos, o jogador e o colega do dia. Custa 6 de energia e 1 de estresse. Sair antes de responder não custa nada.

Categorias: nova funcionalidade, melhoria, dívida técnica, refatoração, segurança, performance, testes, correção de bugs, manutenção e, a partir de sênior, decisão arquitetural. A escolha prioriza dívida técnica alta, cobertura de testes baixa, bugs em produção e o perfil da empresa, e evita repetir categoria na mesma sprint.

Os alvos vêm da stack do jogador ou do cargo. A estimativa usa Fibonacci por senioridade: estagiário 2–3, júnior 3–5, pleno 5–13, sênior e acima 8–13. Complexidade alta do cenário sobe um passo. Cada pedido é dividido como as features do quadro, e o segundo ticket depende do primeiro. Concluir dívida, refatoração ou testes melhora o cenário técnico.

| Resposta | Favorecida em | Sucesso | Falha |
|---|---|---|---|
| Questionar o requisito | funcionalidade, melhoria, performance | −1 passo na estimativa | +1 passo |
| Negociar o escopo | dívida, refatoração, arquitetura, manutenção | −1 passo e sem pedido extra | mantém tudo |
| Discutir a estimativa | segurança, testes, correção | sem pedido extra | pedido extra maior |
| Aceitar como está | sem rolagem | mantém tudo | — |

A abordagem favorecida ganha +2. Sucesso crítico reduz mais um passo e falha crítica aumenta mais um. As chances não aparecem na tela.

Motor social: `RpgSocial.previa` com o interlocutor `po`, dificuldade 14 e `MotorD20.calcular_social`. Funciona com `rpg_social_v1` ligada ou desligada. A rolagem fica no registro do refinamento, fora do histórico do RPG Social.

A Agenda mostra o refinamento disponível e registra cada refinamento concluído.

## Energia

Usa `s.energia`. Energia até 5% bloqueia atividades profissionais e estudos. Energia menor que o custo impede o início. O custo aparece antes da execução e já inclui a hora extra.

| Atividade | Antes | Candidato |
|---|---:|---:|
| Daily | 1 | 2 |
| Code review simples | 2 (sustentação) | 4 |
| Correção simples (bug) | 5 | 5 |
| Refinamento | 2 (sustentação) | 6 |
| Desenvolvimento simples (1 e 2 pontos) | 4 | 4 |
| Desenvolvimento intermediário (3 pontos) | 6 | 8 |
| Estudo básico | 3 | 4 |
| Estudo intermediário | 5 | 8 |
| Estudo avançado | 8 | 12 |
| Desenvolvimento complexo (5 pontos ou mais) | 9 | 12 |
| Deploy | 1 + 3 | 10 (2 preparação + 8 publicação) |
| Decisão arquitetural | — | 12 |
| Incidente crítico (P0/P1) | 0 | 15 |
| Incidente comum | 0 | 8 |
| Investigação, mitigação e resposta incorreta de incidente | 0 | 5 |
| Rollback (entregas ou incidente) | 3 ou 0 | 8 |
| Recuperação de release | 1 | 5 |
| Eventos opcionais | 0 | 4, 5 ou 8 |
| Onboarding | 3 | 3 |
| Call do colega | 2 | 2 |
| Cumprir restante | 5 | 5, ou 0 sem energia suficiente |

- Cada execução válida cobra uma vez. Resposta errada também cobra.
- Cancelar antes da execução não cobra. Prazo esgotado antes da execução também não.
- O pipeline de DevOps divide o custo do ticket em três etapas. As fatias somam o total.
- Retomar um desafio interrompido revalida a energia, inclusive depois da daily.
- O multiplicador de hora extra é aplicado uma vez. Deploy, rollback e eventos com D20 recebem o valor já multiplicado. Com a flag ligada, entregas podem ocorrer em hora extra.
- A redução proporcional do manual e da ajuda do colega foi mantida.
- Descanso, alimentação, sono, navegação, celular e recuperação não são bloqueados. Recuperação e estresse seguem as regras anteriores.
- Transporte, autocuidado e o piloto D20 mantêm seus custos. O piloto D20 passa a usar o novo limite de bloqueio.

### Desenvolvimento simples

Cards de atividade com 1 ou 2 pontos usam `desenvolvimento_simples` (4). Bugs, code review, correção e decisão arquitetural mantêm a categoria própria. Cards de 3 pontos são intermediários (8) e de 5 ou mais são complexos (12).

### Estudos

| Faixa do DevLab | Nome no DevLab | Nível | Energia |
|---:|---|---|---:|
| 1 | Fundamentos | Básico | 4 |
| 2 | Aplicação | Básico | 4 |
| 3 | Intermediário | Intermediário | 8 |
| 4 | Avançado | Avançado | 12 |
| 5 | Especialista | Avançado | 12 |

É o mesmo agrupamento de `Balanceamento.chave_estudo`. `Estudos` e `DevLabSessao` usam `DevLabRegras.custo`.

### Rollback e incidentes

O rollback custa 8 no painel de entregas e na resolução de qualquer incidente. Investigar logs ou métricas é uma etapa anterior e custa 5. Hotfix e roll-forward custam 15 em P0/P1 e 8 nos demais. Mitigação e resposta incorreta custam 5.

### Reuniões sem energia

A saída "Avisar que estou sem energia" só existe quando a energia atual não cobre aquela reunião. Ela não altera confiança, estresse, energia nem tempo.

| Reunião | Comportamento |
|---|---|
| Daily | Saída no convite, no quadro e dentro da chamada. Fica marcada `sem_energia`, sem `daily_pendente`, sem justificativa no dia seguinte e fora da nota de desempenho. |
| Onboarding | A saída substitui a opção de pular. O onboarding é encerrado sem o bônus do manual. |
| Call do colega | A saída substitui a opção de fingir que caiu. |
| Refinamento | Se faltar energia durante a chamada, aparece a saída. Nada é criado nem cobrado. |
| PO e gestor | Não cobram energia. |
| Justificativa | Não cobra energia e trata de outra causa. Continua como antes. |
| Salário, promoção e banco de horas | Não cobram energia. Sair antes de responder já não penaliza. |

Dentro da daily, do onboarding e da call do colega, o rodapé da chamada informa a falta de energia e a saída sem penalidade. O botão de encerrar a chamada usa a mesma saída. Com energia suficiente, recusar ou abandonar continua com a penalidade normal. Deixar a daily passar sem avisar continua sendo falta.

### Aviso no quadro

Uma única faixa, `AvisoEnergia`, aparece acima das colunas quando alguma atividade do quadro está bloqueada por energia. Cards e a ação de refinamento bloqueados mostram o ícone `cadeado` do Expediente V4 e o custo. O mouse mostra o motivo no tooltip. O foco do teclado e o toque no item bloqueado trocam o texto da faixa pelo motivo daquele item.

## Integração com eventos dinâmicos

`tests/verificar_integracao_expediente.gd` liga ao mesmo tempo `piloto_d20`, `entregas_v1`, `eventos_v1`, `empresas_v1`, `rpg_social_v1`, `jornada_flexivel_v2`, `banco_horas_v1`, `negociacao_salarial_v1`, `desempenho_v1`, `promocoes_v1` e `continuidade_v1`.

- Eventos dinâmicos esperam o fim do D20, das entregas, do refinamento, das reuniões, do resultado do ticket e das telas do controlador de jornada.
- O piloto D20 não rola enquanto houver decisão obrigatória ou ação de evento pendente.
- Uma decisão obrigatória de PO ou gestor sem nenhuma resposta possível até o fim do expediente expira, e o encerramento do dia segue normalmente.

## Save

Schema 17, sem migração. `trabalho.continuidade` guarda `refinamentos`, `backlog`, `historico` e `sequencia`. Campos opcionais: `sprint.ciclo`, `ciclo`, `categoria`, `depende` e `origem_refinamento` nos cards, `energia_total`, `etapa_anterior`, `etapas_pagas` e `energia_paga` no desafio, `sem_energia` na daily, `reuniao_sem_energia` na jornada, `concluidas` e `retomados` no registro do refinamento e `ciclo` na release.

## Decisões pendentes

- Aceite visual e funcional do lote e da tabela de energia.
- Ligar `continuidade_v1` por padrão.
- O ciclo não roda em sprints antigas sem dias corridos.
