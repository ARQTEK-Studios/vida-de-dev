# ADR 0037 — Avaliação e D20 de promoção (sublote 6B)

| Campo | Valor |
|---|---|
| Identificador | ADR-0037 |
| Versão de destino | V1 |
| Status da decisão | Política do D20 CONFIRMADA pelo pedido do proprietário em 2026-12-29. Transições, oportunidades e requisitos CANDIDATOS |
| Status de execução | IMPLEMENTADA, flag desligada até aceite |
| Aceite visual | PENDENTE |
| Relacionados | [0028](0028-carreira-v1-cargos-e-elegibilidade.md), [0029](0029-motor-d20.md), [0032](0032-evolucao-corporativa.md), [0036](0036-desempenho-profissional.md), [0038](0038-promocao-proposta-contrato.md) |

## Decisão

- Política exclusiva em `MotorD20`: `bonus_promocao`, `previa_promocao`, `calcular_promocao` e `registrar_promocao`. `calcular` e `calcular_social` não mudaram.
- Faces 1 a 8 são falha crítica (40%). Face 20 é sucesso crítico (5%). Faces 9 a 19 comparam `d20 + floor(desempenho * 11 / 100)` com a dificuldade 20. Críticos têm prioridade.
- Cada tentativa usa o sorteio independente de `MotorD20.sortear`, sem compensação entre tentativas.
- Flag `promocoes_v1` em `data/carreira/d20_v1.json`, `false`, dependente de `desempenho_v1`. Na sessão: `-- --promocoes-v1` liga as duas.
- `core/promocoes.gd` e `data/carreira/promocoes_v1.json` definem transições não lineares, oportunidades da empresa e requisitos obrigatórios.
- O jogador pode pedir avaliação sem cumprir os requisitos. Uma aprovação sem requisitos, sem oportunidade ou com restrição da empresa não gera proposta, mesmo no sucesso crítico.
- O nível geral do personagem não define o cargo.
- Cargos avançados continuam fora do feed de vagas.

## Detalhe

[Promoções e carreira](../../gameplay/promocoes-carreira.md).

## Aceite

Transições, oportunidades, requisitos e a decisão de ligar a flag ficam PENDENTES.
