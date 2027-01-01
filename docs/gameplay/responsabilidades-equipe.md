# Responsabilidades profissionais e gestão de equipe V1

Sublotes 6D ([ADR 0040](../decisions/v1/0040-responsabilidades-por-cargo.md)) e 6E ([ADR 0041](../decisions/v1/0041-gestao-de-equipe.md)). Status: **CANDIDATO A ACEITE VISUAL/FUNCIONAL**.

## Flags e revisão

| Flag | Padrão | Dependência |
|---|---|---|
| `responsabilidades_v1` | desligada | Nenhuma. Com `continuidade_v1`, o refinamento e o custo de gestão também usam o cargo |
| `equipe_v1` | desligada | Exige `responsabilidades_v1`, `continuidade_v1` e `entregas_v1`, e uma sprint de dias corridos |
| `promocoes_v1` | desligada | Opcional. A promoção passa a mudar as responsabilidades |
| `eventos_v1` | ligada | Necessária para os eventos de equipe |
| `rpg_social_v1` | desligada | Opcional. Ligada, grava a rolagem social também no histórico do RPG Social |
| `desempenho_v1` | desligada | Opcional. O desempenho individual ignora os cards da equipe |

Como revisar, de preferência numa cópia do save com emprego ativo:

```bash
godot -- --responsabilidades-v1
godot -- --equipe-v1 --cargo-revisao=tech_lead
godot -- --equipe-v1 --cargo-revisao=engineering_manager --promocoes-v1 --desempenho-v1 --rpg-social-v1
```

`--equipe-v1` liga `equipe_v1`, `responsabilidades_v1`, `continuidade_v1` e `entregas_v1`. `--cargo-revisao=<id>` aceita qualquer um dos dez cargos e vale só na sessão. Os cards criados durante a sessão ficam gravados. Sprints que já existiam mantêm os cards antigos; os novos aparecem na próxima sprint ou no próximo refinamento.

Os cenários automáticos estão em `tests/apoio_equipe.gd` e `tests/verificar_equipe.gd`.

## 6D — Responsabilidades por cargo

Catálogo em `data/carreira/responsabilidades_v1.json`, regras em `core/responsabilidades.gd`.

| Cargo | Senioridade | Atividades | Permissões principais |
|---|---|---|---|
| Estagiário | 0 | Documentação, aprendizado, testes, tarefa supervisionada | Executar, documentar, testar |
| Júnior | 1 | Implementação simples, CRUD, componente, correção | Executar, documentar, testar |
| Pleno | 2 | Integração, funcionalidade completa, refatoração, investigação | Executar, documentar, testar |
| Sênior | 3 | Decisão complexa, code review, segurança, performance, mentoria, incidente | Revisar código, mentorar, decidir técnica, ver equipe |
| Especialista | 4 | Desafio avançado, prova de conceito, padrão técnico, gargalo | As de Sênior e definir padrões |
| Tech Lead | 4 | Delegação, revisão de código, planejamento, impedimentos, negociação com o PO | Delegar, planejar, impedimentos, reunião, avaliar, recomendar, mediar conflito |
| Arquiteto | 5 | Desenho de solução, dependências, integração, escalabilidade, modernização | Definir padrões, planejar, reunião |
| Principal Engineer | 6 | Estratégia entre equipes, padronização, decisão de alto impacto, risco sistêmico | Estratégia, avaliar, recomendar |
| Engineering Manager | 6 | Capacidade, desempenho, conflitos, desenvolvimento, retenção | Delegar, aprovar aumento e promoção, desligar |
| CTO | 7 | Estratégia tecnológica, riscos, investimentos, infraestrutura, decisão organizacional | As de gestão, investimento e decisão organizacional |

- O cargo é o contratado. O nível geral do jogador não entra nessa escolha.
- O título de cada card usa um alvo da especialidade, por exemplo "Criar CRUD do cadastro de parceiros".
- Cada cargo tem dois desafios próprios, somados aos desafios já existentes.
- Na promoção, as permissões mudam na hora. Cards existentes são preservados e os próximos usam o novo cargo.
- Cargos avançados continuam fora do feed.

## 6E — Gestão de equipe

### Domínio

