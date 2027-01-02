# Inventário de menus B1 — ARQ-65 B1.1

Escopo: inventário estático de todos os menus, telas e popups em `scenes/` e `ui/`, com base na branch `main` (0aaf3eb0). Critérios do plano B1: fonte abaixo de 14 px (corpo abaixo de 16 px), alvos de toque abaixo de 44x44, escala fracionária de ícone e prováveis recortes/sobreposições. Cada achado está marcado como `medido no código` ou `precisa de verificação em runtime`.

Fontes de tamanho base (tema global, `autoload/ui_theme.gd`): padrão 20, `Titulo` 10 (Press Start 2P), `Sub` 16, `Terminal` 22, `ItemMenu` 26, `Primario` 21. O próprio `Titulo` a 10 px já é abaixo do piso de 14 px (`medido no código`).

## 1. Tabela de telas

| Tela / popup | Arquivos | Fonte < 14 (corpo < 16) | Alvo < 44x44 | Escala fracionária de ícone | Recorte/sobreposição provável |
|---|---|---|---|---|---|
| Menu inicial V2 | `scenes/menu/tela_inicial.tscn`, `ui/menu_inicial_arte.gd` | `Titulo` 10 herdado do tema (medido no código) | precisa de verificação em runtime | não encontrado | arte do terraço em camada própria; sobreposição só em runtime |
| Abertura | `scenes/abertura/abertura.gd` | nenhum literal < 14 (medido no código) | precisa de verificação em runtime | não encontrado | terminal com digitação; recorte precisa de runtime |
| Novo Jogo V2.1 (etapas) | `scenes/novo_jogo/*.gd`, `ui/tema_novo_jogo_v2.gd` | `Titulo` 10 em `ui/tema_novo_jogo_v2.gd:21`; 10 em `etapa_confirmar.gd:19`; 13 em `etapa_pet.gd:216`; 14 em `etapa_pet.gd:82`, `etapa_regiao.gd:70`=15 (medido no código) | botões 34 px (`etapa.gd:89,104`), 34 em `etapa_personagem.gd:215`, 32 em `etapa_regiao.gd:160`, ícones 18/16 px não interativos (medido no código) | não encontrado | textos longos de origem/região com `autowrap`; sobreposição precisa de runtime |
| Opções | `scenes/opcoes/opcoes.tscn` | nenhum literal < 14 (medido no código) | sliders com trilho fino; altura alvo precisa de runtime | não encontrado | — |
| Casa/quitinete + HUD (tela B1) | `scenes/casa/casa.tscn`, `scenes/casa/casa.gd`, `ui/hud_v1/tema_hud_v1.gd`, `ui/moradores.gd` | 12 em `casa.tscn:102` (hora do chip), 14 em `casa.tscn:348`, 15 em `casa.tscn:195,228,261`, 13 em `casa.gd:649` (medido no código) | botão Trabalhar 30 px (`casa.gd:79`) (medido no código) | não encontrado | chip de tempo com hora 12 px em retângulo fixo; recorte precisa de runtime |
| Celular V4 — home/início (tela B1) | `scenes/celular/celular.tscn`, `celular.gd`, `app_inicio.gd`, `ui/celular_v4/tema_celular_v4.gd` | 11 no selo de não lidas (`app_inicio.gd:287`), 14 em `app_inicio.gd:114`, 15/14 em `celular.gd:124-125`, 15 em `celular.tscn:137`, `FONTE_RODAPE`/`FONTE_CONTROLE` 15 e 13 em `tema_celular_v4.gd:29-30,76` (medido no código) | grade de apps com células ~`GRADE` 144x188; botões de app e paginação 22 px (`app_inicio.gd:24`), modal 30 px (`celular.gd:494,501`) (medido no código) | não encontrado | selo encaixado em Rect2 15x13 com fonte 11 (medido no código); sobreposição app bloqueado precisa de runtime |
| Linkadão / Vagas (tela B1) | `scenes/celular/app_vagas.gd`, `ui/linkadao/*.gd` | `painel_filtros.gd:46`=14; selo 8 px × escala em `estilo_linkadao.gd:85` (medido no código) | botões de filtro/CTA com `ALTURA_CONTROLE`; avatar 40x40 (`app_vagas.gd:1246`) (medido no código) | `estilo_linkadao.gd:171` escala 1.25 fracionária; ícone 12 px × escala (medido no código) | `clip_contents` ausente em vários cartões; textos com `OVERRUN_TRIM_ELLIPSIS`; sobreposição precisa de runtime |
| Empregos/Contratos | `scenes/celular/app_empregos.gd` | 15/14 em `app_empregos.gd:446-471` (medido no código) | botão 31 px (`app_empregos.gd:1103`), linhas 40 px, marca 24x24 não interativa (medido no código) | não encontrado | 15 `clip_contents`; sobreposição precisa de runtime |
| Banco | `scenes/celular/app_banco.gd` | 15 em `app_banco.gd:227,297` (medido no código) | precisa de verificação em runtime | não encontrado | valores de dinheiro longos (7 dígitos, negativos) precisam de runtime |
| Mensagens | `scenes/celular/app_mensagens.gd` | 15 em `app_mensagens.gd:76,143` (medido no código) | botões 28/32 px (`app_mensagens.gd:142,212`) (medido no código) | não encontrado | 5 `clip_contents`; assunto longo precisa de runtime |
| Agenda V2 | `scenes/celular/app_agenda.gd`, `ui/celular_v4/tema_agenda_v2.gd` | 15 em `tema_agenda_v2.gd:52` (medido no código) | botões de dia 24 px (`app_agenda.gd:452`) (medido no código) | não encontrado | célula do dia com texto 15 px; recorte precisa de runtime |
| Saúde V2 | `scenes/celular/app_saude.gd`, `ui/celular_v4/tema_saude_v2.gd` | nenhum literal < 14 (medido no código) | botões 28 px (`app_saude.gd:903,907`), marcador 30x13 não interativo (medido no código) | não encontrado | cartões com altura fixa 118 px; sobreposição precisa de runtime |
| Evolução (app) | `scenes/celular/app_evolucao.gd`, `ui/evolucao_v1/*` | nenhum literal < 14 (medido no código) | botões 28/34 px (`app_evolucao.gd:133,166,179`), `+` 30x26 (`tema_evolucao.gd:54`), gate 32 px (`gate_habilidades.gd:266,277`) (medido no código) | não encontrado | barras 14 px de altura; precisa de runtime |
| Trabalho/expediente | `scenes/celular/app_trabalho.gd`, `scenes/trabalho/trabalho.gd` | nenhum literal < 14 (medido no código) | precisa de verificação em runtime | não encontrado | — |
| Kanban do expediente (tela B1) | `ui/computador_trabalho.gd`, `ui/expediente_v4/tema_expediente_v4.gd` | 12/13/14 em `computador_trabalho.gd:425,453,587,619,741,841,852`; 13 (compacto) e 14 em `tema_expediente_v4.gd:63,97` (medido no código) | botão 44 px (`computador_trabalho.gd:604`) no limite; demais alvos precisam de runtime | não encontrado | 13 `clip_contents`; colunas com textos longos precisam de runtime |
| Entrada no trabalho | `ui/entrada_trabalho.gd`, `ui/tema_entrada_trabalho.gd` | tema próprio com padrão 17 (medido no código) | botão 30 px (`entrada_trabalho.gd:826`) (medido no código) | não encontrado | 7 `clip_contents`; precisa de runtime |
| Teste técnico | `scenes/teste/teste_tecnico.tscn`, `teste_tecnico.gd` | 11 e 9 px e 14 em `teste_tecnico.tscn:66,77,112`, 17 em `:127` (medido no código) | botão 54 px OK; opções precisam de runtime | não encontrado | enunciado longo com fonte 9 px: legibilidade crítica, precisa de runtime |
| Entrevista V2 | `scenes/entrevista/entrevista.tscn`, `entrevista.gd`, `ui/tema_entrevista_v2.gd` | `FONTE_TEXTO` 16 (limite) em `tema_entrevista_v2.gd:20` (medido no código) | botões 32 px (`entrevista.gd:487,494`) (medido no código) | não encontrado | 4 `clip_contents`; balão de fala precisa de runtime |
| Videochamada V3 | `ui/videochamada_v3/videochamada_v3.gd`, `ui/videochamada_trabalho.gd` | `FONTE_RESPOSTA` 17; 17 em `videochamada_trabalho.gd` (medido no código) | botões de confirmação 34 px (`videochamada_v3.gd:281,288`) (medido no código) | câmeras secundárias em escala não inteira (precisa de verificação em runtime) | sobreposição de legendas precisa de runtime |
| D20 / entregas / eventos | `ui/painel_d20.gd`, `ui/painel_entregas.gd`, `ui/painel_eventos.gd`, `ui/d20_apresentador.gd` | nenhum literal < 14 (medido no código) | botão 48 px (`painel_d20.gd:412`), 44 px (`painel_entregas.gd:281`) no limite (medido no código) | arte do D20 em `assets/art/ui/d20_v1/`; escala precisa de runtime | 8 `clip_contents` no painel D20; precisa de runtime |
| DevLab | `ui/devlab/devlab.gd`, `janela_devlab.gd` | 13 em `devlab.gd:259`, 15 em `:397` (medido no código) | botão 42x42 (`devlab.gd:127`) abaixo de 44 (medido no código) | não encontrado | 5 `clip_contents`; enunciado longo precisa de runtime |
| Fim de jogo | `scenes/fim_de_jogo/fim_de_jogo.tscn`, `fim_de_jogo.gd` | 18 (acima do piso de corpo, abaixo do padrão) (medido no código) | precisa de verificação em runtime | não encontrado | — |
| Mudança (rollback) | `scenes/mudanca/mudanca.gd` | fora do fluxo normal; não auditado em detalhe | — | — | — |
| Popup de notificação | `ui/popup_notificacao.gd` | 22 (OK) (medido no código) | botão 36 px (`popup_notificacao.gd:180`) abaixo de 44 (medido no código) | ícone 32x32 não interativo | modal sobre o painel; sobreposição precisa de runtime |
| Toast de progresso | `ui/toast_progresso.gd` | 14 em `toast_progresso.gd:56` (medido no código) | não interativo | não encontrado | canto da tela; sobreposição precisa de runtime |
| Convite de daily / jornada | `ui/convite_daily.gd`, `ui/controlador_jornada.gd` | nenhum literal < 14 (medido no código) | botão 36 px (`controlador_jornada.gd:132`) (medido no código) | não encontrado | precisa de runtime |
| Laboratórios dev | `scenes/dev/character_lab.gd`, `laboratorio_moradias.gd` | 16 (OK) (medido no código) | botões 28 px (`character_lab.gd:369,395`) (medido no código) | não encontrado | fora do jogo; retenue apenas como referência |

