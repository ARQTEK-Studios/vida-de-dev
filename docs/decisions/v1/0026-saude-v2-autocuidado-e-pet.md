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

## Revisão 2026-12-27 — Balanceamento de energia, estresse e sono (candidato)

Decisões do proprietário: aplicar a tabela proposta; quem apaga recebe a regra nova mais a penalidade; o sono deixa de dar humor, e os demais efeitos da noite continuam.

- `core/balanceamento.gd` centraliza os valores. Estudo simples +1/−3, intermediário +2/−5, avançado +3/−8 (DevLab: faixas 1–2, 3 e 4–5; substitui a tabela 5/7/9/11/13). Trabalho simples +2/−4, intermediário +3/−6, complexo +5/−9 (1–2, 3 e 5+ pontos); card de bug é retrabalho +4/−5. Daily +1/−1, com o +2 de conflito que já existia. Correta, parcial ou errada desgastam igual (o erro já cobra em bugs; antes, errada dava +6 de estresse). Modo manual e ajuda do colega reduzem a energia na mesma proporção de antes (base 14), mínimo 1. Hora extra fica na tabela, sem ação no jogo.
- Sono: energia +45% do máximo; estresse ×0,70 com arredondamento para cima; apagou soma +6 depois. Sem +4 de humor do sono e sem o −6 de humor de quem apagou. A insônia por burnout (alívio de só 2) foi substituída pela regra dos 30%.
- Saúde: burnout, AVC e o alerta passam a olhar o pico de estresse do dia, para a redução do sono não esconder dias no limite.
- Autocuidado, pet e contas: efeitos preservados. Sem atividade nova.

Aceite: PENDENTE (CANDIDATA A ACEITE VISUAL/FUNCIONAL).

## Revisão 2026-12-27 — Academia V1 e contrato de cutscenes (candidato)

Decisão do proprietário: aprovar a Academia com 60 min, custo base R$ 30 (escala regional), energia −15, humor +8, estresse −12, uma vez por dia (`Consequencias.CUIDADOS["academia"]`). Sai de `CatalogoAutocuidado.PENDENTES`.

**Contrato de cutscene de autocuidado** (`ui/cutscene_autocuidado.gd`, `CutsceneAutocuidado`): componente só visual. Recebe fundo, atores, animação e tempos; emite `concluida` uma vez ou `cancelada`. Não toca em saldo, tempo, indicadores nem save. Quem abre (a Saúde) valida antes por uma cópia da confirmação, pausa o relógio pelo motivo `cutscene`, e ao concluir aplica a regra por `Game.confirmar_cuidado_saude` (revalida e consome a confirmação). Entrada bloqueada durante a cena; com "Reduzir movimento", quadro parado breve. Transições de até 1 s; total máximo de 10 s. Uma atividade usa cutscene quando `CatalogoAutocuidado.VISUAL[id]["cutscene"]` existe. Caminhada, cinema e pet não foram abertos.

**Fundo regional** (`core/catalogo_academia.gd`): residência atual → país por `Feriados.pais_da_regiao` → chave de arte; sem país, sem arte, lugar fora do catálogo ou recurso ausente: neutro. Brasil sem litoral (Minas Gerais, Distrito Federal, Amazonas) usa o neutro. Uruguai, Holanda, Irlanda e Polônia ainda não têm arte. `jp`, `ca` e `fr` reservados.

**Daily:** a política dos demais cuidados vale aqui (aviso na confirmação e duração mantida). Parar na daily seria regra nova.

Detalhe em [docs/art/production/academia-v1-integracao.md](../../art/production/academia-v1-integracao.md). Aceite: PENDENTE.

## Revisão 2026-12-27 — Sono V1 (candidato)

A ação Dormir da interface abre uma cutscene em primeira pessoa por `Game.iniciar_sono()`, a partir da casa, do painel de fim do dia, da API antiga do celular e do expediente. `CutsceneSono` estende `CutsceneAutocuidado`; `ui/fluxo_sono.gd` usa a pausa `cutscene` da Academia V1. Aos 6 s, no preto completo, `Game.dormir()` executa `Simulation.dormir()` uma vez e salva. Retorno automático aos 6,4 s; com reduzir movimento, quadro parado e fades em 1,2 s.

`CatalogoSono` escolhe quarto e coberta pelo imóvel atual e a paisagem pela residência e pelo relógio, com prioridade para a paisagem oficial da residência. Casas usam jardim neutro. O interior preserva a luz quente pintada.

Regras preservadas: energia +45, estresse ×0,70 arredondado para cima, +6 de estresse às 23:00, humor sem alteração direta, calendário, pet, banco, expediente e saúde. Sem campo novo no save (schema 16). Interromper antes do preto não aplica o sono; depois do preto, o sono salvo permanece.

Alternativa descartada: aplicar o sono no clique e só então animar, porque a janela deixaria de mostrar o período em que o personagem foi dormir. Detalhe e matriz em [Sono V1](../../art/production/sono-v1-integracao.md). Aceite: PENDENTE.


## Status

CANDIDATA A ACEITE VISUAL/FUNCIONAL. O lote 4 do Expediente V2 não foi iniciado por esta tarefa.