`core/equipe.gd` é independente do expediente e recebe a equipe e os cards. `core/equipe_expediente.gd` faz a ponte com o jogador. `core/eventos_equipe.gd` define os eventos de pessoas. Configuração em `data/expediente_v2/equipe_v1.json`.

Cada integrante guarda id persistente, aparência Paper Doll, cargo, especialidade, habilidades técnicas, produtividade, capacidade diária, energia, humor, estresse, confiança, satisfação, jornada com almoço, atividades, impedimentos, histórico e totais de entregas, bugs, retrabalho e atrasos.

Composição: Tech Lead tem júnior, pleno e sênior; Engineering Manager tem júnior, dois plenos e sênior; CTO tem pleno, sênior, Tech Lead e Engineering Manager. O segundo integrante tem outra especialidade.

### Delegação

A prévia considera compatibilidade técnica, senioridade exigida pelos pontos Fibonacci, dependências, capacidade restante até o fim da sprint, energia, estresse e prazo da feature. Delegar a alguém menos experiente é permitido e reduz a chance e a velocidade.

- Um card só pode ter um responsável. Ações repetidas com o mesmo número de revisão são recusadas.
- Cards de gestão, deploy e o card do desafio em curso não são delegáveis.
- Acima da capacidade restante, a delegação exige confirmação explícita. O foco começa em Cancelar.
- O jogador pode devolver um card ao quadro.
- Um card do próprio jogador delegado recebe a marca `proprio`. Quando volta ao quadro sem entrega da equipe, pela devolução, por um evento, pela saída do integrante ou com a flag desligada, volta a ser do jogador e conta de novo na meta, no desempenho individual e na capacidade do próximo planejamento. `progresso_equipe` é preservado. Cards `Q-` e bugs abertos pela equipe continuam da equipe.
- Um card próprio delegado e ainda pendente no fim da sprint conta na meta e como prazo perdido no desempenho individual. Assim, delegar não tira do jogador a responsabilidade pelo que foi planejado para ele. Se o NPC entrega esse card, a entrega fica com a equipe. Enquanto segue delegado, o card ocupa a capacidade do NPC no planejamento seguinte.

### Execução autônoma

A cada 5 minutos de jogo, integrantes dentro da jornada avançam o primeiro card disponível. Dependências abertas seguram o card. Ao terminar o esforço, o D20 operacional define o resultado:

| Resultado | Efeito |
|---|---|
| Entrega correta | Conclui sem bugs |
| Entrega parcial | Conclui com os bugs da resposta parcial |
| Bugs | Conclui com os bugs da resposta parcial |
| Retrabalho | Abre os bugs da resposta errada e refaz metade do esforço |
| Atraso | Refaz 40% do esforço |
| Impedimento | Para até ser resolvido |

Entregas de estagiários e juniores aguardam revisão quando o líder pode revisar código. Aprovar corrige defeitos; pedir ajustes devolve parte do trabalho com mentoria.

### Sprint

Cada sprint recebe até três features da equipe (`Q-<n>.NN`), dentro da capacidade livre dos integrantes. O segundo card de cada feature depende do primeiro. O quadro mostra responsável, progresso ou situação, pontos, bugs e prazo. Quando tudo termina, segue o ciclo de deploy e refinamento, e o refinamento também gera trabalho para a equipe.

### Eventos de equipe

Colega pede ajuda, profissional sobrecarregado, conflito, solicitação de revisão, pedido de aumento, pedido de promoção, atividade atrasada e risco de saída. Cada opção exige uma permissão. O Tech Lead pode recomendar aumento e promoção; Engineering Manager e CTO podem aprovar e desligar. Falhar na retenção com satisfação baixa faz o integrante sair, e as atividades dele voltam ao quadro.

### Interface

O botão Equipe no cabeçalho do quadro abre `ui/painel_equipe.gd`, com as abas Equipe, Distribuição, Capacidade, Impedimentos, Revisões e Meu cargo. O perfil mostra indicadores, habilidades, atividades e histórico. A delegação aceita arrastar e soltar ou selecionar atividade e profissional com mouse, toque ou teclado. Nos dois casos a confirmação é explícita. Clicar num card delegado abre o perfil, os impedimentos ou as revisões.

### Save

