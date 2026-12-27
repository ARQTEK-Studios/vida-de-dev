# Testes

Execução em 2026-12-27, depois da unificação de Contratos e Expediente (ADR 0027): `godot --headless -s tests/rodar_testes.gd` com 472 testes, 0 falharam (baseline imediatamente anterior: 464, 0 falharam). Novos: 8 testes em `test_entrada_trabalho.gd`. `verificar_entrada_trabalho.gd`: 145 verificações, 0 falhas, sem janela e com janela em 844×390 e 1688×780; capturas em `/tmp/contratos-expediente/<resolução>/`. Sem falhas: `verificar_regressoes.gd`, `verificar_contratos_v2.gd`, `verificar_agenda_v2.gd` (3305), `verificar_celular.gd`, `verificar_celular_v4_interacao.gd` (3922), `verificar_linkadao.gd`, `verificar_daily.gd`, `verificar_pontualidade.gd`, `verificar_hud_relogio.gd`, `verificar_hud_v11.gd`, `verificar_expediente_lote3.gd`, `verificar_expediente_v4.gd`, `verificar_quadro_sprint.gd`, `verificar_consequencias.gd`, `verificar_desktop.gd`, `verificar_trabalho.gd` e `tools/validar_celular_v4.py` (264). `verificar_calendario.gd` mantém as falhas anteriores: HUD mostra mês e ano e busca `_dia` no celular. Aceite visual e funcional: PENDENTE.

Execução em 2026-12-27, depois da Saúde V2: `godot --headless -s tests/rodar_testes.gd` com 464 testes, 0 falharam (baseline imediatamente anterior: 452, 0 falharam). Novos: 12 testes em `test_saude_v2.gd`. `verificar_saude_v2.gd`: 1244 verificações sem janela e 1258 em cada escala com janela (844×390 e 1688×780), 0 falhas. Sem falhas: `verificar_regressoes.gd`, `verificar_consequencias.gd`, `verificar_celular.gd`, `verificar_linkadao.gd`, `verificar_agenda_v2.gd`, `verificar_contratos_v2.gd`, `verificar_daily.gd`, `verificar_trabalho.gd`, `verificar_evolucao.gd`, `verificar_pets_v2.gd`, `verificar_comportamentos_pets_v2.gd`, `verificar_hud_relogio.gd`, `verificar_celular_v4_interacao.gd` (4287 checagens) e `tools/validar_celular_v4.py`. Aceite visual e funcional: PENDENTE.

Execução em 2026-12-27, depois do Contratos V2 (cópia do projeto em Linux arm64 com Godot 4.8 oficial; capturas com Xvfb e OpenGL 3): `godot --headless -s tests/rodar_testes.gd` com 452 testes, 0 falharam (novos: 7 em `test_contratos_v2.gd`). `verificar_contratos_v2.gd`: 0 falhas sem janela e com janela em 844×390 e 1688×780. Sem falhas: `verificar_celular.gd`, `verificar_linkadao.gd`, `verificar_agenda_v2.gd` (3303), `verificar_trabalho.gd` e `verificar_devlab_jogo.gd`. `verificar_celular_v4_interacao.gd`: no Mac 4270 checagens, 0 falhas; no Linux só "Fechar não cresceu (100×23)", diferença de métrica de fonte do ambiente, fora do Contratos. Capturas e GIF da troca de contratos em `_arquivo_local/relatorios_validacao/contratos_v2/`. Aceite visual e funcional: PENDENTE.

Execução em 2026-12-27, depois da Agenda V2: `godot --headless -s tests/rodar_testes.gd` com 445 testes, 0 falharam (baseline imediatamente anterior: 438, 0 falharam). Novos: 7 testes em `test_agenda_calendario.gd`. `verificar_agenda_v2.gd`: 3303 verificações sem janela e 3313 em cada escala com janela (844×390 e 1688×780), 0 falhas. Sem falhas: `verificar_regressoes.gd`, `verificar_daily.gd`, `verificar_celular.gd`, `verificar_celular_v4_interacao.gd` (4261 checagens), `verificar_entrevista_v2.gd`, `verificar_expediente_lote3.gd`, `verificar_expediente_v4.gd`, `verificar_trabalho.gd` e `tools/validar_celular_v4.py`. Falhas também presentes no commit anterior `3846f960`: `verificar_calendario.gd` espera o mês por extenso na HUD e procura `_dia` no celular; `verificar_linkadao.gd` espera Estudos sem rota. Aceite visual e funcional: PENDENTE.

