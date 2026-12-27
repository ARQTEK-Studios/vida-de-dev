# ADR 0004 — Celular como menu central

## Contexto

O jogador vive numa quitinete e precisa de vagas, mensagens, banco, expediente, garagem, agenda e saúde sem uma árvore de menus de desktop.

## Problema

Um menu separado da casa pararia o relógio ou esconderia o lugar onde o personagem está.

## Decisão

O celular abre por cima da cena. O relógio continua. Apps prontos: Linkadão, Contratos, Garagem, Mensagens, Banco, Agenda, Saúde, Estudos e Evolução. Mochila, Imóveis, Casa e AbreFácil aparecem desligados.

A integração candidata V3 usa home vertical e apps em paisagem, sem mudar os IDs. `vagas` é o Linkadão. `empregos` é Contratos. Estudos e Evolução não têm rota no MVP.

## Alternativas

Um HUD com todos os botões na casa apertaria a tela de 844×390.

## Consequências

App novo cabe em 548×204. Ação de jogo continua em `core/`. O celular só chama `Game`.

## Status

Em uso.

## Revisão 2026-12-27 — Agenda V2

Decisão CONFIRMADA pelo pedido do proprietário; execução IMPLEMENTADA como CANDIDATA A ACEITE VISUAL/FUNCIONAL; aceite PENDENTE. A Agenda usa o painel completo à esquerda, como o Linkadão, porque a área legada de 536×204 não comporta seis semanas e uma lista lateral legível. Mantém o telefone à direita, a rota `agenda` e o relógio do jogo. `AgendaCalendario` deriva os compromissos dos sistemas existentes, sem persistência nova. Alternativas consideradas: manter a área legada, que deixaria células pequenas demais, e criar um calendário persistente, que duplicaria dados. Schema 16 inalterado. Detalhes em [agenda-v2-integracao.md](../art/production/agenda-v2-integracao.md).

## Revisão 2026-12-27 — Saúde V2

Decisão de interface CONFIRMADA; execução PARCIAL, CANDIDATA A ACEITE VISUAL/FUNCIONAL; aceite PENDENTE. Saúde mantém a rota `saude` e usa o painel completo à esquerda, com as abas Saúde, Autocuidado e Pet e rodapé fixo. O tema é local. Schema 16 inalterado. Ver [ADR 0026](v1/0026-saude-v2-autocuidado-e-pet.md).

## Revisão 2026-12-27 — Unificação de Contratos e Expediente

O aplicativo Expediente saiu da navegação. AbreFácil ocupa sua posição na primeira página e continua indisponível. As rotas `trabalho` e `expediente` abrem Contratos. Ver [ADR 0027](v1/0027-unificacao-contratos-e-expediente.md). Aceite PENDENTE.

## Governança

Seção acrescentada em 2026-12-21 para seguir o modelo do [índice](README.md#governança). A decisão acima não mudou.

| Campo | Valor |
|---|---|
| Identificador | ADR-0004 |
| Versão de destino | Transversal |
| Status da decisão | EM USO |
| Status de execução | IMPLEMENTADA |
| Aceite visual | PENDENTE para o Celular V4 candidato (V3 paisagem reprovado, só rollback); ver `docs/art/production/celular-v4-integracao.md` |
| Dependências | 0002 |
| Critérios de aceite | Apps abrem por cima da cena sem parar o relógio |
| Pendências | Apps Mochila, Imóveis, Casa e AbreFácil desligados |
| Compatibilidade | App novo entra no mesmo celular |