Notas de marcação: dimensoes de `custom_minimum_size` com um eixo em 0 foram lidas como "sem piso nesse eixo" e não contam como alvo < 44 por si; alvos interativos abaixo de 44 px em qualquer eixo estão listados. Itens visuais não interativos (ícones, selos, marcadores) estão noted como tais.

## 2. Estimativa de esforço B2 por tela (em execuções de agente), excluindo as 4 telas B1

As 4 telas B1 (HUD da casa, início do Celular, Linkadão, Kanban) ficam de fora, conforme o escopo.

| Tela | Estimativa B2 | Justificativa |
|---|---|---|
| Menu inicial V2 | 2 runs | apenas título 10 px e captura de sobreposição |
| Abertura | 1 run | sem achados abaixo do piso |
| Novo Jogo V2.1 | 4 runs | 6 pontos de fonte baixa + vários botões 32-34 px |
| Opções | 1 run | sem achados de fonte; alvo do slider em runtime |
| Empregos/Contratos | 3 runs | fontes 14-15 e botão 31 px em várias linhas |
| Banco | 2 runs | fontes 15 e casos de dinheiro (negativo, 7 dígitos) |
| Mensagens | 2 runs | fontes 15 e botões 28-32 px |
| Agenda V2 | 2 runs | fonte 15 e botões de dia 24 px |
| Saúde V2 | 2 runs | botões 28 px e cartões de altura fixa |
| Evolução (app) | 3 runs | vários botões 26-34 px e barras finas |
| Trabalho/expediente (app) | 1 run | sem achados estáticos |
| Entrada no trabalho | 2 runs | botão 30 px e 7 pontos de clip |
| Teste técnico | 3 runs | fontes 9/11 px são o pior caso de legibilidade |
| Entrevista V2 | 2 runs | botões 32 px e balão de fala |
| Videochamada V3 | 3 runs | botões 34 px e escala fracionária das câmeras |
| D20/entregas/eventos | 3 runs | clip Contents e escala da arte do D20 |
| DevLab | 2 runs | botão 42 px e fonte 13 |
| Fim de jogo | 1 run | sem achados críticos |
| Popup de notificação | 1 run | botão 36 px |
| Toast de progresso | 1 run | fonte 14 não interativo |
| Convite de daily / jornada | 1 run | botão 36 px |

