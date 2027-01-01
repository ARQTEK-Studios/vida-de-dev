# GameState

`GameState` só guarda dados. Dinheiro é `int` em centavos da moeda da região.

Campos atuais: nome, personagem, pet, origem, região, moeda, dia, minuto, saldo, aluguel, próximo aluguel, dívidas, extrato, contas, folhas, energia, humor, estresse, stacks, dias de trabalho, trabalho, veículos, emprego, candidaturas, mensagens, contador de ids, vagas, semente, saúde e fim de jogo.

Stacks: `front`, `back`, `mobile`, `devops` e `dados`, de 0 a 5. Dias de trabalho padrão: segunda a sexta. Pet vazio significa sem pet. O pet guarda tipo, raça, nome e necessidades. Não há atributo de Networking, Foco ou equivalente no save. Emprego vazio significa sem vínculo. `fim_de_jogo` vazio significa partida em curso.

Valores iniciais no script: saldo 150000, aluguel 65000, energia 100, humor 70, estresse 10. `Simulation.nova_partida` substitui vários deles pela origem e pela região escolhidas.

`personagem` passa por `Aparencia.normalizar` ao carregar. Expressão gravada no dicionário é o id permanente ou o papel do NPC. O quadro de piscar, fala e respiração não é campo do save.

`from_dict` converte números do JSON com `int()`. Listas aninhadas de contrato, extrato, contas e folhas também são normalizadas.

Dia 1 é segunda. O minuto começa em `GameClock.INICIO_DIA` (420, 07:00) e o dia jogável termina em 1380 (23:00).

Com `entregas_v1` ligada, `trabalho.entregas` guarda as releases e a produção do contrato atual. Contratos anteriores ficam em `trabalho.entregas_anteriores`. Os dois campos são opcionais no schema 17.

Com `eventos_v1` e `entregas_v1` ligadas, `trabalho.eventos_dinamicos` guarda eventos, decisões, incidentes, backlog da próxima sprint, indicadores, reputação e o balanceamento aplicado. Contratos anteriores ficam em `trabalho.eventos_dinamicos_anteriores`. Os dois campos são opcionais no schema 17.

`trabalho.sprint` com `calendario: "corridos"` dura cinco dias corridos. `decorridos` acompanha a data; `capacidade` e `planejamento` são calculados na criação (ADR 0033).

Com `empresas_v1` ligada, `empresas` guarda o estado de cada empresa (indicadores, eventos e influência do jogador). Campo opcional no schema 17. Ver [empresas V1](../gameplay/empresas-v1.md).

Com as flags do ADR 0034, `trabalho.rpg_social`, `trabalho.jornada_flexivel` e `trabalho.banco_horas` são opcionais. Schema 17. Ver [RPG Social e jornada](../gameplay/rpg-social-jornada.md).

`emprego.negociacao_salarial` é opcional (ADR 0035) e guarda histórico e reajuste pendente. Registros de hora extra podem ter `faixas`.

`emprego.desempenho` (ADR 0036) e `emprego.promocoes` (ADR 0038) são opcionais. O campo antigo `emprego.desempenho.extra` é ignorado. Candidaturas encerradas podem ter `desempenho_final` e `promocoes`.

`trabalho.continuidade` (ADR 0039) é opcional. Campos opcionais do mesmo lote: `sprint.ciclo`, `ciclo`, `categoria`, `depende` e `origem_refinamento` nos cards, `energia_total`, `etapa_anterior`, `etapas_pagas` e `energia_paga` no desafio, `sem_energia` na agenda da daily, `reuniao_sem_energia` na jornada e `ciclo` na release.

`trabalho.equipe` (ADR 0041) é opcional e guarda integrantes, saídas, relógio, rolagens, histórico, sprints e liderança. Cards podem ter `cargo`, `especialidade`, `responsabilidade`, `habilidade`, `gestao`, `equipe`, `proprio`, `responsavel`, `esforco`, `progresso`, `progresso_equipe`, `executor` e `resultado_equipe`. A sprint pode ter `cargo` e `equipe`.
