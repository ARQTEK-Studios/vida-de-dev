# Múltiplos contratos ativos — diagnóstico e proposta de migração

2026-12-27. **Proposta, não implementada.** O proprietário aprovou a experiência desejada: vários empregos simultâneos. A migração do save depende de aprovação separada. O save atual está no schema 17, por causa do D20 V1; os contratos continuam como antes.

## Diagnóstico

| Área | Estado atual |
|---|---|
| Contratação | `Contratacao.aceitar` encerra o vínculo anterior em `Banco.encerrar_emprego`, marca a candidatura anterior como `encerrada` e substitui `GameState.emprego`. |
| Estado | `GameState.emprego` guarda um vínculo. `GameState.trabalho` guarda jornada, confiança, sprint e histórico desse vínculo. `GameState.dias_de_trabalho` define os dias usados por `Trabalho.dia_util_em`. |
| Expediente | `Trabalho.preparar` recria `s.trabalho` quando `emprego.candidatura` muda. O expediente do vínculo anterior não é arquivado. |
| Banco | `s.folhas` já é uma lista, e cada folha identifica a candidatura. `Banco._garantir_folhas` cria folhas somente para o emprego atual. As parcelas de vínculos encerrados continuam sendo pagas. |
| Consequências | Confiança, PIP e demissão em `Consequencias` atuam sobre o único vínculo. |
| Tempo | `Simulation.avancar_tempo` atualiza um único expediente. `Simulation.dormir` fecha esse expediente e calcula o despertar a partir dele. |
| Interface | `ContratosV2.contratos` já devolve uma lista e `ContratosV2.sobreposicoes` já informa horários sobrepostos, sem penalidade. `Carreira.contratos` lê o contrato atual e os anteriores. |
| Conteúdo futuro | Deploys estruturados, incidentes e promoções pertencem aos lotes 3, 4 e 6. Hoje existem cards de retrabalho, revisão de sprint e o fluxo de pipeline de alguns desafios. |

Os acessos a `s.emprego`, `s.trabalho` e `s.dias_de_trabalho` estão concentrados em `core/trabalho.gd`, `core/entrada_trabalho.gd`, `core/consequencias.gd`, `core/agenda_trabalho.gd`, `core/agenda_calendario.gd`, `core/quadro_sprint.gd`, `core/contratacao.gd` e nas cenas e componentes do expediente. Também aparecem em `core/banco.gd`, `core/simulation.gd`, `core/estudos.gd`, `core/processo_seletivo.gd`, `core/gerador_vagas.gd`, `core/linkadao.gd` e `core/transporte.gd`.

## Modelo proposto

Adicionar ao `GameState`:

```text
contratos_ativos: [
  {
    id,                         # id estável; candidatura de origem ou id gerado para vínculo antigo
    status,                     # aguardando, ativo, encerrado
    emprego: { ... },           # empresa, cargo, senioridade, especialidade, salário,
                                # contrato, país, pagamento e gestor
    dias_de_trabalho: [ ... ],
    trabalho: { ... },          # jornada, confiança, sprint, histórico, PIP
    backlog: [ ... ],
    deploys: [ ... ],
    incidentes: [ ... ],
    reunioes: [ ... ],
    avaliacoes: [ ... ],
    promocoes: [ ... ]
  }
]
contrato_selecionado: id
contratos_encerrados: [ ... ]   # histórico; definir limite e retenção antes de implementar
```

Cada contrato é independente. Uma promoção altera somente o cargo, a senioridade e o salário do contrato em que ocorreu. A demissão de uma empresa encerra somente aquele vínculo.

Continuam no personagem: `progressao` (habilidades, level e XP), `energia`, `humor`, `estresse`, `dia`, `minuto`, saldo bancário e localização. A localização precisa continuar única: o personagem não pode estar em dois escritórios ao mesmo tempo.

Selecionar um contrato na interface muda apenas o que está sendo exibido. Todos os contratos continuam avançando com o relógio.

## Conflitos de horário e consequências

