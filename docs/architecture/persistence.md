# Persistência

`SaveSystem` grava `user://save.json`. Preferências ficam em `user://config.cfg`, separadas da partida.

`SCHEMA_VERSION` é 17. Cada save antigo sobe degrau a degrau em `GameState.migrar`. Saves antigos não podem quebrar.

| Versão | O que passa a existir |
|---|---|
| 2 | Personagem, pet e região no lugar do campo antigo `regiao` |
| 3 | Candidaturas e mensagens |
| 4 | Resposta do RH, ghosting, convite |
| 5 | Feed do Linkadão e semente |
| 6 | Condições congeladas, proposta e emprego |
| 7 | Banco manual, sem crédito retroativo |
| 8 | Jornada e veículos, sem falta retroativa |
| 9 | Agenda da daily, sem punir o dia da migração |
| 10 | Especialidade, variantes de ticket e desafio |
| 11 | Calendário civil e feriados, sem recalcular o passado |
| 12 | Saúde, fins de jogo, sem punição retroativa |
| 13 | Aparência normalizada, incluindo barba e expressão |
| 14 | Déficits do pet em `s.pet.necessidades`, com valores iniciais no save antigo |
| 15 | Progressão RPG em `s.progressao` |
| 16 | Estudos do DevLab em `s.estudos` |
| 17 | Tentativas do D20 em `s.d20` |

Campo novo entra em `to_dict`, `from_dict` e num passo de `migrar` que incrementa `SCHEMA_VERSION`. Leitura de dado opcional usa `.get(campo, padrão)`.

Animação facial, respiração, rota do pet e ação transitória são estado de nó. Não têm passo de migração. O save guarda só os déficits.

A confirmação da primeira atribuição de pontos (2026-12-27) usa o contador existente `progressao.operacoes`: zero mostra a confirmação; maior que zero atribui diretamente. O contador é gravado junto com o ponto e desfeito se a gravação falhar. Essa mudança não acrescentou campo nem alterou o schema (16 em `core/game_state.gd`).

A cutscene Sono V1 (2026-12-27) é transitória. `Game.dormir()` grava o save uma vez, no preto completo. O schema continua 16.

## Carreira V1, lote 1 (2026-12-27)

Não acrescenta campo ao save e não migra dados. `Carreira` lê a senioridade de `s.emprego`, das candidaturas e, em vínculos muito antigos, do título. A comparação de habilidades é calculada ao abrir a vaga. Naquele lote, o código usava `SCHEMA_VERSION` 16.

A candidatura é livre; a compatibilidade técnica define a dificuldade do processo. Candidaturas anteriores e contratos existentes continuam válidos. Nenhum valor das stacks antigas é convertido. A proposta para múltiplos contratos está em [múltiplos contratos](multiple-contracts-proposal.md) e não foi executada.

## D20 V1, lote 2 (2026-12-27)

`GameState.d20` guarda `sequencia` e `tentativas`, indexadas pelo id único de cada tentativa. A migração 16 → 17 cria um dicionário vazio. O piloto grava a rolagem e as consequências na mesma escrita; se falhar, `Game.executar_piloto_d20` restaura o estado anterior. Ver [D20 V1](../gameplay/d20-v1.md). A apresentação com a arte D20 V1 não acrescenta campos ao save; o contexto visual é transitório.

## RPG Social, jornada e banco de horas (2026-12-28)

Com as flags do [ADR 0034](../decisions/v1/0034-rpg-social-jornada-banco.md), `trabalho.rpg_social`, `trabalho.jornada_flexivel` e `trabalho.banco_horas` são opcionais. As tentativas também entram em `s.d20`. O schema continua 17, sem migração. Save antigo carrega sem esses campos.

## Desempenho e promoções (2026-12-29)

`emprego.desempenho` e `emprego.promocoes` são opcionais ([ADR 0036](../decisions/v1/0036-desempenho-profissional.md), [ADR 0038](../decisions/v1/0038-promocao-proposta-contrato.md)). Ao encerrar o contrato, a candidatura de origem recebe `desempenho_final` e `promocoes`. O D20 de promoção fica em `d20.tentativas`. `Game.promocao` grava antes de mostrar a reação e desfaz a mudança se a gravação falhar. Schema 17, sem migração.

`trabalho.continuidade` é opcional ([ADR 0039](../decisions/v1/0039-continuidade-expediente-energia.md)) e guarda refinamentos, backlog, histórico de tickets e sequência. `Game.refinar` grava antes de mostrar a resposta e desfaz a mudança se a gravação falhar. O id do refinamento impede geração duplicada. Schema 17, sem migração.

`trabalho.equipe` é opcional ([ADR 0041](../decisions/v1/0041-gestao-de-equipe.md)). As rolagens dos NPCs ficam salvas por tentativa e o contador `revisao` impede ações repetidas. `Game.executar_equipe` desfaz a mudança se a gravação falhar. Schema 17, sem migração.

## Negociação Salarial (2026-12-29)

`emprego.negociacao_salarial` é opcional ([ADR 0035](../decisions/v1/0035-negociacao-salarial.md)). `GameState._normalizar_contrato` converte seus números em inteiros. `Game.negociar_salario` grava antes de mostrar a reação e desfaz a mudança se a gravação falhar. `faixas` em horas extras também é opcional. Schema 17, sem migração.

## Empresas V1, lote 5 (2026-12-28)

`GameState.empresas` é opcional e só é preenchido com `empresas_v1` ligada. Guarda, por empresa, os 6 indicadores, o último dia de cada evento, o histórico recente e a janela de influência do jogador, além do último dia processado, da economia e das chaves já aplicadas. Save sem o campo carrega vazio. O schema continua 17, sem migração. Inteiros voltam como inteiros ao carregar. Ver [empresas V1](../gameplay/empresas-v1.md).

## Entregas V1, lote 3 (2026-12-27)

`trabalho.entregas` é opcional e só é criado com `entregas_v1` ligada. Guarda releases, produção, bugs, operação pendente, correção exigida e atividades de sustentação. Na troca de contrato, vai para `trabalho.entregas_anteriores`. O schema continua 17, sem migração. `Game.executar_entrega` grava a operação junto com a tentativa do D20 e restaura o estado anterior se falhar. Ver [entregas V1](../gameplay/entregas-v1.md).

`trabalho.sprint` das sprints novas guarda `calendario: "corridos"`, `inicio_dia`, `fim_dia`, `capacidade` e `planejamento` (ADR 0033). Sprints sem `calendario` mantêm a contagem anterior em dias úteis. O schema continua 17.

## Eventos V1, lote 4 (2026-12-27)

`trabalho.eventos_dinamicos` é opcional e só é criado com `eventos_v1` e `entregas_v1` ligadas. Guarda eventos com ids únicos, revisão, limites diários, investigação, tentativas, ação pendente, backlog, indicadores e `balanceamento_pendente`. Na troca de contrato, vai para `trabalho.eventos_dinamicos_anteriores`. O schema continua 17, sem migração. `Game.executar_evento_dinamico` grava a ação e restaura o estado anterior se falhar. Ver [eventos V1](../gameplay/eventos-v1.md).
