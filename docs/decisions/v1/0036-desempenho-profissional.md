# ADR 0036 — Desempenho profissional (sublote 6A)

| Campo | Valor |
|---|---|
| Identificador | ADR-0036 |
| Versão de destino | V1 |
| Status da decisão | Pesos e parâmetros CANDIDATOS, aguardando aprovação |
| Status de execução | IMPLEMENTADA, flag desligada até aceite |
| Aceite visual | PENDENTE |
| Relacionados | [0028](0028-carreira-v1-cargos-e-elegibilidade.md), [0031](0031-eventos-dinamicos-incidentes.md), [0034](0034-rpg-social-jornada-banco.md), [0035](0035-negociacao-salarial.md), [0037](0037-d20-promocao.md) |

## Contexto

O jogo já registrava entregas, bugs, deploys, incidentes, dailies, confiança e habilidades, mas não havia um indicador consolidado por contrato nem histórico de sprints cumpridas.

## Decisão

- `core/desempenho.gd` calcula uma nota de 0 a 100 por contrato. Configuração em `data/carreira/desempenho_v1.json`.
- Flag `desempenho_v1` em `data/carreira/d20_v1.json`, `false`. Na sessão: `-- --desempenho-v1`.
- Pesos candidatos: qualidade técnica 25%, habilidades técnicas 20%, confiança do gestor 20%, cumprimento das sprints 15%, trabalho em equipe 10%, tempo de empresa 10%.
- O indicador só observa. Não concede nem retira XP, confiança, dinheiro ou reputação.
- `Desempenho.avaliar(s, cargo_pretendido)` aceita um cargo pretendido opcional e não grava nada.
- Hora extra é neutra (revisão de 2026-12-29, junto com o [ADR 0039](0039-continuidade-expediente-energia.md)). Entregas feitas em hora extra contam como as demais, e o prazo depende só da data de entrega. Não há bônus nem penalidade direta, nem desconto de confiança ou XP. O campo antigo `extra` de saves anteriores é ignorado.
- Daily dispensada por falta de energia (`sem_energia`) não entra na nota de equipe.
- Histórico opcional em `emprego.desempenho`, com chaves idempotentes. Ao encerrar o contrato, `candidatura.desempenho_final` guarda a última nota. Schema 17, sem migração.
- Interface: aba Carreira no app Contratos, com painel e detalhe da avaliação.
- A Negociação Salarial V1 continua usando a reputação dos eventos dinâmicos. A integração futura fica em `NegociacaoSalarial.indicadores`.

## Detalhe

[Promoções e carreira](../../gameplay/promocoes-carreira.md).

## Aceite

Aceite visual e funcional, os pesos e a decisão de ligar a flag ficam PENDENTES.
