# Daily e reuniões

`AgendaTrabalho`: a daily começa 45 minutos depois da entrada, dura 15 minutos e aceita entrada por 30 minutos. O aviso é global. Adiar consome 5 minutos de jogo, grava o novo horário e chama de novo como convocação do chefe. Vale uma vez por daily; na segunda chamada o botão some. Não estende o limite de entrada. "Não participar" registra recusa, tira 3 de confiança e não pede justificativa. Ação longa para na chamada; o saldo de minutos retoma depois da reunião.

Faltar tira 6 de confiança uma vez e exige justificativa ao entrar, inclusive no dia seguinte. Atraso de entrada também abre conversa. Transparência dá +2. Cancelamento comprovado dá +4. Desculpa sem evidência tira 3. Culpar colega tira 4. O bônus não se repete.

As reuniões aparecem na Videochamada V3 (candidata; [integração](../art/production/videochamada-v3-integracao.md)). Daily: chefe, você e o colega do dia. Onboarding e conversa sobre ausência (1:1): chefe e você. Interrupção: o colega chama, você e o chefe de câmera desligada. Quem fala tem a borda do quadro destacada e mexe a boca; os outros só piscam. Escolher uma resposta aplica a ação de `Trabalho` e fecha a reunião. O relógio fica parado enquanto a reunião está na tela (daily pelo motivo `daily`; as outras pelo motivo `reuniao`). Daily e conversa são obrigatórias: Encerrar fica desligado e o motivo aparece no rodapé. Onboarding e interrupção pedem confirmação e usam a resposta de saída que já existe. O convite automático, a pausa do relógio e o retorno ao desafio interrompido permanecem.

O app Agenda V2 mostra um calendário mensal e os compromissos do dia selecionado, com horário, categoria, status, duração e ações permitidas ([integração](../art/production/agenda-v2-integracao.md)). O quadro não inicia bloco de 90 minutos que atravesse a daily pendente.

O chat Zlack no desktop é texto. Não há boca nele. O convite da daily é um painel sem personagem.

Com `rpg_social_v1` ligada, a daily faz uma rolagem social invisível de dificuldade 12. A confiança e o efeito da resposta escolhida não mudam; só a reação do texto pode ganhar uma frase. Ver [RPG Social e jornada](rpg-social-jornada.md).

Save v9 dispensa a daily do dia da migração.

## Entregas V1

As ações de [entregas V1](entregas-v1.md) podem começar antes da daily se houver tempo para a ação e para a reunião até o fim do expediente. A daily interrompe a ação, fecha o painel e, ao terminar, o tempo restante da ação é consumido. O D20 não é rolado novamente.

## Eventos V1

Com `eventos_v1` ligada, a daily escolhe um assunto conforme incidente, bugs, prazo, release publicada ou planejamento do dia. Cada resposta tem efeito no quadro, no apoio do time ou nos indicadores. A mesma Videochamada V3 mostra as reuniões com o PO e o gestor. Ver [eventos V1](eventos-v1.md).

## Continuidade e energia (ADR 0039, candidato)

Com `continuidade_v1`, a daily custa 2 de energia. Sem energia suficiente, o jogador pode avisar o time e sair da daily, do onboarding ou da call do colega sem penalidade e sem justificativa no dia seguinte. O refinamento usa a mesma Videochamada V3. Ver [Continuidade do expediente](continuidade-expediente.md).
