# Decisões

Cada arquivo registra uma decisão confirmada no código, uma direção explícita do projeto ou uma proposta ainda não aprovada. Não há ata das conversas antigas. O status diz se a decisão está em uso ou se permanece PROPOSTO.

`docs/decisions/` é a única pasta de decisões. Os ADRs 0001 a 0013 ficam na raiz. A partir do 0015, ADRs de domínio ficam na subpasta da versão de destino (`v1/`, `v2/`, `v3/`). A numeração é global e nunca se reutiliza. Visão por versão: [README-RELEASES.md](README-RELEASES.md).

Antes de implementar, leia o [ADR 0014](0014-escopo-e-evolucao-do-jogo.md) e confira a versão de destino.

| ADR | Decisão | Versão | Status |
|---|---|---|---|
| [0001](0001-godot-gdscript.md) | Godot 4.8 e GDScript | Transversal | em uso |
| [0002](0002-core-e-eventos.md) | Regras puras e eventos | Transversal | em uso |
| [0003](0003-persistencia-versionada.md) | Save versionado | Transversal | em uso, schema 17 |
| [0004](0004-celular-menu.md) | Celular como menu | Transversal | em uso; Agenda V2 candidata |
| [0005](0005-paper-doll.md) | Paper doll e FiguraPersonagem | Transversal | em uso |
| [0006](0006-arte-externa-e-mascara.md) | Arte externa e recoloração por máscara | Transversal | em uso |
| [0007](0007-animacao-e-acessibilidade.md) | Animações independentes e reduzir movimento | Transversal | em uso |
| [0008](0008-npcs-por-dados.md) | NPCs gerados por dados | Transversal | em uso |
| [0009](0009-posto-tres-quartos.md) | Posto de trabalho de três quartos de costas | Transversal | em uso; V2 aprovado em 2026-12-19 |
| [0010](0010-sala-e-desktop.md) | Sala do personagem separada do desktop | Transversal | em uso |
| [0011](0011-cuidados-pets-v2.md) | Sistema RPG de Pets: Atributos, Responsabilidades, Necessidades e Interações Contextuais | V1 | PROPOSTO |
| [0012](0012-melhorias-e-debito-tecnico.md) | Melhorias e débito técnico do repositório | Transversal | PROPOSTO |
| [0013](0013-linkadao-v1.md) | Linkadão V1: catálogo de empresas fictícias e app de vagas | V1 | PROPOSTO |
| [0014](0014-escopo-e-evolucao-do-jogo.md) | Escopo e evolução do produto: V1, V2 e V3 | Transversal | CONFIRMADO |
| [0015](v1/0015-progressao-origens-e-atributos.md) | Progressão RPG: origens, atributos, XP e níveis | V1 | regras CONFIRMADAS; efeitos PENDENTES; execução CANDIDATA (Evolução V1) |
| [0016](v1/0016-financiamento-e-economia.md) | Financiamento estudantil e economia da formação | V1 | valor CONFIRMADO, operação PROPOSTA |
| [0017](v1/0017-recrutamento-entrevista-e-estagio.md) | Recrutamento: atributos na entrevista, origem e estágio | V1 | parte CONFIRMADA, fórmula PROPOSTA |
| [0018](v1/0018-remoto-e-minigames.md) | Trabalho remoto, minigames e senioridade | V1 | escopo CONFIRMADO, modelo PROPOSTO |
| [0019](v1/0019-estudo-e-banco-de-questoes.md) | Área de estudos e XP fora do expediente (DevLab V1) | V1 | CONFIRMADO, parâmetros aprovados; execução candidata |
| [0020](v1/0020-vida-domestica-e-qualidade-visual.md) | Vida doméstica: moradias, mobília, pets e visual | V1 | direção CONFIRMADA, regras PROPOSTAS |
| [0021](v2/0021-linkadao-rede-social.md) | Linkadão social: feed satírico fictício | V2 | PLANEJADO, não iniciar |
| [0022](v3/0022-networking-e-reputacao.md) | Networking, indicações e reputação | V3 | PLANEJADO, não iniciar |
| [0023](v1/0023-entrevista-v2-dialogos.md) | Entrevista V2: videochamada e conversa por diálogos | V1 | CONFIRMADO, execução candidata |
| [0024](v1/0024-hud-e-controle-temporal.md) | HUD e controle temporal | V1 | CONFIRMADO, execução candidata |
| [0025](v1/0025-expediente-v2.md) | Expediente V2: pontualidade, sprint, daily, reuniões, XP e Agenda | V1 | parâmetros CONFIRMADOS; lotes 1–3, Videochamada V3, Kanban e Expediente V4 candidatos |
| [0026](v1/0026-saude-v2-autocuidado-e-pet.md) | Saúde V2: autocuidado e companheiro | V1 | interface CONFIRMADA; balanceamento e migração PROPOSTOS; execução PARCIAL |
| [0027](v1/0027-unificacao-contratos-e-expediente.md) | Unificação de Contratos e Expediente | V1 | CONFIRMADO, execução candidata |
| [0028](v1/0028-carreira-v1-cargos-e-elegibilidade.md) | Carreira V1: cargos e elegibilidade | V1 | CONFIRMADO quanto ao bloqueio e aos novos cargos; balanceamento PROPOSTO; execução candidata |
| [0029](v1/0029-motor-d20.md) | Motor de probabilidades D20 | V1 | Regras CONFIRMADAS; balanceamento do piloto PROPOSTO; execução candidata |
| [0030](v1/0030-entregas-deploy-rollback.md) | Releases, deploy, rollback e sustentação | V1 | Ciclo solicitado; balanceamento PROPOSTO; execução candidata |
| [0031](v1/0031-eventos-dinamicos-incidentes.md) | Eventos dinâmicos e incidentes | V1 | Sistema solicitado; balanceamento APLICADO (revisão 2026-12-28); execução candidata |
| [0032](v1/0032-evolucao-corporativa.md) | Evolução corporativa (empresas dinâmicas) | V1 | Sistema solicitado; valores PROPOSTOS; flag desligada; execução candidata |
| [0033](v1/0033-sprint-cinco-dias-corridos.md) | Sprint de cinco dias corridos | V1 | Duração CONFIRMADA; capacidade candidata; execução implementada |
| [0034](v1/0034-rpg-social-jornada-banco.md) | RPG Social V1, jornada flexível e banco de horas | V1 | Regras CONFIRMADAS; flags desligadas; execução candidata |
| [0035](v1/0035-negociacao-salarial.md) | Negociação Salarial V1 | V1 | Regras CONFIRMADAS; flag desligada; execução candidata |
| [0036](v1/0036-desempenho-profissional.md) | Desempenho profissional (6A) | V1 | Parâmetros candidatos; flag desligada; execução candidata |
| [0037](v1/0037-d20-promocao.md) | Avaliação e D20 de promoção (6B) | V1 | Política do D20 CONFIRMADA; flag desligada; execução candidata |
| [0038](v1/0038-promocao-proposta-contrato.md) | Reunião, proposta e contrato da promoção (6C) | V1 | Balanceamento candidato; flag desligada; execução candidata |
| [0039](v1/0039-continuidade-expediente-energia.md) | Continuidade do expediente, refinamento e energia | V1 | Tabela de energia candidata; flag desligada; execução candidata |
| [0040](v1/0040-responsabilidades-por-cargo.md) | Responsabilidades por cargo (6D) | V1 | Catálogo candidato; flag desligada; execução candidata |
| [0041](v1/0041-gestao-de-equipe.md) | Gestão de equipe (6E) | V1 | Balanceamento candidato; flag desligada; execução candidata |

