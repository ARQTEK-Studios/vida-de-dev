# ADR 0035 — Negociação Salarial V1

| Campo | Valor |
|---|---|
| Identificador | ADR-0035 |
| Versão de destino | V1 |
| Status da decisão | CONFIRMADA pelo proprietário em 2026-12-29 quanto aos reajustes, cooldown, penalidade e vigência |
| Status de execução | IMPLEMENTADA, flag desligada até aceite |
| Aceite visual | PENDENTE |
| Relacionados | [0029](0029-motor-d20.md), [0031](0031-eventos-dinamicos-incidentes.md), [0032](0032-evolucao-corporativa.md), [0034](0034-rpg-social-jornada-banco.md) |

## Contexto

O ADR 0034 deixou a negociação salarial provisória: registrava a conversa e não mudava o salário. Os botões `AcoesRpg` só existiam no layout de vários contratos.

## Decisão

- `core/negociacao_salarial.gd` substitui o comportamento provisório. `RpgSocial.negociar_salario` delega para ele.
- Flag `negociacao_salarial_v1` em `data/carreira/d20_v1.json`, `false`. Só funciona com `rpg_social_v1`. Na sessão: `-- --rpg-social-v1 --negociacao-salarial-v1`.
- Reajustes: sucesso crítico 10%, sucesso 5%, falha 0, falha crítica 0 e −3 de confiança do gestor. O salário nunca diminui.
- Nova solicitação só 90 dias corridos depois da anterior, no mesmo contrato.
- Rolagem oculta pelo motor social, dificuldade 18 (`dificuldades.salario` em `rpg_social_v1.json`). Carisma, energia e estresse vêm de `RpgSocial.previa`. Desempenho, retrabalho, confiança, contexto financeiro e o argumento escolhido entram como modificadores configurados em `data/carreira/negociacao_salarial_v1.json`. Os valores desses modificadores são candidatos.
- Vigência no primeiro dia do mês seguinte ao ciclo de folha corrente. `Banco._garantir_folhas` aplica o novo salário antes de criar a folha desse mês. Folhas anteriores mantêm o valor antigo.
- Teto do cargo pela faixa de `data/carreira/cargos_v1.json` multiplicada pelo fator do tipo de empresa em `GeradorVagas.TIPOS`, com o mesmo arredondamento de `Catalogo.salario_da_vaga`.
- Orçamento da empresa entra como modificador pelo índice `Empresas.derivados.orcamento`. Não há teto monetário de orçamento.
- `Game.negociar_salario` grava antes de devolver a reação e desfaz tudo se a gravação falhar.
- Horas extras guardam `faixas` com o valor-hora de cada intervalo. O pagamento soma as faixas.
- Interface: ações no contrato ativo em todos os layouts do app Contratos e conversa na Videochamada V3 por `ui/videochamada_trabalho.gd`.
- Dados opcionais em `emprego.negociacao_salarial`. Schema 17, sem migração.

## Dependências em aberto

- Orçamento monetário da empresa para limitar o valor do reajuste. `limite_orcamento` está vazio e reservado.
- Contexto financeiro só existe com `empresas_v1` ligada.
- Contrato cujo cargo não é reconhecido por `Carreira.contrato` fica sem teto.
- Contrato de empresa fora do catálogo do Linkadão e das vagas fixas usa o maior multiplicador existente.
- Desempenho só usa reputação quando há `trabalho.eventos_dinamicos`. Não existe histórico consolidado de sprints cumpridas.

## Fora deste lote

Promoções e múltiplos contratos.

## Aceite

Aceite visual e funcional, os valores dos modificadores e a decisão de ligar a flag ficam PENDENTES.
