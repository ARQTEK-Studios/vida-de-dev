# Fluxo de eventos

Uma regra muda o `GameState` e devolve nomes de evento. `Game._emitir` dispara `evento(nome)` para cada um. As cenas escutam. O relógio emite `tempo_mudou` quando o minuto do jogo muda.

```mermaid
sequenceDiagram
  participant Cena
  participant Game
  participant Core
  participant State as GameState
  Cena->>Game: acao_trabalho / dormir / pagar_conta
  Game->>Core: função estática
  Core->>State: altera campos
  Core-->>Game: Array de eventos
  Game-->>Cena: sinal evento
  Game->>Game: salvar quando a ação pede
```

Eventos que as regras emitem hoje incluem, entre outros:

`fim_do_dia`, `dia_novo`, `acordou_cansado`, `aluguel_cobrado`, `mensagem_nova`, `candidatura_enviada`, `teste_aprovado`, `teste_reprovado`, `entrevista_aprovada`, `entrevista_reprovada`, `lembrete`, `vagas_novas`, `contratado`, `proposta_recusada`, `proposta_expirada`, `hora_trabalho`, `trabalho_atualizado`, `motorista_cancelou`, `veiculo_comprado`, `banco_atualizado`, `salario_recebido`, `conta_vencendo`, `alerta_saude`, `aviso_demissao`, `demitido`, `aviso_falencia`.

A lista completa é o conjunto de strings devolvidas por `core/`. Não há enumeração central. Um nome novo precisa de quem escuta, ou o sinal passa sem efeito visual.

`Expressoes.EVENTOS` traduz parte desses nomes em rosto temporário. Isso é apresentação, não uma segunda regra de jogo.

As entregas V1 (ADR 0030) reutilizam `trabalho_atualizado`, os eventos do D20 e os eventos da daily. O painel de entregas fecha quando a daily é convocada ou o expediente termina.

A sprint de cinco dias corridos (ADR 0033) termina no fim do expediente do quinto dia ou, se esse dia for de descanso, quando o jogador dorme. O review transfere pendências e arquiva a release antes de criar a sprint seguinte.

Os eventos dinâmicos (ADR 0031) emitem `evento_dinamico` ao surgir e reutilizam `trabalho_atualizado` e os eventos do D20. `ui/controlador_eventos.gd` abre o painel nas cenas de trabalho, casa e celular. A daily tem prioridade e interrompe ações que cruzem seu horário.

Com as flags do ADR 0034, o fim do horário emite `trabalho_atualizado` sem fechar o dia. `ui/controlador_jornada.gd` mostra a escolha e a reunião de horas. O fechamento mensal reutiliza `banco_atualizado` quando há pagamento.

`Game.negociar_salario` emite `salario_negociado` depois de gravar (ADR 0035). A chamada salarial pausa o relógio com o motivo `negociacao_salarial`.

`Game.promocao` emite `promocao_avaliada`, `promocao_negociada`, `promocao_aceita`, `promocao_recusada` ou `promocao_convite` depois de gravar (ADR 0038). `Simulation.dormir` pode emitir `promocao_convite`. A reunião de promoção pausa o relógio com o motivo `promocao`.

`Game.refinar` grava o refinamento e depois emite `trabalho_atualizado` (ADR 0039). A reunião pausa o relógio com o motivo `refinamento`, e `ControladorEventos` não abre eventos durante reuniões, estudo, cutscene, resultado do ticket ou telas do `ControladorJornada`. `Game._sincronizar_pausas_automaticas` chama `EventosDinamicos.expirar_sem_saida`.

`Game.executar_equipe` aplica ações de equipe e emite `trabalho_atualizado` (ADR 0041). `Trabalho.atualizar` avança a equipe junto com o relógio. `ControladorEventos` espera enquanto `PainelEquipe` está aberto.