1. **Antes de aceitar:** mostrar a sobreposição com os contratos atuais, usando `ContratosV2.sobreposicoes`, incluindo deslocamento para trabalho presencial ou híbrido. O jogador escolhe acumular, substituir um contrato ou recusar.
2. **Agenda unificada:** reunir jornadas, dailies, reuniões, entrevistas, deploys e incidentes de todos os contratos, cada evento com `contrato_id`.
3. **Ações exclusivas:** um bloco de trabalho ocupa 90 minutos do relógio compartilhado. Trabalhar para uma empresa impede trabalhar para outra no mesmo intervalo. Energia e estresse são cobrados uma vez por ação.
4. **Reuniões simultâneas:** pausar e apresentar as reuniões. O jogador escolhe uma, adia quando a regra permitir, avisa que não participará ou falta. Cada escolha afeta somente a confiança do contrato correspondente, salvo efeitos compartilhados de energia, humor e estresse.
5. **Consequências existentes como base:** falta na daily tira 6 de confiança; falta no dia tira 15; atraso tira até 12. Proposta: manter esses valores por contrato e aplicar uma única vez por evento. Não criar penalidade adicional sem aprovação.
6. **Deslocamento:** bloquear a presença simultânea em locais diferentes. Calcular o despertar pelo primeiro compromisso presencial do dia.
7. **Limite:** propor inicialmente até dois contratos ativos, configurável, e avaliar a economia antes de ampliar. O limite não foi aprovado.

## Migração proposta: schema 17 → 18

Atualização: o D20 V1 (ADR 0029) usa o schema 17. Esta proposta continua não implementada e passa a considerar a versão seguinte. As tentativas do D20 já guardam vínculos com empresa, contrato, sprint e release e devem ser preservadas.

1. Antes de gravar, copiar o `save.json` original para um backup separado, por exemplo `save.schema16.backup.json`. O `SaveSystem` atual usa arquivo temporário, mas não mantém backup por versão.
2. Criar `contratos_ativos`. Se `emprego` estiver vazio, a lista fica vazia.
3. Se houver emprego, criar um contrato com o id de `emprego.candidatura`. Para vínculo muito antigo sem candidatura, gerar um id determinístico e associá-lo às folhas correspondentes sem duplicar pagamentos.
4. Copiar integralmente `emprego`, `trabalho` e `dias_de_trabalho`, preservando salário, gestor, confiança, sprint em andamento, desafio aberto, daily e histórico.
5. Gravar no contrato o cargo lido hoje por `Carreira.contratos`. Inicializar vazias somente as coleções que ainda não existem.
6. Definir esse contrato como `contrato_selecionado`.
7. Preservar `folhas`, `extrato`, `candidaturas`, `progressao` e `stacks`. Não recriar expedientes de contratos antigos, pois esses dados não foram guardados.
8. Tornar a migração idempotente: carregar duas vezes não duplica contrato, folha ou XP.
9. Incluir os campos em `to_dict`, `from_dict` e `migrar`, convertendo números do JSON com `int()`.

## Transição do código

- Introduzir um módulo puro, por exemplo `core/contratos_ativos.gd`, para localizar contratos por id.
- Passar o contexto do contrato às funções de trabalho, banco, agenda e consequências. Evitar alternar temporariamente `s.emprego` para simular vários contratos, porque isso esconde dependências e facilita gravar no contrato errado.
- Durante a transição, manter leitura dos campos antigos. Escolher uma única fonte de escrita; se houver espelhamento, testar a consistência.
- Liberar o acúmulo de contratos com uma feature flag. Com a flag desligada, aceitar uma proposta mantém a substituição atual.
- Atualizar Contratos, Expediente, calendário e notificações para identificar a empresa de cada ação.

## Validação e reversão

Testar saves sem emprego, com emprego, com vínculo antigo sem candidatura, com desafio aberto, com daily em andamento e com folhas pendentes. Testar dois contratos com salários, gestores e sprints diferentes; pagamentos no mesmo dia; reuniões simultâneas; demissão de apenas um contrato; encerramento de um contrato preservando o outro; e carregamento repetido.

A versão anterior do jogo não deve abrir um save migrado como se fosse schema 16. Para reverter, restaurar o backup do schema 16, informando que o progresso posterior à migração não estará nesse backup.

## Decisões necessárias

Aprovar o schema 18, o limite de contratos, as regras de conflito, a retenção do histórico e a ordem em relação aos lotes 3, 4 e 6.