Execução em 2026-12-27, depois da confirmação só na primeira atribuição de pontos: `godot --headless -s tests/rodar_testes.gd` com 438 testes, 0 falharam (baseline imediatamente anterior: 437, 0 falharam). Novo: `test_confirmacao_so_antes_da_primeira_atribuicao_da_partida` em `test_progressao.gd`. Verificadores headless com 0 falhas: `verificar_evolucao.gd`, `verificar_introducao.gd`, `verificar_regressoes.gd` e `verificar_celular_v4_interacao.gd` (4176 checagens). `python3 tools/validar_evolucao_v1.py`: 350 verificações, saída 0. Com janela, `verificar_evolucao.gd -- --capturas` passou em 844×390 e 1688×780. A primeira execução em 844×390 falhou ao reabrir a confirmação depois de cancelar no cenário adicional e foi encerrada; a repetição passou depois de limpar, no teste, o aviso de nível da partida anterior. As falhas de gravação simuladas geram mensagens de erro esperadas no log. Execuções com dados de usuário isolados. Aceite visual e funcional: PENDENTE.

Execução em 2026-12-25, depois do Expediente V4 e do Editor de Gambiarra candidatos: `godot --headless -s tests/rodar_testes.gd` com 437 testes, 0 falharam (os 3 novos estão em `test_expediente_v4.gd`). Verificadores headless com 0 falhas: `verificar_expediente_v4.gd` (110 checagens), `verificar_refinamento_visual.gd` (102), `verificar_quadro_sprint.gd`, `verificar_trabalho.gd`, `verificar_desktop.gd`, `verificar_expediente_lote3.gd`, `verificar_videochamada_v3.gd` (908), `verificar_daily.gd`, `verificar_hud_relogio.gd`, `verificar_devlab_jogo.gd`, `verificar_evolucao.gd`, `verificar_posto_v1.gd`, `verificar_posto_v2a.gd`, `verificar_regressoes.gd` e `verificar_celular_v4_interacao.gd` (4176). `python3 tools/validar_paper.py`: 544 sprites, saída 0. Com janela, `verificar_expediente_v4.gd -- --capturas` passou em 844×390, 1688×780, 1280×720 e 2340×1080 (111 checagens, 0 falhas). GIF do fluxo em `_arquivo_local/relatorios_validacao/expediente_v4/`. Aceite visual e funcional: pendente.

Execução em 2026-12-24, depois do refinamento visual e funcional candidato (Kanban e Videochamada V3): `godot --headless -s tests/rodar_testes.gd` com 420 testes, 0 falharam (baseline nesta árvore, antes do refinamento: 415, 0 falharam). Novos: `test_refinamento_visual.gd` (5). Verificadores headless com 0 falhas: `verificar_refinamento_visual.gd` (102 checagens), `verificar_videochamada_v3.gd` (908), `verificar_expediente_lote3.gd`, `verificar_quadro_sprint.gd`, `verificar_trabalho.gd`, `verificar_desktop.gd`, `verificar_daily.gd`, `verificar_hud_relogio.gd`, `verificar_pontualidade.gd`, `verificar_posto_v1.gd`, `verificar_posto_v2a.gd`, `verificar_entrevista_v2.gd` (1393) e `verificar_regressoes.gd`. `python3 tools/validar_paper.py`: 544 sprites, saída 0. Com janela, `verificar_refinamento_visual.gd -- --capturas` passou em 844×390, 1688×780, 1280×720 e 2340×1080 (102 checagens, 0 falhas). `verificar_videochamada_v3.gd -- --capturas` passou nas mesmas quatro resoluções (908, 0 falhas). Em 2340×1080, uma rodada sem `--capturas` falhou em cliques do onboarding; três reruns e as capturas passaram. Nesta máquina a janela 2340×1080 cabe na tela 3024×1964. Capturas e GIF em `_arquivo_local/relatorios_validacao/refinamento-visual/`. Aceite visual e funcional: pendente.

