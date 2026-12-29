# Negociação Salarial V1

Lote de 2026-12-29. **Implementado, flag desligada, candidato a aceite.** Decisão no [ADR 0035](../decisions/v1/0035-negociacao-salarial.md).

## Flags

`negociacao_salarial_v1` em `data/carreira/d20_v1.json` vem `false` e depende de `rpg_social_v1`. Para revisar: `godot -- --rpg-social-v1 --negociacao-salarial-v1`. O contexto financeiro só participa com `empresas_v1`.

## Resultados

| Resultado | Reajuste | Confiança do gestor |
|---|---|---|
| Sucesso crítico | 10% | 0 |
| Sucesso | 5% | 0 |
| Falha | 0 | 0 |
| Falha crítica | 0 | −3 |

O novo salário é arredondado ao centavo e nunca fica abaixo do atual. A próxima solicitação abre 90 dias corridos depois da última, no mesmo contrato. Um contrato novo começa sem histórico.

## Rolagem

Usa `RpgSocial.rolar` com a interação `salario` (dificuldade 18). Faces 1 a 4 são falha crítica e 20 é sucesso crítico. A rolagem não aparece na tela. O id `negociacao_salarial:<contrato>:<n>` não depende da resposta escolhida.

Modificadores em `data/carreira/negociacao_salarial_v1.json` (valores candidatos):

| Modificador | Indicador existente | Faixas |
|---|---|---|
| Carisma | `Progressao.valor(s, "carisma")` | `floor(carisma / 10)`, do motor social |
| Energia e estresse | estado do jogador | −2 cada, do motor social |
| Desempenho | `EventosDinamicos.reputacao_atual` | ≤29 −2, ≤44 −1, ≤59 0, ≤74 +1, ≤100 +2 |
| Retrabalho | `QuadroSprint.indicadores`, retrabalho / esforço em % | ≤19 0, ≤39 −1, ≤100 −2 |
| Confiança | `trabalho.confianca` | ≤34 −2, ≤49 −1, ≤69 0, ≤84 +1, ≤100 +2 |
| Financeiro | `Empresas.derivados.orcamento` (0–100) | ≤29 −2, ≤44 −1, ≤64 0, ≤79 +1, ≤100 +2 |
| Argumento | indicador ligado à resposta | +1 se favorável, −1 se desfavorável |

Indicador ausente não soma nada. As três respostas (entregas, confiança e momento da empresa) têm o mesmo estilo e ordem embaralhada pela semente da partida.

## Vigência

A folha de `Banco` é mensal. O CLT paga adiantamento no dia 15 e saldo no dia 30 do próprio mês. O PJ paga o mês trabalhado no mês seguinte, no dia 10 ou no quinto dia útil.

O reajuste vale a partir do dia 1 do mês seguinte ao maior entre o mês atual e a última folha criada para o contrato. Antes de agendar, a folha do mês corrente é garantida com o salário antigo. `Banco._garantir_folhas` troca `emprego.salario` ao criar a folha do mês de vigência. A interface mostra a vigência e o primeiro pagamento com o novo valor: dia 15 do mês de vigência no CLT, ou a data PJ do mês posterior. Um reajuste já aprovado continua valendo se a flag for desligada depois.

## Teto e orçamento

- Teto: limite superior da faixa do cargo em `data/carreira/cargos_v1.json` × `GeradorVagas.TIPOS[tipo].salario`, convertido por `Catalogo.salario_da_vaga`. Vagas fixas usam 1,0. Origem desconhecida usa o maior multiplicador.
- Se o teto corta o reajuste, a fala do gestor cita o percentual efetivamente aplicado. Se não há espaço, nenhum reajuste é agendado.
- Orçamento: só existe o índice 0–100 de `Empresas.derivados`. Ele altera a chance da rolagem. `limite_orcamento` está vazio e aceita `{ate, percentual_maximo}` quando houver regra aprovada.

## Horas extras

`JornadaFlexivel.registrar_trabalho` guarda cada intervalo em `faixas` com o valor-hora daquele momento. `BancoHoras.consolidar_mes` reúne as faixas, inclusive as de conjuntos reavaliados, e `BancoHoras.pagamento_conjunto` soma o valor de cada uma. Registros antigos sem `faixas` contam como uma faixa.

## Interface

No app Contratos, **Banco de horas** e **Negociar salário** aparecem no cartão do gestor com um contrato e abaixo do detalhe com vários. O painel salarial mostra salário atual, última negociação, disponibilidade e o último resultado. **Conversar com o gestor** abre a Videochamada V3 (`ui/videochamada_trabalho.gd`, hospedada por `ui/controlador_jornada.gd`). O relógio fica parado durante a chamada. Sair antes de responder não consome a solicitação. A conversa não gasta tempo de jogo.

As falas variam por resultado, gestor (Nara, Beto, Íris, Tito), tipo de empresa e contexto financeiro.

## Save

`emprego.negociacao_salarial` guarda `total`, `historico` (até 12) e `reajuste_pendente`. A tentativa também fica em `s.d20` e `trabalho.rpg_social`. Schema 17, sem migração.

## Relação com promoções

Com `promocoes_v1`, uma promoção aceita usa o mesmo `reajuste_pendente`, com os campos `promocao`, `titulo` e `aplicar_cargo`. Um reajuste pendente pode ser incorporado à proposta de promoção e fica marcado com `substituido_por`. O indicador de desempenho desta negociação continua sendo a reputação dos eventos dinâmicos; a troca por `Desempenho.avaliar` em `NegociacaoSalarial.indicadores` é uma integração futura. Ver [Promoções e carreira](promocoes-carreira.md).
