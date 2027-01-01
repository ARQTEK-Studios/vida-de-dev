# Diretórios

```text
core/            Regras puras e dados de partida
autoload/        Settings, SaveSystem, UiTheme, Transicao, Game, Som
ui/              Peças de interface e o paper doll
scenes/          Telas jogáveis e o Character Lab
assets/          Submódulo `vida-de-dev-assets`: PNG renderizados, fontes OFL, WAV de áudio, manifests de personagem
data/            perguntas.json, entrevista.json (rollback) e entrevista_v2/dialogos.json
tools/           Geradores Python e validadores
tests/           test_*.gd e verificar_*.gd
docs/            Esta documentação, inclusive docs/art/production/
referencia/      Prévia e prancha, fora do jogo. Tem .gdignore
_arquivo_local/  ZIP, backup, relatório e temporário. Tem .gdignore
```

`tools/`, `referencia/` e `_arquivo_local/` têm `.gdignore`. `.godot/` é cache local. ZIP novo não fica na raiz.

## core/

| Arquivo | Responsabilidade |
|---|---|
| `game_state.gd` | Dados da partida, schema 17, `migrar` |
| `estudos.gd` | DevLab: acesso, tentativa, aplicação e histórico (ADR 0019) |
| `devlab_regras.gd`, `devlab_sessao.gd` | DevLab: avaliação pura dos sete modos e estado da tentativa na UI |
| `game_clock.gd` | 07:00–23:00; no ritmo normal, 960 s reais por dia |
| `calendario.gd` / `feriados.gd` | Data civil e feriados |
| `simulation.gd` | Nova partida, avançar tempo, dormir |
| `finance.gd` | INSS, CLT, formatação |
| `banco.gd` | Extrato, contas, folhas |
| `catalogo.gd` | Pets, origens, regiões, vagas antigas, chefes, recrutadores |
| `catalogo_pets.gd` | Arte dos pets: id real, chave V2, SpriteFrames, cache e fallback |
| `catalogo_novo_jogo_v2.gd` | Arte, propostas visuais e resolvedor de pose do Novo Jogo V2 |
| `catalogo_moradias_v1.gd` | Manifesto, região, período, mobília, revisão V1.2 e âncoras das moradias |
| `catalogo_sono.gd` | Sono V1: quarto, coberta e paisagem da cutscene de dormir |
| `catalogo_caminhada_v3a.gd` | Piloto candidato de caminhada: preset exato, fase e caminhos |
| `catalogo_caminhada_v3b.gd` | Preset exato V3B.1 com barba longa e óculos |
| `catalogo_caminhada_v3c.gd` | Caminhada modular V3C.2: 72 geometrias, atlases e cabeças direcionais |
| `catalogo_caminhada.gd` | Resolvedor único: prefere V3C.2 e mantém V3A/V3B.1 para rollback |
| `catalogo_porta_v3b.gd` | Batente, sete quadros e altura livre da porta |
| `navegacao_piso_moradia.gd` | Planeja pontos livres no piso. Não desloca o ator |
| `rotina_casa_v3b.gd` | Rotina visual inicial e atividades futuras sem pose |
| `contato_palco_v21b.gd` | Matemática de âncora do piloto de contato. Não desenha. |
| `ancoras_palco_novo_jogo.gd` | Âncoras do palco do Novo Jogo, da arte do estúdio para a vitrine |
| `validacao_novo_jogo.gd` | Nome do dev, nome do pet, origem e região na criação |
| `pets_v2/necessidades_pet.gd` | Déficits do pet no save e contexto da casa |
| `pets_v2/comportamento_pet_v2.gd` | Máquina de estados do pet, sem cena e sem save |
| `pets_v2/motor_rota_pet_v2.gd` | Interpolação entre pontos já validados |
| `aparencia.gd` | Ids de aparência e normalização do save |
| `catalogo_paper.gd` | Caminhos da coleção aprovada |
| `contrato_personagem.gd` | Lê `prova.json` |
| `expressoes.gd` | Rosto a partir de energia, estresse, humor e contexto |
| `processo_seletivo.gd` | Candidatura até entrevista |
| `contratacao.gd` | Proposta, emprego, pagamentos |
| `banco_perguntas.gd` | Lê `data/*.json` |
| `dialogo_entrevista.gd` | Entrevista V2: catálogo de diálogos, validação, sessão, embaralhamento e registro pelo `ProcessoSeletivo` |
| `gerador_vagas.gd` | Feed do Linkadão. Sorteia a empresa no catálogo do Linkadão |
| `catalogo_linkadao.gd` | Lê `data/linkadao/`: empresas, integração, identidade e textos |
| `linkadao.gd` | Oportunidade para a tela, filtros, busca, estado do botão e candidatura pelo `ProcessoSeletivo` |
| `catalogo_cargos.gd` | Lê `data/carreira/`: cargos, especialidades, requisitos, conteúdo e feature flags |
| `carreira.gd` | Compatibilidade técnica da vaga pela Evolução e senioridade por contrato (ADR 0028) |
| `motor_d20.gd` | Motor central do D20 e tentativas persistentes (ADR 0029) |
| `piloto_d20.gd` | Piloto do D20 no expediente, sob feature flag (ADR 0029) |
| `releases.gd` | Releases, deploy, rollback e sustentação, sob a flag `entregas_v1` (ADR 0030) |
| `eventos_dinamicos.gd` | Eventos dinâmicos, dailys contextuais e incidentes, sob a flag `eventos_v1` (ADR 0031) |
| `rpg_social.gd` | Rolagem social invisível sobre o D20, sob `rpg_social_v1` (ADR 0034) |
| `jornada_flexivel.gd` | Escolha no fim do expediente, hora extra e desgaste, sob `jornada_flexivel_v2` (ADR 0034) |
| `banco_horas.gd` | Fechamento mensal, pagamento e banco de horas, sob `banco_horas_v1` (ADR 0034) |
| `negociacao_salarial.gd` | Reajuste salarial, cooldown, teto e vigência, sob `negociacao_salarial_v1` (ADR 0035) |
| `desempenho.gd` | Indicador de desempenho por contrato, sob `desempenho_v1` (ADR 0036) |
| `promocoes.gd` | Transições, avaliação, proposta e aceite de promoção, sob `promocoes_v1` (ADR 0037 e 0038) |
| `continuidade_expediente.gd` | Ciclo contínuo, refinamento, backlog e histórico, sob `continuidade_v1` (ADR 0039) |
| `energia_atividade.gd` | Custos e bloqueios de energia, sob `continuidade_v1` (ADR 0039) |
| `responsabilidades.gd` | Catálogo de responsabilidades, permissões e atividades por cargo, sob `responsabilidades_v1` (ADR 0040) |
| `equipe.gd` | Domínio reutilizável de equipes e NPCs (ADR 0041) |
| `equipe_expediente.gd` | Liga a equipe ao expediente, sob `equipe_v1` (ADR 0041) |
| `eventos_equipe.gd` | Eventos de gestão de pessoas (ADR 0041) |
| `trabalho.gd` | Jornada, sprint, colegas |
| `quadro_sprint.gd` | Quadro de sprint, calendário de cinco dias corridos e capacidade de planejamento (ADR 0025 e 0033) |
| `entrada_trabalho.gd` | Consulta e entrada no expediente por id do contrato (ADR 0027) |
| `agenda_trabalho.gd` | Daily |
| `agenda_calendario.gd` | Consulta somente leitura dos compromissos da Agenda V2 |
| `desafios_trabalho.gd` | Minigames por especialidade |
| `transporte.gd` | Deslocamento e garagem |
| `consequencias.gd` | Saúde, pet, PIP, fins de jogo |
| `saude_personagem.gd` | Leitura da saúde, alertas e hard skills para a Saúde V2 |
| `catalogo_autocuidado.gd` | Catálogo de atividades da Saúde V2, com as regras existentes de `Consequencias` |
| `bonus_saude.gd` | Leitura dos bônus ativos do personagem |
| `consumo_autocuidado.gd` | Prévia e confirmação de uso único das atividades de autocuidado |
| `inventario_pet.gd` | Adaptador da Saúde V2 para a futura Mochila |
| `posto_v1.gd` | Resolvedor do posto de costas: defaults V1 e V2A, e pose V2 modular |