## Governança

### Campos obrigatórios

Todo ADR tem: identificador, título, contexto, problema, decisão, alternativas consideradas, consequências, dependências, versão de destino, status, critérios de aceite, pendências e estratégia de compatibilidade quando aplicável.

Os ADRs 0014 em diante seguem esse modelo desde a criação. Os ADRs 0001 a 0013 mantêm o texto original e ganharam em 2026-12-21 uma seção final "Governança" com os campos que faltavam. A decisão de cada um não mudou.

### Estados

Cada ADR informa três eixos separados. Uma decisão confirmada não significa implementação concluída.

| Estado pedido | Como aparece |
|---|---|
| Decisão confirmada | Decisão CONFIRMADA (pedido explícito do proprietário) ou EM USO (decisão antiga vigente) |
| Proposta aguardando aprovação | Decisão PROPOSTA |
| Funcionalidade planejada | Execução PLANEJADA |
| Funcionalidade parcialmente implementada | Execução PARCIAL |
| Funcionalidade implementada | Execução IMPLEMENTADA (código e teste na branch) |
| Aceite visual pendente | Aceite PENDENTE (candidato integrado) |
| Funcionalidade aprovada | Aceite APROVADO, registrado pelo proprietário |

Uma decisão trocada vira SUPERADA e aponta para a sucessora. Parâmetro de balanceamento só vale depois de aprovado no ADR do domínio.

### Modelo

```markdown
# ADR NNNN — Título

| Campo | Valor |
|---|---|
| Identificador | ADR-NNNN |
| Versão de destino | V1, V2, V3 ou Transversal |
| Status da decisão | CONFIRMADA, PROPOSTA, EM USO ou SUPERADA |
| Status de execução | PLANEJADA, PARCIAL ou IMPLEMENTADA |
| Aceite visual | Não se aplica, PENDENTE, APROVADO ou REPROVADO |
| Data | AAAA-MM-DD |
| Relacionados | links |

## Contexto
## Problema
## Decisão
### Confirmado pelo proprietário
### Proposta aguardando aprovação
## Alternativas consideradas
## Consequências
## Dependências
## Compatibilidade
## Critérios de aceite
## Pendências
## Status
```

### Regras

- Não criar segunda pasta de ADRs.
- Não duplicar decisões do mesmo domínio. Ampliar o ADR existente ou marcar o antigo como SUPERADO.
- Não renumerar nem sobrescrever ADR antigo. Mudança de decisão registra a justificativa no próprio ADR e no `CHANGELOG`.
- Atualizar este índice e o [README-RELEASES.md](README-RELEASES.md) no mesmo lote.
