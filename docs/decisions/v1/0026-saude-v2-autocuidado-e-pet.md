# ADR 0026 — Saúde V2: autocuidado e companheiro

| Campo | Valor |
|---|---|
| Identificador | ADR-0026 |
| Versão de destino | V1 |
| Status da decisão | Interface CONFIRMADA pelas referências aprovadas; balanceamento novo, limite diário e migração PROPOSTOS |
| Status de execução | PARCIAL |
| Aceite visual | PENDENTE |
| Data | 2026-12-27 |
| Relacionados | [0002](../0002-core-e-eventos.md), [0003](../0003-persistencia-versionada.md), [0004](../0004-celular-menu.md), [0007](../0007-animacao-e-acessibilidade.md), [0011](../0011-cuidados-pets-v2.md), [0015](0015-progressao-origens-e-atributos.md) |

## Contexto

O app Saúde usava a área legada do celular e oferecia caminhada, café e lanche, terapia e cuidado do pet. O personagem e o pet têm indicadores em sistemas separados.

## Problema

O redesign aprovado reúne saúde, autocuidado e pet em três abas. Parte das novas atividades depende de valores, de um campo de estresse do pet e da Mochila, que ainda não existem.

## Decisão

### Confirmado pelo proprietário

- Painel à esquerda e celular à direita, com abas compactas Saúde, Autocuidado e Pet, alinhadas à esquerda, e rodapé fixo.
- Mostrar dados reais do personagem, bônus ativos, hard skills de `Progressao` e necessidades do pet.
- Confirmar duração, custo e efeitos antes de executar uma atividade.
- Preservar regras de saúde, fins de carreira, economia, progressão e save até nova aprovação.

A interface está integrada como CANDIDATA A ACEITE VISUAL/FUNCIONAL. Detalhes em [saude-v2-integracao.md](../../art/production/saude-v2-integracao.md).

### Proposta aguardando aprovação

Todos os valores desta seção são **propostas e não foram aplicados**. Os custos são valores-base em reais, sujeitos ao mesmo ajuste regional dos cuidados atuais.

| Atividade | Duração | Custo ou item | Personagem | Pet | Limite proposto |
|---|---|---|---|---|---|
| Caminhada (existente, manter) | 30 min | Grátis | +6 humor, −10 estresse, −8 energia | — | 1 por dia |
| Cinema | 120 min | R$ 40 | +16 humor, −18 estresse, −3 energia | — | 1 por dia |
| Academia | 60 min | R$ 25 por sessão | +10 humor, −15 estresse, −18 energia | — | 1 por dia |
| Passear com o companheiro | 40 min | Grátis | +8 humor, −3 energia | −25 estresse, −20 falta de atenção, +10 cansaço | 1 por dia, compartilhado entre Autocuidado e Pet |
| Alimentar | 10 min | 1 ração da Mochila | — | −50 fome | 3 por dia |
| Dar água | 5 min | Grátis | — | −55 sede | 3 por dia |
| Brincar com pet | 20 min | Grátis | +6 humor, −3 energia | −20 estresse, −25 falta de atenção, +5 cansaço | 1 por dia |
| Dar petisco | 5 min | 1 petisco da Mochila | — | −15 estresse, −5 fome | 1 por dia |

- **Limite diário:** manter cada atividade existente uma vez por dia. Para o personagem, permitir no máximo 3 atividades de autocuidado por dia, contando caminhada, cinema, academia, passeio com o companheiro, café e lanche, terapia e o cuidado atual do pet. Alimentar, dar água, brincar e dar petisco teriam somente os limites próprios da tabela. O contador reinicia ao começar um novo dia do jogo.
- **Passeio e espécies:** cães e gatos usam o mesmo id `passeio_pet` nas duas abas. Para o peixe, o passeio fica indisponível; a brincadeira continua disponível como interação no aquário.
- **Estresse do pet:** iniciar em 15 para cães e gatos e em 10 para peixes. Aumentar 0,03 por minuto de jogo acordado (1,8 por hora). Enquanto fome ou sede estiver no limiar atual, acrescentar 0,02 por minuto, uma única vez. Não aumentar durante o sono. Limitar todos os valores a 0–100.
- **Bloqueios:** não permitir ação se faltar dinheiro, energia ou item; não consumir alimento ou água se a necessidade correspondente for zero. Bloquear novas atividades durante pausa manual, daily em andamento ou decisão pendente do expediente. Bloquear uma nova atividade se ela ultrapassar 23:00 ou atravessar o início de um evento obrigatório, ou encerrá-la nesse evento sem aplicar efeitos parciais. Recomendação: bloquear antes de iniciar.
- **Mochila:** enquanto ela não existir, a recomendação é manter Alimentar e Dar petisco bloqueados. Uma alternativa para liberar antes seria cobrar R$ 15 por ração e R$ 8 por petisco, também dependente de aprovação.

#### Migração proposta

A interface atual **não exige migração** e mantém o schema 16. O estresse do pet exige um novo campo persistente.

1. Antes de migrar, guardar uma cópia do save atual.
2. Criar o passo 16 → 17, ou da versão vigente no momento da implementação para a seguinte, e atualizar `to_dict`, `from_dict` e `migrar`.
3. Para personagem com cão ou gato, adicionar `pet.necessidades.estresse = 15`; para peixe, `10`. Personagem sem pet continua com `pet` vazio.
4. Preservar fome, sede, atenção, cansaço, dinheiro, progressão e as atividades já feitas no dia (`saude.dia_acoes` e `saude.acoes_dia`).
5. Registrar as novas atividades em `saude.acoes_dia` não basta para ações repetíveis. Proposta: adicionar `saude.contagem_dia`, um dicionário de id para quantidade, inicializado com 1 para cada ação já feita no dia, e zerá-lo na virada do dia.
6. Atualizar `NecessidadesPet` e `ComportamentoPetV2` para preservar o novo campo ao normalizar, avançar o tempo e gravar. O motor atual copia somente as chaves conhecidas.
7. Tornar a migração idempotente e testar saves com cão, gato, peixe e sem pet, além de salvar e recarregar. Para voltar à versão anterior, restaurar a cópia anterior.

## Alternativas consideradas

- Manter a área legada de 548×204: não comporta as três abas e os cartões da referência.
- Usar a falta de atenção do pet como estresse: misturaria duas necessidades diferentes.
- Habilitar atividades com valores provisórios: aplicaria balanceamento sem aprovação.

## Consequências

As atividades existentes continuam funcionando, agora com confirmação. Cinema, academia, passeio compartilhado, alimentação, água, brincadeira e petisco aparecem como indisponíveis e não consomem recursos.

## Dependências

`Consequencias`, `Progressao`, `NecessidadesPet`, `CompositorPet`, `Game` e, para alimentação e petisco, a futura Mochila.

## Compatibilidade

Schema 16 sem alteração. A aba selecionada e a confirmação são transitórias.

## Critérios de aceite

Navegação sem consumo, indicadores sincronizados, confirmação antes da execução, bloqueios sem consumo, execução única, estado sem pet, rolagem e rodapé fixo. Testes em `tests/test_saude_v2.gd` e `tests/verificar_saude_v2.gd`. Os critérios que dependem das novas atividades continuam pendentes.

## Pendências

Aprovação do balanceamento, do limite diário e da migração; implementação das novas atividades; Mochila; ícones próprios de cinema e academia; aceite visual e funcional do proprietário.

## Status

CANDIDATA A ACEITE VISUAL/FUNCIONAL. O lote 4 do Expediente V2 não foi iniciado por esta tarefa.
