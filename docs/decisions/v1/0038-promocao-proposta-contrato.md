# ADR 0038 — Reunião, proposta e alteração contratual da promoção (sublote 6C)

| Campo | Valor |
|---|---|
| Identificador | ADR-0038 |
| Versão de destino | V1 |
| Status da decisão | Fluxo definido pelo pedido do proprietário em 2026-12-29. Balanceamento CANDIDATO |
| Status de execução | IMPLEMENTADA, flag desligada até aceite |
| Aceite visual | PENDENTE |
| Relacionados | [0035](0035-negociacao-salarial.md), [0036](0036-desempenho-profissional.md), [0037](0037-d20-promocao.md) |

## Decisão

- A solicitação fica nos detalhes do contrato ativo e na aba Carreira do app Contratos. Nenhum app novo.
- A empresa pode convidar para uma avaliação espontânea ao dormir.
- A reunião usa a Videochamada V3 com `FiguraPersonagem`, por `ui/videochamada_trabalho.gd` e `ui/controlador_jornada.gd`.
- Os argumentos vêm do histórico de desempenho e não indicam a melhor escolha. O argumento não altera a fórmula do D20; ele ajusta a posição salarial da proposta.
- `Game.promocao` grava o D20 e o resultado antes de devolver a reação e desfaz tudo se a gravação falhar.
- Cargo e salário só mudam depois do aceite explícito. A proposta pode ser aceita, recusada ou negociada uma vez.
- O cargo muda no aceite. O salário usa o reajuste pendente da Negociação Salarial V1 e entra na folha do próximo ciclo.
- Um reajuste salarial pendente é incorporado à proposta e substituído por ela no aceite. Enquanto há proposta aberta, a negociação salarial fica bloqueada.
- Notificações chegam em Mensagens com atalho para Carreira.
- Dados opcionais em `emprego.promocoes`. Ao encerrar o contrato, `candidatura.promocoes` preserva o histórico profissional. Schema 17, sem migração.
- O impacto na confiança da falha crítica está aplicado em 0 até aprovação.

## Fora deste lote

6D responsabilidades por cargo, 6E gestão de equipe e 6F minigames. As novas responsabilidades da proposta são a descrição do catálogo. As atividades próprias de cada cargo ainda não mudam o expediente: `QuadroSprint.nivel_do_emprego` mantém o nível anterior à primeira promoção.

Atualização de 2026-12-29: 6D e 6E estão nos [ADR 0040](0040-responsabilidades-por-cargo.md) e [ADR 0041](0041-gestao-de-equipe.md). Com `responsabilidades_v1` ligada, o expediente usa o cargo promovido.

## Detalhe

[Promoções e carreira](../../gameplay/promocoes-carreira.md).

## Aceite

Aceite visual e funcional, balanceamento e a decisão de ligar a flag ficam PENDENTES.