Total B2 estimado (fora as 4 telas B1): 38 runs.

## 3. Linha de base na main (0aaf3eb0)

Comandos `python3 tools/validar_*.py` listados em CLAUDE.md, um a um, limite de 120 s cada, nesta árvore (branch do issue, commit 0aaf3eb0, sem alterações):

| Validador | Resultado | Detalhe |
|---|---|---|
| validar_paper.py | NÃO RODADO (ambiente) | `ModuleNotFoundError: No module named 'PIL'` em < 1 s; instalação de ferramentas não autorizada pela issue |
| validar_menu_inicial_v2.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_pets_v2.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_pets_v2_anim.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_pets_v2_completo.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_v21b_piloto.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_novo_jogo_v2.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_moradias_v1.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_moradias_v12.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_caminhada_v3a.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_moradia_v3b.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_digitacao.py | PASSOU | saída: `5 WAVs, saída 0`, rc 0, < 1 s |
| validar_audio.py | PASSOU | saída: `11 WAVs, saída 0`, rc 0, < 1 s |
| validar_celular_v4.py | NÃO RODADO (ambiente) | mesmo erro de PIL |
| validar_evolucao_v1.py | NÃO RODADO (ambiente) | mesmo erro de PIL |

Validadores extras presentes em `tools/` (fora da lista do CLAUDE.md), mesma condição: `validar_cabelos_frontais_v2`, `validar_celular_v3`, `validar_d20_v1`, `validar_posto_v1`, `validar_posto_v2`, `validar_posto_v2a` e `validar_linkadao` também exigem PIL e ficaram NÃO RODADO (ambiente).