## ui/

`FiguraPersonagem`, `PaperDoll`, `PostoTrabalho` em `posto_trabalho.gd`, `MenuInicialArte` em `menu_inicial_arte.gd`, `ControladorExpressao`, `BonecoDev`, `RetratoDev`, `Vitrine`, `PopupNotificacao` em `popup_notificacao.gd`, `Moradores`, `CompositorCaminhadaV3C` em `compositor_caminhada_v3c.gd`, `CompositorPet` em `compositor_pet.gd`, `CompositorMoradia` em `compositor_moradia.gd`, `SombraMoradia` em `sombra_moradia.gd`, `AmbienteTrabalho` em `ambiente_trabalho.gd`, `ComputadorTrabalho`, `TemaExpedienteV4` em `expediente_v4/tema_expediente_v4.gd`, `ConviteDaily`, controlador de entrada no expediente em `entrada_trabalho.gd`, `ToastProgresso` em `toast_progresso.gd`, `VideochamadaTrabalho` em `videochamada_trabalho.gd` (adaptador das reuniões do expediente), `VideochamadaV3` em `videochamada_v3/videochamada_v3.gd` (apresentação reutilizável das reuniões; tema da Entrevista V2), `Paleta`, `EfeitoDesligar`, `SomDigitacao` em `som_digitacao.gd`, `CamadaRolante`, `TemaHudV1` em `hud_v1/tema_hud_v1.gd`. O tema vem do autoload `UiTheme`. O Novo Jogo usa o tema local `TemaNovoJogoV2`. A entrevista V2 usa `TemaEntrevistaV2` em `tema_entrevista_v2.gd`, que lê `assets/art/ui/entrevista_v2/`. O celular V3 desenha a home vertical e os apps em paisagem.