Execução em 2026-12-24, depois da Videochamada V3 candidata: `godot --headless -s tests/rodar_testes.gd` com 415 testes, 0 falharam (baseline nesta árvore, antes da mudança: 408, 0 falharam). Novo: `test_videochamada_v3.gd` (7). Verificadores headless com 0 falhas: `verificar_videochamada_v3.gd` (novo, 825 checagens), `verificar_expediente_lote3.gd` (caminhos de nós atualizados para a sala V3, mesmas asserções), `verificar_trabalho.gd`, `verificar_desktop.gd`, `verificar_quadro_sprint.gd`, `verificar_posto_v1.gd`, `verificar_posto_v2a.gd`, `verificar_hud_relogio.gd`, `verificar_entrevista_v2.gd` (1393 checagens), `verificar_pontualidade.gd`, `verificar_daily.gd`, `verificar_regressoes.gd`, `verificar_celular_v4_interacao.gd` (4178), `verificar_introducao.gd` e `verificar_evolucao.gd`. Com janela, `verificar_videochamada_v3.gd -- --capturas` passou em 844×390, 1688×780, 1280×720 e 2340×1080 (825 checagens, 0 falhas em cada). Em 2340×1080 a primeira rodada da bateria final falhou em 6 checagens de encerrar/Esc e estourou o tempo (janela maior que a tela; entrada de teclado e clique não chegaram); três rodadas seguidas na mesma resolução passaram com 0 falhas. Fica registrado como instabilidade do teste com janela grande, a observar; capturas em `_arquivo_local/relatorios_validacao/videochamada_v3/<resolução>/`, GIFs com `python3 tools/montar_gif_videochamada_v3.py`. Aceite visual e funcional: pendente.

Execução em 2026-12-22, depois da HUD e do controle temporal candidatos: 371 testes, 0 falharam (baseline 370). `verificar_hud_relogio.gd`: 0 falhas.

A tarefa seguinte só registrou o ADR 0011 e a prioridade visual. Não alterou código, asset, cena, save nem regra. A suíte foi reexecutada nessa tarefa: 243 testes, 0 falharam. `verificar_regressoes.gd`: 0 falhas.

A ampliação do ADR 0011 para o sistema RPG de pets também foi só documentação. A suíte reexecutada nessa tarefa: 243 testes, 0 falharam. `verificar_regressoes.gd`: 0 falhas.

A integração candidata do Novo Jogo V2 acrescentou `test_novo_jogo_v2.gd`. A suíte passou a 249 testes, 0 falharam. `verificar_novo_jogo_v2.gd`, `verificar_pets_v2.gd` e `verificar_regressoes.gd`: 0 falhas.

A correção candidata V2.1 acrescentou `test_novo_jogo_v21.gd` e testes de âncora em `test_novo_jogo_v2.gd`. A suíte passou a 261 testes, 0 falharam. `python3 tools/validar_v21b_piloto.py`: 150 verificações, saída 0. O aceite visual não foi registrado.

O popup candidato de validação acrescentou testes de mensagem, origem, região e ícones em `test_novo_jogo_v2.gd`. A suíte passou a 263 testes, 0 falharam. `verificar_novo_jogo_v2.gd` e `verificar_regressoes.gd`: 0 falhas. Capturas em `/tmp/popup-notificacao-*.png` e GIFs em `_arquivo_local/relatorios_validacao/popup_notificacao/`. O aceite visual não foi registrado.

A correção candidata das âncoras do palco acrescentou `test_ancoras_palco_novo_jogo.gd`. A suíte passou a 272 testes, 0 falharam. `verificar_novo_jogo_v2.gd`, `verificar_pets_v2.gd` e `verificar_regressoes.gd`: 0 falhas. Capturas em `/tmp/palco-novo-jogo-*.png`. GIFs de fumaça, respiração e pet em `_arquivo_local/relatorios_validacao/palco_novo_jogo/`. O aceite visual não foi registrado.