`trabalho.equipe` é opcional. Cards ganham campos opcionais (`equipe`, `proprio`, `responsavel`, `esforco`, `progresso`, `progresso_equipe`, `executor`, `resultado_equipe`, `tentativas_equipe`, `impedimento`, `revisao_pendente`, `mentoria`, entre outros). Schema 17, sem migração. Com as flags desligadas, nada é criado. Se a flag for desligada depois, o jogador pode executar um card que estava delegado.

## Balanceamento para aprovação

Todos os valores abaixo são candidatos.

### Produtividade

| Parâmetro | Valor |
|---|---|
| Esforço por ponto | 120 min |
| Esforço por ponto de bug | 20 min |
| Produtividade individual | 85% a 115% |
| Fator por cargo | Estagiário 70%, júnior 85%, pleno 100%, sênior 115%, especialista 120%, Tech Lead 100%, arquiteto e principal 110%, EM e CTO 90% |
| Penalidades de rendimento | Incompatível −30, por nível de senioridade faltante −15, energia < 30 −25, estresse ≥ 70 −15. Mínimo 20% |
| Ocupação planejada da equipe | 70% na sprint, 50% no refinamento |
| Jornada | Deslocada −60, 0 ou +60 min do horário do jogador, almoço de 60 min |

### Energia

| Ação do jogador | Tempo | Energia |
|---|---|---|
| Delegar ou devolver | 5 min | 1 |
| Revisar código | 20 min | 4 |
| Resolver impedimento | 20 min | 4 |
| Mentoria | 30 min | 5 |
| Reunião de alinhamento (uma por dia) | 30 min | 3 |
| Card de gestão | bloco normal | 4 |

NPC: −6 de energia e +2 de estresse por hora trabalhada; +2 de energia por hora ociosa; para com energia ≤ 5; no dia seguinte volta a 100 de energia, −15 de estresse e +5 de humor. Sobrecarga: +10 estresse, −8 satisfação, −6 humor e +3 de energia por hora. Hora extra de NPC desligada (60 min, +6 estresse por hora). O bloqueio do jogador com energia ≤ 5% continua.

### Probabilidade de erro dos NPCs

Dificuldade D20 por pontos: 1→6, 2→7, 3→8, 5→9, 8→11, 13→13, 21→15; bug 6. Modificadores: incompatível −3, −2 por nível de senioridade faltante, sobrecarga −2, mentoria +3, humor < 35 −1, além de energia e estresse do D20. Falha com margem até −2 é parcial, até −4 bugs, até −6 atraso, abaixo disso impedimento. 1 natural é retrabalho. Depois de duas tentativas, falhas bloqueantes viram bugs.

Chance de entrega correta no cenário de teste, com atividade compatível:

| Integrante | 1 pt | 2 pts | 3 pts | 5 pts | 8 pts | 13 pts |
|---|---|---|---|---|---|---|
| Júnior | 75% | 70% | 65% | 50% | 30% | 10% |
| Pleno | 80% | 75% | 70% | 65% | 45% | 25% |
| Sênior | 90% | 85% | 80% | 75% | 65% | 45% |

Revisão automática após 120 min e impedimento resolvido sozinho após 240 min de jornada do integrante.

### Desempenho da equipe

60% entrega, 25% qualidade (−3 por ponto de bug) e 15% satisfação média.

### Proposta de recompensa de liderança

Hoje os pontos só são registrados (`lideranca.aplicar = false`) e o XP técnico por trabalho de NPC é 0.

- 2 pontos por entrega da equipe, +1 se a delegação foi compatível.
- 1 ponto por revisão, impedimento resolvido ou mentoria.
- Cada ação conta uma vez por card, com limite de 30 pontos por sprint.
- Proposta: converter os pontos em um indicador de liderança próprio, usado como critério complementar nas promoções de gestão, e dar +2 de confiança quando a equipe cumpre a sprint (`confianca_meta_equipe`, hoje 0).

## Pendências

- Aceite visual e funcional e aprovação do balanceamento.
- Minigames de arquitetura e liderança (6F).
- Liberação dos cargos avançados no feed.
- Entrega parcial e bugs aplicam a mesma quantidade de bugs.
- Aprovar aumento não altera valor salarial, porque não há folha da equipe.