`ui/painel_d20.gd`: painel reutilizável do D20 (ADR 0029). `ui/d20_apresentador.gd`: animação; `assets/art/ui/d20_v1/`: 52 PNG e manifesto.

`ui/painel_entregas.gd`: telas de releases e sustentação (ADR 0030). `data/expediente_v2/entregas_v1.json`: cenários, estratégias, atividades e textos.

`ui/painel_eventos.gd` e `ui/controlador_eventos.gd`: telas e abertura dos eventos dinâmicos (ADR 0031). `data/expediente_v2/eventos_v1.json`: catálogo, limites e proposta de balanceamento.

`ui/controlador_jornada.gd`: escolha do fim do expediente, reunião de horas extras e pedido de banco (ADR 0034). Textos em `data/carreira/rpg_social_v1.json`. Também hospeda a chamada salarial de `ui/videochamada_trabalho.gd` (ADR 0035), com dados em `data/carreira/negociacao_salarial_v1.json`.

A reunião de promoção usa os mesmos `ui/controlador_jornada.gd` e `ui/videochamada_trabalho.gd` (ADR 0038). Configuração e textos em `data/carreira/desempenho_v1.json` e `data/carreira/promocoes_v1.json`.

O refinamento usa os mesmos `ui/controlador_jornada.gd` e `ui/videochamada_trabalho.gd` (ADR 0039). Configuração e textos em `data/expediente_v2/continuidade_v1.json`.

`ui/painel_equipe.gd` mostra cargo e equipe dentro do expediente (ADRs 0040 e 0041). Configuração em `data/carreira/responsabilidades_v1.json` e `data/expediente_v2/equipe_v1.json`.

## scenes/

`abertura`, `menu/tela_inicial`, `opcoes`, `novo_jogo`, `mudanca`, `casa`, `celular`, `teste/teste_tecnico`, `entrevista`, `trabalho`, `fim_de_jogo`, `dev/character_lab`, `dev/laboratorio_moradias`.
