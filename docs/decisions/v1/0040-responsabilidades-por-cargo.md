# ADR 0040 — Responsabilidades por cargo (6D)

| Campo | Valor |
|---|---|
| Identificador | ADR-0040 |
| Versão de destino | V1 |
| Status da decisão | Escopo definido pelo pedido do proprietário em 2026-12-29. Catálogo de atividades, permissões e desafios CANDIDATO |
| Status de execução | IMPLEMENTADA, flag desligada até aceite |
| Aceite visual | PENDENTE |
| Relacionados | [0018](0018-remoto-e-minigames.md), [0036](0036-desempenho-profissional.md), [0037](0037-d20-promocao.md), [0038](0038-promocao-proposta-contrato.md), [0039](0039-continuidade-expediente-energia.md), [0041](0041-gestao-de-equipe.md) |

## Decisão

- O sublote fica atrás de `responsabilidades_v1` em `data/carreira/d20_v1.json`, desligada por padrão. Revisão com `godot -- --responsabilidades-v1`.
- `data/carreira/responsabilidades_v1.json` guarda, para os dez cargos, senioridade, responsabilidades, permissões, atividades, features e desafios. `core/responsabilidades.gd` lê esse catálogo.
- O cargo vem do contrato (`Promocoes.cargo_atual`). O nível geral do jogador nunca substitui o cargo. Só quando o vínculo não indica cargo conhecido vale o critério antigo do quadro (`QuadroSprint.nivel_legado`).
- Com a flag ligada, `QuadroSprint.nivel_do_emprego` devolve o cargo atual. A manutenção do nível anterior à promoção ([ADR 0038](0038-promocao-proposta-contrato.md)) continua valendo só com a flag desligada.
- Cada card novo recebe `cargo`, `especialidade`, `responsabilidade`, `habilidade` e, quando cabe, `gestao`. O título combina a atividade do cargo com um alvo da especialidade.
- A promoção muda as permissões na hora. Cards já existentes mantêm título, cargo e andamento; a próxima sprint e o próximo refinamento usam o novo cargo.
- Os desafios do cargo se somam ao conteúdo existente do cargo ou da stack. Cards antigos usam o cargo atual.
- Atividades de gestão custam a energia `custos_energia.gestao` de `data/expediente_v2/equipe_v1.json` quando `continuidade_v1` está ligada.
- O quadro ganha o botão Cargo, que abre as responsabilidades e permissões. Com equipe ativa, o mesmo botão vira Equipe.
- Cargos avançados continuam fora do feed. `--cargo-revisao=<id>` troca o cargo só na sessão de revisão. Os cards gerados nessa sessão ficam no save, então a revisão deve usar uma cópia.
- Schema 17, sem migração. Os campos são opcionais e só aparecem com a flag ligada.

## Fora deste lote

Minigames especializados de arquitetura e liderança (6F). As atividades de gestão ainda são resolvidas pelos desafios existentes.

## Detalhe

[Responsabilidades e equipe](../../gameplay/responsabilidades-equipe.md).
