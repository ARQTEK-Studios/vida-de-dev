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

## Entregas V1, lote 3 (2026-12-27)

`trabalho.entregas` é opcional e só é criado com `entregas_v1` ligada. Guarda releases, produção, bugs, operação pendente, correção exigida e atividades de sustentação. Na troca de contrato, vai para `trabalho.entregas_anteriores`. O schema continua 17, sem migração. `Game.executar_entrega` grava a operação junto com a tentativa do D20 e restaura o estado anterior se falhar. Ver [entregas V1](../gameplay/entregas-v1.md).