Suítes Godot (`godot --headless -s tests/...`): NÃO RODADAS — não há binário Godot no servidor do agente e o editor MCP está aberto no checkout do Isaac; nada foi executado, nada foi marcado como aprovado.

## 4. Script de auditoria

`tests/verificar_menus_b1.gd` abre os menus, telas e popups em 844x390, 1920x1080 e 2400x1080 e reporta fonte, alvo, contraste, controle fora do painel e sobreposição; `rolagem` e `decorativo` são informativos. Os pisos não mudaram (14 px, corpo 16 px, 44x44, contraste 4,5).

Argumentos depois de `--`: `--fonte=a|b`, `--res=WxH`, `--capturas` e `--saida=DIR` (padrão `/tmp`). Não grava no save real.

ARQ-73 (B1.6) corrigiu a medição: o Kanban agora abre com contrato ativo; nós dentro de `CanvasLayer` entram na auditoria; o tamanho de fonte vem do tema resolvido; controles ocultos pelo pai são ignorados; um controle encostado na borda do painel deixou de contar como fora. O contraste só é medido em textos com cor sobrescrita. Não cobre os painéis D20, entregas, eventos e o controlador de jornada.

## 5. Verificação em execução (ARQ-73, 2027-01-01)

PC do proprietário, Godot 4.8, dados de jogo isolados (`save.json` sem alteração). `main` 0aaf3eb0 contra B1 5baccf5a.

