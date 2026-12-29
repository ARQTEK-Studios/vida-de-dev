# Stacks antigas — consumidores e transição proposta

2026-12-27. A Evolução (`GameState.progressao`) passa a ser a fonte oficial de conhecimento técnico: Front-end, Back-end, DevOps, IA e QA, de 1 a 100. **Este documento propõe a substituição dos consumidores restantes. Nenhum valor foi convertido.**

`GameState.stacks` guarda front, back, mobile, devops e dados, de 0 a 5. Está congelado desde 2026-12-24.

## Consumidores dos valores antigos

| Consumidor | Comportamento atual | Substituição proposta |
|---|---|---|
| `core/catalogo.gd` (`ORIGENS`) e `core/simulation.gd` | Cada origem inicia com 3 pontos antigos: Faculdade Back-end 2 e Dados 1; Bootcamp Front-end 2 e Back-end 1; Autodidata Front-end 1, Back-end 1 e DevOps 1. | Depois da aprovação, novas partidas deixam de receber stacks antigas. Manter os valores dos saves existentes como histórico. |
| `core/game_state.gd` | Declara, salva e carrega `stacks`. | Preservar o campo durante a transição. Remover somente em migração aprovada. |
| `core/processo_seletivo.gd`, `montar_teste` | Cada ponto antigo elimina uma alternativa errada de uma pergunta, até metade do teste. | Calcular as ajudas a partir da Evolução, com limite aprovado. Manter o teste já montado como está. |
| `core/processo_seletivo.gd`, `tempo_por_pergunta` | 25 segundos + 3 por ponto antigo; menos 8 com energia abaixo de 30; mínimo de 12. | Usar a mesma leitura da Evolução para o bônus de tempo, preservando a penalidade de cansaço. |
| Entrevistas: `core/dialogo_entrevista.gd`, `core/processo_seletivo.gd` | Não leem os valores de `s.stacks`. A stack da vaga seleciona as árvores de diálogo. A impressão inicial recebe bônus da Faculdade e penalidade por remarcação. O validador reconhece opções com `requer`, mas o catálogo atual não define bônus por stack antiga. | Manter a especialidade da vaga para escolher o diálogo. Se forem aprovados efeitos de atributos na entrevista, ler a Evolução por um adaptador comum. |
| `core/desafios_trabalho.gd`, `nivel`; `ui/computador_trabalho.gd` | Poderes do minigame usam o maior valor entre a stack antiga e o atributo da Evolução dividido por 20. Mobile lê Front-end; Dados lê IA. | Ler somente a Evolução, considerando as equivalências aprovadas. Engenharia de Dados deve usar Back-end como principal. |
| Elegibilidade: `core/carreira.gd` | **Já usa somente a Evolução.** | Concluído no lote 1. |
| `core/linkadao.gd`, `ui/linkadao/detalhe_oportunidade.gd`, `data/linkadao/textos_v1.json` | `stack_jogador` alimenta o detalhe antigo, que mostra o nível de 0 a 5 e o efeito no teste. O detalhe atual mostra os requisitos da Evolução. | Retirar `stack_jogador` e o texto antigo quando o componente antigo for removido ou atualizado. |
| Motor D20 | Ainda não implementado. | No lote 2, receber somente habilidades da Evolução. Ver [proposta do D20](../architecture/d20-proposal.md). |
| `core/consequencias.gd`, `_encerrar`; `scenes/fim_de_jogo/fim_de_jogo.gd` | Grava a soma das stacks antigas em `fim_de_jogo.skills` e mostra esse número. | Gravar nos novos encerramentos o level e as cinco habilidades da Evolução. Resumos antigos continuam exibindo o valor gravado. |
| `core/saude_personagem.gd`, `scenes/celular/app_saude.gd`, `data/celular_v4/saude_v2.json` | Mostram as stacks antigas como "Stacks anteriores", ao lado das habilidades da Evolução. | Manter como histórico enquanto existirem esses dados. |
| `core/trabalho.gd`, `core/game_state.gd` | `s.trabalho.experiencia` permanece como histórico da progressão descontinuada. | Preservar como histórico. |

## Uso do nome da stack como classificação

Estes arquivos usam a stack para classificar conteúdo e não medem o conhecimento do personagem:

- `core/gerador_vagas.gd` e `core/catalogo_linkadao.gd`: geram e classificam vagas.
- `core/banco_perguntas.gd`: seleciona perguntas do teste.
- `core/dialogo_entrevista.gd`: seleciona entrevistas.
- `core/quadro_sprint.gd` e `core/desafios_trabalho.gd`: selecionam atividades e desafios.
- `core/contratacao.gd`, `core/contratos_v2.gd` e `core/carreira.gd`: guardam ou exibem a área do contrato.
- `tools/validar_linkadao.py`: valida as stacks das empresas.

Esses identificadores podem continuar como classificação de vagas. `CatalogoCargos.especialidade_da_vaga` distingue Ciência de Dados e Engenharia de Dados pelo título, sem regravar a vaga. O feed ainda gera front, back, mobile, devops e dados; incluir IA, QA e Full Stack como vagas geradas exige conteúdo próprio de teste, entrevista e trabalho.

Testes que preparam ou verificam valores antigos: `test_carreira.gd`, `test_desafios_trabalho.gd`, `test_estudos.gd`, `test_expediente_lote3.gd`, `test_game_state.gd`, `test_linkadao.gd`, `test_novo_jogo_v2.gd`, `test_processo_seletivo.gd`, `test_progressao.gd`, `test_simulation.gd`, `verificar_desktop.gd` e `verificar_expediente_v4.gd`.

## Substituição progressiva proposta

1. **Aprovar a política para saves anteriores.** Comparar três opções:
   - Preservar os benefícios antigos como um bônus histórico separado, sem somar pontos à Evolução.
   - Conceder pontos de compensação escolhidos pelo jogador, uma única vez.
   - Encerrar os benefícios antigos e usar somente a Evolução.
   
   Recomendação: preservar temporariamente os benefícios já conquistados como bônus histórico, sem converter valores, e apresentar ao jogador a diferença antes de qualquer mudança definitiva.
2. **Criar uma leitura central**, somente leitura, que devolva as habilidades da Evolução para uma especialidade. Para combinações, aprovar os pesos. Uma opção é dar peso maior às habilidades principais.
3. **Migrar primeiro a apresentação:** resumo de fim de jogo e detalhe antigo do Linkadão.
4. **Migrar os efeitos de jogo**, um consumidor por vez e com feature flag: teste técnico, poderes dos minigames e, se aprovado, entrevistas.
5. **Implementar o D20** já com a leitura da Evolução.
6. **Encerrar a inicialização das stacks antigas** em partidas novas quando nenhum consumidor depender delas.

Em cada etapa, executar a suíte e comparar os efeitos antes e depois em saves antigos e novos. Qualquer campo persistente novo exige migração de schema.

## Escala para discussão

O minigame já usa `atributo ÷ 20`, limitado a 0–5. Essa divisão é apenas uma referência existente: um atributo 100 resulta em 5, e valores abaixo de 20 resultam em 0. Adotá-la nos outros sistemas reduziria benefícios de alguns personagens e precisa de aprovação. A elegibilidade não usa essa divisão; ela compara diretamente os valores de 1 a 100.
