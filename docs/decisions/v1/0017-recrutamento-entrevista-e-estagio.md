# ADR 0017 — Recrutamento: atributos na entrevista, ajuste de origem e estágio

| Campo | Valor |
|---|---|
| Identificador | ADR-0017 |
| Versão de destino | V1 |
| Status da decisão | Penalidades de origem (−3 e −4) e inclusão do estágio: CONFIRMADAS. Fórmula, unidade e limiares: PROPOSTOS. |
| Status de execução | PLANEJADA. O fluxo atual de candidatura funciona sem atributos. |
| Aceite visual | Não se aplica até haver tela |
| Data | 2026-12-21 |
| Origem | Pacote, onde era o ADR 0016 "Linkadão e recrutamento". Reduzido aqui para não duplicar o ADR [0013](../0013-linkadao-v1.md). |
| Relacionados | [0013](../0013-linkadao-v1.md), [0015](0015-progressao-origens-e-atributos.md), [0018](0018-remoto-e-minigames.md), [0023](0023-entrevista-v2-dialogos.md) (formato da entrevista por diálogos; não aplica esta fórmula) |

## Contexto

O app Linkadão, o catálogo de 60 empresas fictícias, a busca, os filtros, o detalhe e as vantagens e desvantagens narrativas já estão decididos no ADR [0013](../0013-linkadao-v1.md) e integrados como candidato. Este ADR não repete essa decisão. Trata só do que muda no processo seletivo quando os atributos existirem.

Comportamento atual, conferido em `core/processo_seletivo.gd` em 2026-12-21:

| Regra | Valor |
|---|---|
| Níveis de vaga | `junior`, `pleno`, `senior` (sem estágio) |
| Perguntas do teste | 5, 8, 10 |
| Nota mínima do teste | 60%, 75%, 90% |
| Impressão inicial da entrevista | 50 |
| Bônus Faculdade (`BONUS_FACULDADE`) | +5 na impressão |
| Remarcar | −10 na impressão |
| Impressão mínima | 55, 65, 75 |

O fluxo candidatura → teste → entrevista → proposta → contratação, com mensagens, ghosting, prazos e remarcação, funciona e tem testes.

## Problema

As origens precisam pesar na entrevista, os atributos novos precisam ter uso, e o estagiário precisa existir como cargo. Tudo isso sem trocar o motor de recrutamento nem somar a mesma vantagem duas vezes.

## Decisão

### Confirmado pelo proprietário

- Bootcamp −3 e Autodidata −4 nas entrevistas.
- Senioridades: estagiário, júnior, pleno e sênior.
- Atributos influenciam a entrevista.
- Empresas fictícias e satíricas, com vantagens e desvantagens (já no 0013, só narrativas).

### Proposta aguardando aprovação

- **Opção A, compatível com o código.** O ajuste de origem entra na impressão inicial, na mesma unidade do `BONUS_FACULDADE`: Faculdade +5, Bootcamp −3, Autodidata −4. Mexe numa função só.
- **Opção B, fórmula do pacote.** Nota da entrevista = 60% desempenho técnico + 25% atributo técnico da vaga + 15% Carisma, normalizados de 0 a 100, depois o ajuste de origem uma vez. Exige limite de atributo aprovado e simulação dos limiares 55, 65, 75.
- Decidir se a Faculdade mantém +5 ou fica neutra.
- O teste técnico continua com critério próprio. A entrevista não reconta a nota do teste como recompensa.
- A penalidade de origem pode diminuir com experiência comprovada. Limiar a definir. A origem não marca o jogador para sempre.
- **Estágio.** Nível novo de vaga com requisitos, perguntas, nota mínima, salário por região, horário e contrato a especificar. Não é bloqueado por nível RPG.
- Compatibilidade exibida na vaga só se calculada com dados reais e sem prometer contratação.

## Alternativas consideradas

- **Novo motor de vagas e contratação.** Rejeitada: o atual funciona e tem testes.
- **ADR separado para o Linkadão V1.** Rejeitada: duplicaria o 0013.
- **Nível RPG como requisito da vaga.** Rejeitada: o nível não é senioridade.

## Consequências

Origem e build passam a mudar a chance de contratação. Estágio exige conteúdo novo de vaga, perguntas e salário. Todas as constantes atuais continuam até a aprovação.

## Dependências

[0015](0015-progressao-origens-e-atributos.md) (atributos e limites), [0013](../0013-linkadao-v1.md) (app e catálogo), [0018](0018-remoto-e-minigames.md) (cargo e rotina do estagiário), [0016](0016-financiamento-e-economia.md) (economia da origem).

## Compatibilidade

Candidaturas abertas mantêm condições congeladas. Saves antigos sem atributos usam a regra atual. Estágio entra só em vagas novas. Se exigir campo novo, segue o ADR 0003.

## Critérios de aceite

- Cada origem aplica o ajuste uma vez.
- Entrevista em andamento ao carregar não muda de nota.
- Remarcação, nervosismo e recrutador continuam com o efeito atual.
- Vaga de estágio percorre todo o fluxo até a contratação.
- Suíte de recrutamento atual continua passando.

## Pendências

Opção A ou B, Faculdade +5, unidade do ajuste, redução da penalidade com experiência, parâmetros do estágio, efeito mecânico das empresas (hoje `efeitos_habilitados` é falso em todas).

## Revisão 2026-12-27 — Contratos V2 (candidato)

Decisão do proprietário: fazer agora a interface pronta para N vínculos, mantendo a regra atual de um vínculo por vez, e planejar múltiplos vínculos como lote separado. Sem schema novo e sem regra nova.

- `core/contratos_v2.gd`: modelo de exibição puro (contratos com id estável, total contratado dos ativos, propostas pendentes e respondidas, motivo do atalho de expediente, sobreposição de jornadas, frases).
- `scenes/celular/app_empregos.gd`: Contratos V2 conforme a prancha `referencia/contratos_v2/prancha-contratos-v2.png`.
- Aceite: PENDENTE (CANDIDATA A ACEITE VISUAL/FUNCIONAL).

Lote futuro de múltiplos vínculos (PROPOSTO, não aprovado): `emprego` vira lista com id; jornada, sprint, daily, confiança e pagamentos por contrato; Expediente abre o contrato escolhido; Agenda, Banco e Mensagens identificam a empresa; regra para jornadas sobrepostas. Exige ADR 0003 (schema) e aprovação dos parâmetros.

## Status

Parcialmente CONFIRMADA; fórmula PROPOSTA. Execução PLANEJADA.

## Revisão 2026-12-27 — Entrada unificada no expediente

**Abrir expediente**, em Contratos, abre o modal de `ui/entrada_trabalho.gd` para o id selecionado. Continua existindo um vínculo por vez. Ver [ADR 0027](0027-unificacao-contratos-e-expediente.md).

## Revisão 2026-12-27 — elegibilidade e novos cargos

Novas candidaturas exigem as habilidades técnicas mínimas da Evolução; o nível geral continua sem bloquear. O Estagiário e outros seis cargos novos têm testes, entrevistas e trabalho próprios, atrás de feature flags desligadas. O Estagiário usa os tipos de contrato existentes; um contrato específico de estágio continua pendente. O proprietário deseja múltiplos empregos simultâneos, ainda não implementados. Ver [ADR 0028](0028-carreira-v1-cargos-e-elegibilidade.md).