- Suítes: import e 15 suítes. Última verificação da B1 em efde1726: só `verificar_refinamento_visual` falha, com as mesmas 2 checagens da `main` (`teclado inicia o card`, `daily respondida volta ao quadro`). `verificar_celular_v4_interacao` falha na `main` e passa na B1. Com o padrão A, as capturas 844×390 são idênticas às de 5baccf5a, menos `entrevista` e `casa-pausa` (modal agora aberto).
- Auditoria e capturas: 844×390, 1920×1080 e 2400×1080, fontes A e B. Os achados são iguais nas três resoluções e nas duas fontes.
- **Teste de fonte A/B (corrigido em d90d1c4a):** a variação de tipo no contêiner não chegava aos textos. Com `UiTheme.tema_fonte_ab()` na raiz das telas B1, A e B passam a ser diferentes. Com B (Atkinson), `verificar_hud_v11` e `verificar_celular_v4_interacao` falham: relógio do HUD 214×76 (previsto 200×72), indicadores 215×61 (215×56), rótulo da bateria encosta na moldura do celular e cabeçalho do Linkadão com 24 px (22). Por isso o padrão é A até o proprietário escolher. Em 844×390 a auditoria conta 2 sobreposições com A e 4 com B; as contagens de fonte, alvo, contraste e fora não mudam.
- **Atkinson como padrão (ARQ-73, 2027-01-01):** os ajustes de medida foram feitos e o proprietário não precisa de `--fonte`. Em 844×390 a auditoria conta fonte 328, alvo 219, contraste 33, fora 3 e sobreposição 2; as 2 sobreposições (`app-empregos`, `app-banco`) e os 3 `fora` (`novo-jogo`) também aparecem com a VT323. Capturas e logs: `_arquivo_local/tmp/b1_results_8fb6b847/` e `b1_results_164d0106/`. O parágrafo anterior e a tabela abaixo são o histórico das medições antes da troca.
- Achados de fonte nas telas B1 (844×390, fonte B): 68 textos com 14 px e 55 com 15 px, abaixo do corpo de 16 px; nenhum abaixo de 14 px.

Esta tabela substitui as marcações `precisa de verificação em runtime` para as telas que o script abre. Achados em 844×390, com os textos em VT323 (medidos em 5baccf5a), na ordem fonte / alvo / contraste / fora / sobreposição:

| Tela | main | B1 |
|---|---|---|
| abertura | 0 / 0 / 0 / 0 / 0 | 0 / 0 / 0 / 0 / 0 |
| app-agenda | 30 / 40 / 2 / 0 / 0 | 25 / 37 / 0 / 0 / 0 |
| app-banco | 16 / 10 / 3 / 0 / 1 | 11 / 7 / 1 / 0 / 1 |
| app-empregos | 19 / 8 / 4 / 0 / 1 | 14 / 5 / 2 / 0 / 1 |
| app-evolucao | 14 / 15 / 3 / 0 / 0 | 9 / 12 / 1 / 0 / 0 |
| app-mensagens | 14 / 7 / 2 / 0 / 0 | 9 / 4 / 0 / 0 / 0 |
| app-saude | 18 / 5 / 2 / 0 / 0 | 13 / 2 / 0 / 0 / 0 |
| app-saude-aba2 | 50 / 13 / 2 / 0 / 0 | 45 / 10 / 0 / 0 / 0 |
| app-saude-aba3 | 16 / 5 / 2 / 0 / 0 | 11 / 2 / 0 / 0 / 0 |
| app-transporte | 14 / 8 / 2 / 0 / 0 | 9 / 5 / 0 / 0 / 0 |
| casa-hud | 4 / 7 / 0 / 0 / 0 | 0 / 0 / 0 / 0 / 0 |
| casa-pausa | não medido | 0 / 0 / 1 / 0 / 0 |
| casos-de-borda | 0 / 30 / 0 / 0 / 0 | 0 / 30 / 0 / 0 / 0 |
| celular-home | 14 / 3 / 3 / 0 / 0 | 9 / 0 / 1 / 0 / 0 |
| celular-home-contratado | 13 / 3 / 2 / 0 / 0 | 8 / 0 / 0 / 0 / 0 |
| celular-home-pagina2 | 14 / 3 / 3 / 0 / 0 | 9 / 0 / 1 / 0 / 0 |
| convite-daily | 0 / 3 / 0 / 0 / 0 | 0 / 3 / 0 / 0 / 0 |
| devlab | 8 / 2 / 1 / 0 / 0 | 8 / 2 / 1 / 0 / 0 |
| entrada-trabalho | 6 / 2 / 0 / 0 / 0 | 6 / 2 / 0 / 0 / 0 |
| entrevista | 7 / 4 / 0 / 0 / 0 | 7 / 4 / 0 / 0 / 0 |
| fim-de-jogo | 0 / 2 / 0 / 0 / 0 | 0 / 2 / 0 / 0 / 0 |
| gate-habilidades | 0 / 9 / 2 / 0 / 0 | 0 / 9 / 2 / 0 / 0 |
| linkadao-candidaturas | 14 / 10 / 5 / 0 / 0 | 9 / 0 / 3 / 0 / 0 |
| linkadao-detalhe-vaga | 52 / 5 / 5 / 0 / 0 | 47 / 0 / 3 / 0 / 0 |
| linkadao-vagas | 32 / 15 / 10 / 0 / 0 | 27 / 0 / 8 / 0 / 0 |
| menu-inicial | 0 / 3 / 1 / 0 / 0 | 0 / 3 / 1 / 0 / 0 |
| novo-jogo-etapa1 | 1 / 22 / 0 / 1 / 0 | 1 / 22 / 0 / 1 / 0 |
| novo-jogo-etapa2 | 10 / 12 / 5 / 1 / 0 | 10 / 12 / 5 / 1 / 0 |
| novo-jogo-etapa3 | 4 / 7 / 3 / 0 / 0 | 4 / 7 / 3 / 0 / 0 |
| novo-jogo-etapa4 | 3 / 23 / 0 / 0 / 0 | 3 / 23 / 0 / 0 / 0 |
| novo-jogo-etapa5 | 2 / 7 / 0 / 1 / 0 | 2 / 7 / 0 / 1 / 0 |
| opcoes | 1 / 7 / 0 / 0 / 0 | 1 / 7 / 0 / 0 / 0 |
| popup | 1 / 1 / 0 / 0 / 0 | 1 / 1 / 0 / 0 / 0 |
| teste-tecnico | 1 / 1 / 0 / 0 / 0 | 1 / 1 / 0 / 0 / 0 |
| toast-progresso | 1 / 0 / 0 / 0 / 0 | 1 / 0 / 0 / 0 / 0 |
| trabalho-kanban | 14 / 1 / 0 / 0 / 0 | 14 / 0 / 0 / 0 / 0 |
| videochamada-daily | 14 / 1 / 0 / 0 / 0 | 14 / 0 / 0 / 0 / 0 |

Modal de pausa (ARQ-73, 3ea83db5): em efde1726 a auditoria passou a abri-lo e `Continuar`, `Opções` e `Salvar e voltar ao menu` mediam 288×36. Agora têm 44 px de altura, a janela continua centralizada no palco e a auditoria falha se os botões encolherem ou a janela sair do palco. Verificação focada no PC do proprietário, com dados isolados: import, `verificar_hud_relogio`, `verificar_hud_v11` e a auditoria com a fonte A nas três resoluções terminaram sem falha. As demais suítes não foram repetidas depois dessa mudança. A linha `casa-pausa` da tabela é de 3ea83db5.

O achado de contraste de `casa-pausa` (`Continuar`, 1,15) é limite da medição: o script compara o texto com o painel atrás do botão, não com o preenchimento dourado do próprio botão. Na captura o texto escuro sobre dourado está legível. A mesma limitação pode valer para outros botões com preenchimento próprio; não foi conferido.

A captura `entrevista` muda entre execuções sem mudança de código nessa tela; não serve para comparação pixel a pixel.

Continuam sem verificação em execução: D20, entregas, eventos, controlador de jornada, videochamada fora da daily e laboratórios.

Abaixo do plano B1 (não relaxado): as telas B1 do celular, do Linkadão e do Kanban ainda têm achados de fonte, e o celular e o Linkadão ainda têm achados de contraste. Os de `fora` (Novo Jogo) e `sobreposição` (Banco e Contratos) já existiam na `main` e estão fora do escopo B1.