O lote Evolução V1 (2026-12-22) acrescentou `test_progressao.gd` (13 testes de domínio) e `verificar_evolucao.gd` (distribuição inicial e app Evolução com cliques e toques reais; `-- --capturas` em 844×390 e 1688×780). Suíte: 370 testes, 0 falharam (baseline 357). Os verificadores que abrem a casa jogável concluem a distribuição pelo domínio real com `tests/apoio_progressao.gd`. GIF: `tests/gravar_evolucao_v1.gd` (Movie Maker) e `tools/video/montar_gif_evolucao_v1.sh`.

A Entrevista V2 candidata (2026-12-22) acrescentou `test_dialogo_entrevista.gd` e `verificar_entrevista_v2.gd`. A suíte passou a 357 testes, 0 falharam (antes 336 nesta árvore). `verificar_entrevista_v2.gd`: 1393 checagens, 0 falhas, headless e com janela em 1× e 2×. O aceite visual não foi registrado.

Baseline imediatamente anterior, na mesma árvore, antes de editar os comportamentos: 233 testes, 0 falharam.

| Comando | Resultado |
|---|---|
| `godot --headless --import` | saiu 0 |
| `godot --headless -s tests/rodar_testes.gd` | 331 testes, 0 falharam |
| `python3 tools/validar_celular_v3.py` | 170 verificações, 21 PNGs, saída 0 |
| `godot --headless -s tests/verificar_celular_v3.gd` | integração OK |
| `godot --headless -s tests/verificar_som_digitacao.gd` | 0 falhas |
| `python3 tools/validar_digitacao.py` | 5 WAVs, saída 0 |
| `python3 tools/validar_audio.py` | 11 WAVs, saída 0 |
| `godot --headless -s tests/verificar_pets_v2.gd` | 0 falhas |
| `godot --headless -s tests/verificar_pets_v2_anim.gd` | 0 falhas |
| `godot --headless -s tests/verificar_pets_v2_completo.gd` | 0 falhas |
| `godot --headless -s tests/verificar_comportamentos_pets_v2.gd` | 96 verificações, 0 falhas |
| `godot --headless -s tools/verificar_assets_pets_v2.gd` | 18 PNGs, 0 falhas |
| `godot --headless -s tools/verificar_assets_pets_v2_anim.gd` | 76 estados, 195 quadros, 0 falhas |
| `godot --headless -s tools/verificar_assets_pets_v2_completo.gd` | 76 estados, 195 entradas, 0 falhas |
| `godot --headless -s tests/verificar_menu_inicial_v2.gd` | 0 falhas |
| `godot --headless -s tests/verificar_regressoes.gd` | 0 falhas |
| `godot --headless -s tests/verificar_entrevista_v2.gd` | 1393 checagens, 0 falhas (2026-12-22) |
| `python3 tools/validar_paper.py` | 544 sprites, obrigatórios 27/27, saída 0 |
| `python3 tools/validar_pets_v2.py` | 18 PNGs, 9 pares, saída 0 |
| `python3 tools/validar_pets_v2_anim.py` | 183 PNGs, 76 estados, saída 0 |
| `python3 tools/validar_pets_v2_completo.py` | 18 estáticos + 183 animados, 76 estados, 195 entradas, saída 0 |
| `python3 tools/validar_menu_inicial_v2.py` | 30 PNGs, 7 camadas, 3 trilhas, saída 0 |
| `python3 tools/validar_posto_v1.py` | 66 PNGs, saída 0 |
| `python3 tools/validar_posto_v2a.py` | 240 PNGs, saída 0, mobília V1 com hash idêntico |
| `python3 tools/validar_posto_v2.py` | 2328 PNGs, saída 0, 6 hashes de mobília V1 |
| `python3 tools/validar_cabelos_frontais_v2.py` | 16 PNGs, saída 0 |
| `python3 tools/validar_caminhada_v3a.py` | 209 verificações, saída 0 |
| `python3 tools/validar_moradias_v1.py` | 689 verificações, saída 0 |
| `python3 tools/validar_moradias_v12.py` | 97 verificações, saída 0 |
| `tests/verificar_caminhada_v3a.gd` | 0 falhas |
| `tests/verificar_moradias_v1.gd` | 0 falhas |
| `tests/verificar_moradias_v11.gd` | 0 falhas |
| `tests/verificar_moradias_v12.gd` | 0 falhas |
| `tests/verificar_daily.gd` | 0 falhas |
| `tests/verificar_desktop.gd` | 0 falhas |
| `tests/verificar_posto_v1.gd` | 0 falhas |
| `tests/verificar_posto_v2a.gd` | 0 falhas |
| `tests/verificar_posto_v2.gd` | 0 falhas |
| `tests/verificar_trabalho.gd` | 0 falhas |