## 6. ARQ-76 B1.8 e ARQ-81 B1.9 (2027-01-01): corpo em 16 px e contraste no celular, Linkadão e Kanban

Corpo de texto (Labels) das telas B1 elevado de 14/15 px para o piso de 16 px: home do celular (`app_inicio.gd`: hora, bateria, marca, indicador de página, aviso, selo de badge, botão Fechar; `celular.gd`: subtítulo e aviso do painel), Linkadão (`app_vagas.gd`, `cartao_oportunidade.gd`, `detalhe_oportunidade.gd`, `linha_candidatura.gd`, `painel_filtros.gd`, `requisitos_carreira_v4.gd`, chip padrão de `estilo_linkadao.gd`) e Kanban (`computador_trabalho.gd`: cabeçalho, medidores, indicadores, colunas e avisos). Cores de texto abaixo de 4.5: `Color("#818595")` e `Color("#9aa0b4")` substituídos por `Paleta.DESATIVADO`; `Paleta.TEXTO_DESATIVADO` no aviso de ficção passou para `Paleta.DESATIVADO`.

Ajustes do ARQ-81 depois da verificação em execução: hora, bateria e marca voltaram para dentro da moldura do celular; no cabeçalho do quadro, Energia e Estresse passaram para duas linhas sem sobreposição e os grupos de data, relógio, medidores e XP foram afastados. Com 16 px, "Energia" encostava em "Estresse" e o título da sprint encostava na data. `verificar_refinamento_visual` agora exige 4 px nesses dois vãos.

Verificação no PC do proprietário, Godot 4.8, dados de jogo isolados (`save.json` sem alteração), 851786de (antes) contra 6ef7173a (depois), em 844×390, 1920×1080 e 2400×1080, iguais entre si:

- Auditoria (todas as telas): fonte 332 → 180, contraste 33 → 32; alvo 219, fora 3 e sobreposição 2 inalterados.
- Suítes: Linkadão, Celular V4, regressões, expediente, entrada no trabalho, videochamada, HUD, equipe e `validar_celular_v4.py` passam. `verificar_refinamento_visual` mantém as 2 falhas anteriores (`teclado inicia o card`, `daily respondida volta ao quadro`) e `rodar_testes` mantém as falhas anteriores de `test_caminhada_v3c`.

Achados restantes nas telas B1, cada um com o motivo:

| Achado | Medida (844×390) | Motivo |
|---|---|---|
| Nomes de app na home: `Linkadão`, 14 px | pede 51 px em 16 px; caixa de 45 | não cabe sem mudar o layout; decisão de Haruto |
| Nomes `Contratos`, `Mensagens`, `AbreFácil`, 14 px | pedem 58 px; caixa de 50 | idem |
| Data do quadro `Seg 08/01/24`, 14 px | pede 100 px; cabem 88 antes do relógio | não cabe sem cortar outro item do cabeçalho |
| Contraste em `Ver vaga ›`, abas ativas, `Candidatar-se`, `Ver vagas` e selo de não lidas | texto `#0c1426` sobre `#f8bc45` = 10,73:1 | limite da medição: o script compara o texto com o painel atrás do botão (1,15 a 1,38) |

Fora dos totais da auditoria:

- Linha da daily no quadro: resolvido em ARQ-84 B1.11. O label passou para `AUTOWRAP_WORD_SMART` sem `clip_text`; com daily pendente e botões na linha (270 px disponíveis, texto de até ~477 px em 14 px) a faixa do cabeçalho cresce 16 px (22 → 38) e as colunas descem junto. Antes desta mudança o texto era cortado.
- Legendas de botões seguem em 14 ou 15 px (piso de 14 px da auditoria para botões). Nos cartões de tickets bloqueados, 16 px pediria até 258 px em 254.
- Reduções condicionais para 14 px, só quando o texto não cabe em 16 px: aviso da home do celular e título da sprint. Com `responsabilidades_v1` ligada, o nível e XP passaram de 12 px para 14 px (ARQ-84 B1.11): o label quebra em duas linhas na segunda fileira do cabeçalho e a barra de XP desceu para y=42.