`tests/test_*.gd` estende `tests/caso_de_teste.gd`. Helpers: `igual` e `verdadeiro`. Uma falha não aborta o arquivo. O runner só carrega arquivos cujo nome começa com `test_`.

`tests/verificar_*.gd` estende `SceneTree` e percorre interface com save isolado. Não entram na contagem da suíte de regra. Com janela, `-- --capturas` grava PNG em `/tmp/`. Headless não gera essas imagens.

O validador do paper doll imprime caminhos preparados sem arquivo. Nesta execução: canvas 128×256, obrigatórios presentes 27/27, coleção aprovada com 544 sprites, saída 0. Os preparados ausentes são olhos, sobrancelhas, bocas e `bigodes/m_curto.png`. Ausência de preparado não derruba o validador.

Não reuse a contagem 321 depois de adicionar um teste. Rode de novo.

HUD temporal: `godot --headless -s tests/verificar_hud_relogio.gd`. Capturas com janela: `godot -s tests/capturar_hud_relogio.gd` (844×390) e `-- --escala=2` (1688×780). GIF: `python3 tools/montar_gif_hud_relogio.py`.

Capturas com janela dos pets: `godot -s tests/verificar_pets_v2.gd -- --capturas`. Arquivos em `/tmp/pets-v2-*.png`. Cópias em `_arquivo_local/relatorios_validacao/pets_v2/`. Capturas das animações: `godot -s tests/verificar_pets_v2_anim.gd -- --capturas`. Arquivos em `/tmp/pets-v2-anim-*.png`. Cópias em `_arquivo_local/relatorios_validacao/pets_v2_anim/`. Capturas dos comportamentos: `godot -s tests/verificar_pets_v2_completo.gd -- --capturas`. Arquivos em `/tmp/pets-v2-completo-*.png`. Cópias e GIFs em `_arquivo_local/relatorios_validacao/pets_v2_completo/`. Capturas do menu: `godot -s tests/verificar_menu_inicial_v2.gd -- --capturas`. Arquivos em `/tmp/menu-inicial-v2-*.png`. Cópias em `_arquivo_local/relatorios_validacao/menu_inicial_v2/`. Capturas do popup de validação: `godot -s tests/verificar_novo_jogo_v2.gd -- --capturas`. Arquivos em `/tmp/popup-notificacao-*.png`. Quadros e GIFs: `godot -s tests/capturar_popup_notificacao.gd`. Cópias em `_arquivo_local/relatorios_validacao/popup_notificacao/`. Capturas do palco: `godot -s tests/capturar_palco_novo_jogo.gd`. Arquivos em `/tmp/palco-novo-jogo-*.png`. GIFs em `_arquivo_local/relatorios_validacao/palco_novo_jogo/`. Capturas da mobília V1.2: `godot -s tests/capturar_moradias_v12.gd`. Arquivos em `_arquivo_local/relatorios_validacao/moradias_v12/`. Capturas do Celular V3: `godot -s tests/capturar_celular_v3.gd`. Arquivos e GIF em `_arquivo_local/relatorios_validacao/celular_v3/`.
