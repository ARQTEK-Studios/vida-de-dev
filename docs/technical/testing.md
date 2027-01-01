# Testes

## Caminhada modular V3C.2 (2027-01-01)

Linha de base: 793 testes, 0 falhas. Depois: 799 testes, 0 falhas, com seis testes em `tests/test_caminhada_v3c.gd`. O verificador da casa também cobre o pet fechando o corredor da cama. Execuções com `HOME` isolado em `/tmp/caminhada-v3c2-home`.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 799 testes, 0 falhas |
| `godot --headless -s tests/verificar_caminhada_v3c.gd` | 0 falhas |
| `godot --headless -s tests/verificar_caminhada_v3a.gd` | 0 falhas |
| `godot --headless -s tests/verificar_moradia_v3b.gd` | 0 falhas |
| `godot --headless -s tests/verificar_introducao.gd` | 0 falhas |
| `godot --headless -s tests/verificar_sono_v1.gd` | 138 verificações, 0 falhas |
| `godot --headless -s tests/verificar_entrada_trabalho.gd` | 145 verificações, 0 falhas |
| `python3 tools/validar_caminhada_v3c.py` | 1589 verificações, 0 falhas |
| ZIP `demo/verificar.gd` | 6726 verificações, 0 falhas |
| ZIP `demo/verificar_nuca.gd` | 288 verificações, 0 falhas |

Aceite visual: PENDENTE.

## Luz noturna da quitinete (2027-01-01)

Linha de base: 793 testes, 0 falhas. Depois: 793 testes, 0 falhas. `tests/test_moradias_v1.gd` e `tests/test_moradias_v12.gd` passam a exigir que a noite preserve a luz pintada do interior e que a janela continue com a paisagem noturna. `tests/verificar_moradias_v11.gd` e `tests/verificar_moradias_v12.gd` conferem o compositor e os moradores às 21:00. Execuções com `HOME` isolado em `/tmp/luz-noite-home-testes`. Capturas em `/tmp/luz-noite-quitinete/`.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 793 testes, 0 falhas |
| `godot --headless -s tests/verificar_moradias_v12.gd` | 0 falhas |
| `godot --headless -s tests/verificar_moradias_v11.gd` | 0 falhas |
| `python3 tools/validar_moradias_v1.py` | 689 verificações, 0 falhas |
| `python3 tools/validar_moradias_v12.py` | 97 verificações, 0 falhas |

Aceite visual: PENDENTE.

## Distratores do teste técnico (2027-01-01)

Linha de base: 792 testes, 0 falhas. Depois: 793 testes, 0 falhas, com o teste novo `test_distratores_sem_gabarito_obvio` em `tests/test_banco_perguntas.gd`. Execuções com `HOME=/tmp/teste-distratores/home`.

| Comando | Resultado |
|---|---|
| `python3 tools/gerar_perguntas.py data/perguntas.json` | 69 perguntas |
| `godot --headless -s tests/rodar_testes.gd` | 793 testes, 0 falhas |
| `godot --headless -s tests/verificar_regressoes.gd` | 0 falhas |

Aceite visual: PENDENTE.

## Devolução de cards próprios (2026-12-29)

Linha de base: 787 testes, 0 falhas. Depois: 790 testes, 0 falhas. `tests/test_equipe.gd` passou a ter 26 testes, cobrindo devolução direta, eventos de equipe, flag desligada e meta da sprint. `tests/verificar_equipe.gd`: 2168 verificações, 0 falhas. Execuções com `HOME` isolado em `/tmp/equipe-v1`. Aceite visual e funcional: PENDENTE.

## Responsabilidades e gestão de equipe (2026-12-29)

Linha de base registrada antes das alterações: 756 testes, 0 falhas. Depois: 787 testes, 0 falhas, com 8 testes em `tests/test_responsabilidades.gd` e 23 em `tests/test_equipe.gd`, apoiados por `tests/apoio_equipe.gd`. Execuções com `HOME` isolado em `/tmp/equipe-v1`.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 787 testes, 0 falhas |
| `verificar_equipe.gd` sem janela, 844×390 e 1688×780 | 2168 verificações, 0 falhas em cada |
| Beckett MCP em editor isolado | 49 verificações, 0 falhas |
| `verificar_integracao_expediente.gd` | 359 verificações, 0 falhas |
| `verificar_continuidade.gd` | 618 verificações, 0 falhas |
| `verificar_d20.gd` | 611 verificações, 0 falhas |
| `verificar_entregas.gd` | 2338 verificações, 0 falhas |
| `verificar_eventos.gd` | 2592 verificações, 0 falhas |
| `verificar_desempenho.gd` | 631 verificações, 0 falhas |
| `verificar_promocoes.gd` | 1135 verificações, 0 falhas |
| `verificar_videochamada_v3.gd` | 908 checagens, 0 falhas |
| `verificar_regressoes`, `verificar_d20_apresentacao`, `verificar_empresas`, `verificar_daily`, `verificar_agenda_v2`, `verificar_devlab_jogo`, `verificar_expediente_v4`, `verificar_expediente_lote3`, `verificar_quadro_sprint`, `verificar_sprint_cinco_dias`, `verificar_rpg_social_jornada`, `verificar_negociacao_salarial`, `verificar_carreira`, `verificar_contratos_v2`, `verificar_celular_v4_interacao`, `verificar_entrada_trabalho`, `verificar_saude_v2`, `verificar_sono_v1`, `verificar_hud_relogio` | 0 falhas |

`tests/verificar_equipe.gd` estende `verificar_integracao_expediente.gd` e cobre arrastar e soltar, mouse, toque e teclado, sobrecarga, execução autônoma, impedimento, revisão, evento de equipe, save/load e o ciclo de deploy e refinamento. Capturas em `/tmp/equipe-v1/capturas`.

Aceite visual e funcional: PENDENTE.

## Ajustes finais da continuidade do expediente (2026-12-29)

Linha de base registrada antes dos ajustes: 747 testes, 0 falhas. Depois: 756 testes, 0 falhas. `tests/test_continuidade.gd` tem 29 testes, `tests/test_energia_atividade.gd` tem 26 e `tests/test_desempenho.gd` tem 14. Execuções com `HOME` isolado em `/tmp/continuidade-ajustes`.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 756 testes, 0 falhas |
| `verificar_integracao_expediente.gd` sem janela, 844×390 e 1688×780 | 359 verificações, 0 falhas em cada |
| `verificar_continuidade.gd` | 618 verificações, 0 falhas |
| Beckett MCP em editor isolado | 48 verificações, 0 falhas |
| `verificar_desempenho.gd` com cópia de save empregado | 770 verificações, 0 falhas |
| `verificar_promocoes.gd` com cópia de save empregado | 1203 verificações, 0 falhas |
| `verificar_d20.gd` | 611 verificações, 0 falhas |
| `verificar_entregas.gd` | 2338 verificações, 0 falhas |
| `verificar_eventos.gd` | 2592 verificações, 0 falhas |
| `verificar_videochamada_v3.gd` | 908 checagens, 0 falhas |
| `verificar_regressoes`, `verificar_d20_apresentacao`, `verificar_empresas`, `verificar_daily`, `verificar_agenda_v2`, `verificar_devlab_jogo`, `verificar_expediente_v4`, `verificar_expediente_lote3`, `verificar_quadro_sprint`, `verificar_sprint_cinco_dias`, `verificar_rpg_social_jornada`, `verificar_negociacao_salarial`, `verificar_carreira`, `verificar_contratos_v2`, `verificar_celular_v4_interacao`, `verificar_entrada_trabalho`, `verificar_saude_v2`, `verificar_sono_v1`, `verificar_hud_relogio` | 0 falhas |

`tests/verificar_integracao_expediente.gd` estende `verificar_continuidade.gd` e liga as 11 flags de `data/carreira/d20_v1.json` ao mesmo tempo, incluindo `eventos_v1` e `entregas_v1`. Cobre eventos durante D20, deploy, refinamento, daily, onboarding, call do colega, resultado do ticket, banco de horas e fim do expediente. Os verificadores que isolam `eventos_v1` continuam como estavam.

Aceite visual e funcional: PENDENTE.

## Validação da continuidade do expediente (2026-12-29)

Linha de base registrada antes das alterações: 700 testes, 0 falhas. Depois: 747 testes, 0 falhas, com 26 testes em `tests/test_continuidade.gd` e 21 em `tests/test_energia_atividade.gd`, apoiados por `tests/apoio_continuidade.gd`. Execuções com `HOME` isolado em `/tmp/continuidade-expediente`.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 747 testes, 0 falhas |
| `verificar_continuidade.gd` sem janela, 844×390 e 1688×780 | 618 verificações, 0 falhas em cada |
| Beckett MCP em editor isolado | 82 verificações, 0 falhas |
| `verificar_d20.gd` | 611 verificações, 0 falhas |
| `verificar_regressoes`, `verificar_d20_apresentacao`, `verificar_entregas`, `verificar_eventos`, `verificar_daily`, `verificar_agenda_v2`, `verificar_devlab_jogo`, `verificar_expediente_v4`, `verificar_expediente_lote3`, `verificar_quadro_sprint`, `verificar_sprint_cinco_dias`, `verificar_videochamada_v3`, `verificar_rpg_social_jornada`, `verificar_promocoes`, `verificar_desempenho`, `verificar_negociacao_salarial`, `verificar_carreira`, `verificar_contratos_v2`, `verificar_celular_v4_interacao`, `verificar_entrada_trabalho`, `verificar_saude_v2`, `verificar_sono_v1`, `verificar_hud_relogio` | 0 falhas |

`verificar_d20.gd` tinha 187 verificações e 32 falhas. A causa era `eventos_v1`, ligada por padrão: depois da rolagem de 45 minutos, um evento dinâmico abria sobre o quadro e impedia reabrir o painel do piloto. O verificador passou a desligar só essa flag, sem mudar expectativas. O fluxo de eventos continua coberto por `verificar_eventos.gd`.

Aceite visual e funcional: PENDENTE.

## Validação de promoções e carreira 6A–6C (2026-12-29)

Linha de base registrada antes das alterações: 660 testes, 0 falhas. Depois: 700 testes, 0 falhas, com 13 testes em `tests/test_desempenho.gd`, 12 em `tests/test_promocoes_6b.gd` e 15 em `tests/test_promocoes_6c.gd`. Execuções com `HOME` isolado em `/tmp/promocoes-v1`.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 700 testes, 0 falhas |
| `verificar_desempenho.gd` sem janela, 844×390 e 1688×780, com cópia de save | 770 verificações, 0 falhas em cada |
| `verificar_promocoes.gd` sem janela, 844×390 e 1688×780, com cópia de save | 1203 verificações, 0 falhas em cada |
| Beckett MCP | 6A 20, 6B 18 e 6C 51 verificações, 0 falhas |
| `verificar_regressoes`, `verificar_contratos_v2`, `verificar_negociacao_salarial`, `verificar_celular`, `verificar_daily`, `verificar_eventos`, `verificar_empresas`, `verificar_videochamada_v3`, `verificar_carreira`, `verificar_banco_v2`, `verificar_quadro_sprint` | 0 falhas |
| `verificar_expediente_v4` e `verificar_expediente_lote3` | 0 falhas |
| `verificar_d20` | 187 verificações, 32 falhas, iguais no código anterior |

`verificar_expediente_v4.gd` e `verificar_expediente_lote3.gd` falhavam porque `eventos_v1` vem ligada: um evento dinâmico pausava o relógio e cobria o quadro. Os dois passaram a desligar só essa flag, como `verificar_quadro_sprint.gd`, sem mudar expectativas. O fluxo de eventos continua coberto por `verificar_eventos.gd`.

## Validação da Negociação Salarial V1 (2026-12-29)

Linha de base: 650 testes, 0 falhas. Depois da mudança: 660 testes, 0 falhas, com 10 testes novos em `tests/test_negociacao_salarial.gd`. Execuções com `HOME=/tmp/negociacao-salarial/home`.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 660 testes, 0 falhas |
| `godot --headless -s tests/verificar_negociacao_salarial.gd` | 572 verificações, 0 falhas |
| `godot -s tests/verificar_negociacao_salarial.gd --resolution 844x390` e `1688x780` com `--capturas` | 572 verificações, 0 falhas em cada |
| `verificar_regressoes`, `verificar_contratos_v2`, `verificar_entrevista_v2`, `verificar_daily`, `verificar_celular`, `verificar_empresas` | 0 falhas |
| `verificar_rpg_social_jornada.gd -- --rpg-social-v1 --jornada-flexivel-v2 --banco-horas-v1` | 12 verificações, 0 falhas |
| `verificar_expediente_v4` e `verificar_expediente_lote3` | Falhas já presentes antes deste lote |

Beckett MCP, editor isolado na porta 8775: 80 verificações, 0 falhas, cobrindo os quatro resultados, cooldown, duplicidade, folha CLT e PJ, recarga do save, cópia do save do usuário, banco de horas, mouse, toque, teclado e as duas resoluções. `ui_audit` apontou `text_overflow` nas três respostas da chamada, que quebram linha e aparecem inteiras nas capturas.

## Validação do RPG Social V1, jornada flexível e banco de horas (2026-12-28)

Linha de base: 641 testes, 0 falhas. Depois da mudança, com as flags desligadas: 650 testes, 0 falhas, incluindo 9 testes novos em `tests/test_rpg_social_jornada.gd`.

| Comando | Resultado |
|---|---|
| `HOME=/tmp/rpg-social/home godot --headless -s tests/rodar_testes.gd` | 650 testes, 0 falhas |
| `HOME=/tmp/rpg-social/home godot --headless -s tests/verificar_regressoes.gd` | 0 falhas |
| `godot --headless -s tests/verificar_rpg_social_jornada.gd -- --rpg-social-v1 --jornada-flexivel-v2 --banco-horas-v1` | 12 verificações, 0 falhas |
| `godot -s tests/verificar_rpg_social_jornada.gd --resolution 844x390` e `1688x780` com `--capturas` | 12 verificações, 0 falhas em cada |

Beckett MCP 1.17, editor isolado na porta 8775: `validate_script` sem avisos em `core/rpg_social.gd`, `core/jornada_flexivel.gd`, `core/banco_horas.gd`, `core/trabalho.gd`, `core/dialogo_entrevista.gd`, `core/motor_d20.gd` e `ui/controlador_jornada.gd`. Cena temporária com as flags ligadas abriu o painel de fim de expediente; `ui_audit` no painel apontou só ausência de foco inicial, corrigida com `grab_focus` adiado. `assert_screen_text` no modo quiet não leu o texto do botão. Evidências em `_arquivo_local/relatorios_validacao/rpg-social-jornada/`.

Aceite visual e funcional: PENDENTE. Flags permanecem desligadas.

## Validação da sprint de cinco dias corridos, V2A (2026-12-27)

Linha de base: 627 testes, 0 falhas. Depois da mudança: 641 testes, 0 falhas, incluindo 13 testes novos em `tests/test_sprint_cinco_dias.gd`. `verificar_sprint_cinco_dias.gd` passou sem janela e com capturas. Também passaram `verificar_quadro_sprint.gd`, `verificar_entregas.gd`, `verificar_eventos.gd`, `verificar_daily.gd` e `verificar_regressoes.gd`. Beckett MCP validou deploy antecipado, passagem dos cinco dias, início na sexta, quadro com bugs, sprint anterior e salvar e carregar. `verificar_calendario.gd` e `verificar_expediente_lote3.gd` falharam da mesma forma com o código anterior a esta mudança.

## Validação das empresas V1, lote 5, e das regras finais do lote 4 (2026-12-28)

`tests/test_empresas.gd` (17 testes): flag desligada, identidades do catálogo, eventos completos, evolução sem emprego, dormir, empresas independentes, limites 0–100 em 400 noites, persistência e determinismo depois de carregar, uma atualização por período, eventos sem duplicar em 2 anos, frase do evento, incidente e entrega só na empregadora e uma vez, refatoração e sprint uma vez com teto, tela sem atualizar, contrato e save preservados, integração com o expediente, situação. `tests/test_eventos_lote4_final.gd` (9 testes): tabela aplicada uma vez, reputação, limites, criar bug e resolver sem saldo positivo, piora para P1 cobrando a diferença, falha, P0/P1 fora do limite diário, evento comum ainda limitado, energia e XP.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 641 testes, 0 falhas |
| `godot --headless -s tests/rodar_testes.gd -- --empresas-v1` | 641 testes, 0 falhas |
| `godot --headless -s tests/verificar_empresas.gd` | 346 verificações, 0 falhas |
| `godot -s tests/verificar_empresas.gd --resolution LxA -- --capturas` em 844×390, 1688×780, 2400×1080 e 1024×768 | 346 verificações, 0 falhas em cada |
| `verificar_contratos_v2`, `verificar_eventos`, `verificar_entregas`, `verificar_celular`, `verificar_regressoes` (com e sem `-- --empresas-v1`) | 0 falhas |
| `verificar_trabalho.gd` | 6 falhas, as mesmas com os arquivos anteriores a este lote (vêm da ativação das flags `entregas_v1` e `eventos_v1`) |

Beckett MCP 1.17: `validate_script` sem avisos em `core/empresas.gd`; cena de demonstração com a aba aberta, `ui_audit` sem texto cortado (os alvos abaixo de 44 px são as abas de 26 px e o rodapé de 32 px que o app Contratos V2 já usava); assinatura do estado das empresas igual antes e depois de abrir a aba e voltar; sem erros no log.

Evidências: `_arquivo_local/relatorios_validacao/empresas/`. Não validado em Android e iOS nem com toque físico. Aceite visual e funcional: PENDENTE.

## Ativação das entregas e dos eventos (2026-12-27)

Com `entregas_v1` e `eventos_v1` ligadas por padrão, `verificar_regressoes.gd`, `verificar_entregas.gd`, `verificar_eventos.gd`, `verificar_daily.gd` e `verificar_quadro_sprint.gd` passaram. `verificar_quadro_sprint.gd` desliga as duas flags para continuar verificando o quadro anterior. `tests/apoio_entregas.gd` e dois testes de `tests/test_desafios_trabalho.gd` desligam os eventos para isolar o comportamento que verificam.

## Validação dos eventos V1, lote 4 (2026-12-27)

`tests/test_eventos_dinamicos.gd` acrescenta 21 testes: limites, contexto, dailys, solicitações do PO, mudanças de escopo, incidentes, investigação, resoluções, persistência, XP e balanceamento.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 601 testes, 0 falhas |
| `godot -s tests/verificar_eventos.gd -- --capturas` | 2592 verificações, 0 falhas |
| `godot --headless -s tests/verificar_entregas.gd` | 2338 verificações, 0 falhas |
| `godot --headless -s tests/verificar_d20.gd` | 610 verificações, 0 falhas |
| `godot --headless -s tests/verificar_videochamada_v3.gd` | 908 checagens, 0 falhas |
| `godot --headless -s tests/verificar_entrada_trabalho.gd` | 145 verificações, 0 falhas |
| `verificar_regressoes.gd`, `verificar_daily.gd`, `verificar_expediente_lote3.gd`, `verificar_quadro_sprint.gd`, `verificar_hud_relogio.gd` | 0 falhas |

Beckett MCP, em cópia isolada: negociou uma solicitação do PO e abriu o histórico; replanejou a sprint com o gestor; respondeu a uma daily contextual; investigou incidentes e executou hotfix, rollback, roll-forward e mitigação. Encontrou referências de foco inválidas nas reuniões, corrigidas durante a validação. A auditoria de layout também apontou textos que quebram em duas linhas, listas com rolagem e controles desativados fora da navegação por foco.

Evidências: `_arquivo_local/relatorios_validacao/eventos_v1/`. Não validado em Android e iOS nem com toque físico. Aceite visual e funcional: PENDENTE.

## Validação das entregas V1, lote 3 (2026-12-27)

Linha de base: 562 testes, 0 falhas. `tests/test_entregas.gd` acrescenta 18 testes: 4 do sublote 3A, 8 do 3B, 2 do 3C e 4 de daily, expediente, saves, flag e troca de contrato.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 580 testes, 0 falhas |
| `godot --headless -s tests/verificar_entregas.gd` | 2338 verificações, 0 falhas |
| `godot --resolution 844x390 -s tests/verificar_entregas.gd -- --capturas` | 2338 verificações, 0 falhas |
| `godot --headless -s tests/verificar_quadro_sprint.gd` | 0 falhas |
| `godot --headless -s tests/verificar_expediente_v4.gd` | 110 verificações, 0 falhas |
| `godot --headless -s tests/verificar_expediente_lote3.gd` | 0 falhas |
| `godot --headless -s tests/verificar_d20.gd` | 610 verificações, 0 falhas |
| `godot --headless -s tests/verificar_d20_apresentacao.gd` | 1204 verificações, 0 falhas |
| `godot --headless -s tests/verificar_daily.gd` | 0 falhas |
| `godot --headless -s tests/verificar_regressoes.gd` | 0 falhas |
| `godot --headless -s tests/verificar_entrada_trabalho.gd` | 145 verificações, 0 falhas |
| `godot --headless -s tests/verificar_hud_relogio.gd` | 0 falhas |
| `python3 tools/validar_d20_v1.py` | 403 verificações, 0 falhas |

| Critério | Cobertura |
|---|---|
| 1. Conclusão antecipada | `test_3a_conclusao_antecipada_disponibiliza_release_sem_encerrar_sprint` |
| 2. Calendário da sprint | `test_3a_sprint_mantem_calendario_apos_deploy` |
| 3. Estratégias | `test_3b_estrategias_alteram_riscos_tempo_e_exposicao`, `test_3b_feature_flags_limitam_somente_a_funcionalidade` |
| 4. Persistência do D20 | `test_3b_d20_persiste_e_nao_duplica` |
| 5. Bugs publicados | `test_3b_sucesso_e_critico_publicam_bugs_conhecidos` |
| 6. Falha antes da produção | `test_3b_quatro_resultados_d20` |
| 7. Rollback compatível | `test_3b_rollback_restaura_producao_e_preserva_historico` |
| 8. Rollback incompatível | `test_3b_rollback_bloqueado_ou_malsucedido` |
| 9. Recompensas duplicadas | `test_3b_d20_persiste_e_nao_duplica`, testes de rollback e sustentação |
| 10. Novas tentativas | `test_3b_nova_tentativa_exige_recuperacao_e_tem_limite` |
| 11. Limites da sustentação | `test_3c_sustentacao_respeita_limites_e_nao_da_xp`, `test_3c_correcao_de_bugs_usa_desafio_existente` |
| 12. Daily e relógio | `test_daily_interrompe_deploy_e_retoma_sem_nova_rolagem`, `test_tempo_respeita_fim_do_expediente`, `verificar_entregas.gd`, `verificar_daily.gd` |
| 13. Saves existentes | `test_save_existente_e_flag_desligada`, `test_troca_de_contrato_preserva_historico_anterior` |
| 14. Flag desligada | `test_save_existente_e_flag_desligada`, `verificar_entregas.gd` |
| 15. Mouse, toque e teclado | `verificar_entregas.gd` repete o fluxo com os três tipos de entrada |
| 16. Quatro resultados | `test_3b_quatro_resultados_d20` |

Beckett MCP, em cópia isolada: abriu o painel pelo expediente, preparou a release, publicou por canary com 10% de exposição, fez rollback para `v1.0.0` e executou a refatoração, que ficou indisponível para repetição. Encontrou um erro de formatação no botão de ampliar a exposição. Depois da correção, repetiu o canary, ampliou a exposição para 100% e abriu o histórico, sem erros de execução. Os scripts alterados compilaram no Beckett. A auditoria de layout apontou textos que quebram em duas linhas e itens de listas com rolagem; as capturas mostram esses textos legíveis e sem sobreposição visível.

Evidências: `_arquivo_local/relatorios_validacao/entregas_v1/`. Não validado em Android e iOS nem com toque físico. Aceite visual e funcional: PENDENTE.

## Validação da apresentação D20 V1 (2026-12-27)

Linha de base: 551 testes, 0 falhas; `verificar_d20.gd` com 287 verificações, 0 falhas. Demo isolada: 954 verificações, 0 falhas.

| Comando | Resultado |
|---|---|
| `godot --headless -s tests/rodar_testes.gd` | 562 testes, 0 falhas; 6 novos em `tests/test_d20_apresentacao.gd` |
| `godot --headless -s tests/verificar_d20.gd` | 610 verificações, 0 falhas |
| `godot --headless -s tests/verificar_d20_apresentacao.gd` | 1204 verificações, 0 falhas |
| `godot --headless -s tests/verificar_carreira.gd` | 469 verificações, 0 falhas |
| `godot --headless -s tests/verificar_expediente_v4.gd` | 110 verificações, 0 falhas |
| `godot --headless -s tests/verificar_trabalho.gd` | 0 falhas |
| `godot --headless -s tests/verificar_contratos_v2.gd` | 0 falhas |
| `godot --headless -s tests/verificar_hud_v11.gd` | 0 falhas |
| `godot --headless -s tests/verificar_hud_relogio.gd` | 0 falhas |
| `godot --headless -s tests/verificar_regressoes.gd` | 0 falhas |
| `python3 tools/validar_d20_v1.py` | 403 verificações, 0 falhas |
| `python3 tools/validar_paper.py` | 544 sprites |

Com janela, a última execução de `verificar_d20_apresentacao.gd -- --capturas` passou com 1204 verificações e 0 falhas em cada uma das resoluções 844×390, 1688×780, 1280×720, 1024×768 e 1200×500. O verificador integrado `verificar_d20.gd` passou com janela em 844×390 durante a implementação e em 1280×720 na repetição final (610 verificações, 0 falhas). Outras execuções com janela perderam cliques sintéticos; as últimas execuções desse verificador em 844×390 e 1688×780 falharam por esse motivo. Uma execução anterior em 1920×800 também falhou, e a janela mudou de tamanho durante a captura.

Beckett MCP 1.17, em cópia isolada: abriu o piloto no expediente, escolheu a estratégia, rolou, continuou, reabriu e carregou o save com o mesmo resultado. `ui_audit` com alvo de 44 px não apontou problemas na preparação nem no resultado.

Evidências: `_arquivo_local/relatorios_validacao/d20_v1/apresentacao/`. Não validado: Android e iOS em aparelho, toque físico e fluxo real de release, que não faz parte do lote 2. Aceite visual e funcional: PENDENTE.


Execução em 2026-12-27, finalização do lote 1 e lote 2 (D20 V1): `rodar_testes.gd` com 551 testes, 0 falhas. Sem janela e sem falhas: `verificar_d20.gd` (287 verificações), `verificar_introducao.gd`, `verificar_carreira.gd` (469), `verificar_expediente_v4.gd` (110) e `verificar_regressoes.gd`. Com janela, `verificar_d20.gd`: 287 verificações, 0 falhas em 844×390 e 1688×780 na última execução de cada resolução; execuções anteriores com janela perderam alguns cliques. Beckett MCP 1.17 validou os scripts e o fluxo do piloto, incluindo reabertura e carregamento do save. Evidências em `_arquivo_local/relatorios_validacao/d20_v1/`. Ver [D20 V1](../gameplay/d20-v1.md).


Execução final em 2026-12-27, Carreira V1, lote 1 com bloqueio ativo: `godot --headless -s tests/rodar_testes.gd` com 521 testes, 0 falharam. `tests/test_carreira_cargos.gd` verifica o alcance das 270 combinações de origem, cargo e especialidade, as feature flags e o fluxo completo dos sete cargos novos. Sem janela e sem falhas: `verificar_carreira.gd` (385 verificações, quatro resoluções), `verificar_linkadao.gd`, `verificar_contratos_v2.gd`, `verificar_evolucao.gd` (erros esperados do teste de falha ao salvar) e `verificar_regressoes.gd`. Na rodada imediatamente anterior, `verificar_entrevista_v2.gd`: 1393 verificações, 0 falhas. `tools/validar_linkadao.py`: 1108 verificações, 0 falhas.

Beckett MCP, em uma cópia isolada do projeto: vaga sênior bloqueada, com botão desativado e lista das habilidades que faltam; vaga Mobile bloqueada; vaga júnior elegível com candidatura enviada pela interface; saves de teste dos schemas 14, 15 e 16 carregados no schema 16; candidatura anterior abrindo o teste técnico; contrato anterior concluindo uma tarefa e mantendo o resultado após salvar e carregar; vaga de Arquiteto de Software com a flag ligada somente nessa sessão. Ao fechar um popup depois de trocar de aplicativo, houve um erro ao devolver o foco a um controle removido; o popup fechou. Capturas em `_arquivo_local/relatorios_validacao/carreira_v1/beckett-*.png`. Android e iOS: não testado. Aceite: PENDENTE.

Execução em 2026-12-27, depois do resumo das habilidades técnicas no final do detalhe da vaga: 512 testes, 0 falharam. `verificar_carreira.gd` sem janela: 377 verificações, 0 falhas, nas quatro resoluções. `verificar_linkadao.gd` sem janela: 0 falhas. Com janela, a verificação de interação teve falhas de entrada e parou antes de terminar; uma captura separada em 844×390 confirmou o novo layout.


Execução em 2026-12-27, depois da Carreira V1, lote 1: `godot --headless -s tests/rodar_testes.gd` com 512 testes, 0 falharam (baseline imediatamente anterior: 497, 0 falharam). Novos: 15 testes em `test_carreira.gd`. `verificar_carreira.gd`: 1637 verificações, 0 falhas, sem janela e com janela e capturas, em 844×390, 1688×780, 2400×1080 e 1024×768, com mouse, toque e teclado. Sem falhas: `verificar_regressoes.gd`, `verificar_linkadao.gd`, `verificar_contratos_v2.gd`, `verificar_celular_v4_interacao.gd` e `verificar_evolucao.gd` (este último registrou erros esperados do teste de falha ao salvar). `validar_linkadao.py`: 1108 verificações, 0 falhas. `validar_celular_v4.py`: 264 verificações OK. Beckett MCP compilou os scripts novos e `app_vagas.gd` sem avisos.


Execução em 2026-12-27, depois do Sono V1: `godot --headless -s tests/rodar_testes.gd` com 497 testes, 0 falharam (baseline imediatamente anterior: 489, 0 falharam). Novos: 8 testes em `test_sono_v1.gd`. `verificar_sono_v1.gd`: 138 verificações, 0 falhas sem janela; com janela e capturas, 138 em 844×390 (com GIF) e 139 em 1688×780, 1280×720 e 2340×1080, 0 falhas. Nas primeiras rodadas com janela, alguns cliques e toques simulados não abriram a cutscene; as repetições passaram. Sem falhas: `verificar_moradias_v1.gd`, `verificar_moradias_v11.gd`, `verificar_moradias_v12.gd`, `verificar_moradia_v3b.gd`, `verificar_celular.gd`, `verificar_celular_v4_interacao.gd`, `verificar_saude_v2.gd`, `verificar_hud_relogio.gd`, `verificar_hud_v11.gd`, `verificar_evolucao.gd`, `verificar_trabalho.gd`, `verificar_daily.gd`, `verificar_agenda_v2.gd`, `verificar_pontualidade.gd`, `verificar_consequencias.gd`, `verificar_regressoes.gd`, `verificar_academia_v1.gd`, `verificar_menu_inicial_v2.gd`, `verificar_desktop.gd`, `tools/validar_paper.py` (544 sprites) e `tools/validar_moradias_v1.py` (689 verificações). `verificar_calendario.gd` falhou: a HUD compacta não contém "jan 2024", e o teste chama `_mudar_aba`, ausente em `app_banco.gd`; esses arquivos não foram alterados pelo Sono V1. Evidências em `_arquivo_local/relatorios_validacao/sono_v1/`. Android e iOS: não testado. Aceite: PENDENTE.

Execução em 2026-12-27, depois da unificação de Contratos e Expediente (ADR 0027): `godot --headless -s tests/rodar_testes.gd` com 472 testes, 0 falharam (baseline imediatamente anterior: 464, 0 falharam). Novos: 8 testes em `test_entrada_trabalho.gd`. `verificar_entrada_trabalho.gd`: 145 verificações, 0 falhas, sem janela e com janela em 844×390 e 1688×780; capturas em `/tmp/contratos-expediente/<resolução>/`. Sem falhas: `verificar_regressoes.gd`, `verificar_contratos_v2.gd`, `verificar_agenda_v2.gd` (3305), `verificar_celular.gd`, `verificar_celular_v4_interacao.gd` (3922), `verificar_linkadao.gd`, `verificar_daily.gd`, `verificar_pontualidade.gd`, `verificar_hud_relogio.gd`, `verificar_hud_v11.gd`, `verificar_expediente_lote3.gd`, `verificar_expediente_v4.gd`, `verificar_quadro_sprint.gd`, `verificar_consequencias.gd`, `verificar_desktop.gd`, `verificar_trabalho.gd` e `tools/validar_celular_v4.py` (264). `verificar_calendario.gd` mantém as falhas anteriores: HUD mostra mês e ano e busca `_dia` no celular. Aceite visual e funcional: PENDENTE.

Execução em 2026-12-27, depois da Saúde V2: `godot --headless -s tests/rodar_testes.gd` com 464 testes, 0 falharam (baseline imediatamente anterior: 452, 0 falharam). Novos: 12 testes em `test_saude_v2.gd`. `verificar_saude_v2.gd`: 1244 verificações sem janela e 1258 em cada escala com janela (844×390 e 1688×780), 0 falhas. Sem falhas: `verificar_regressoes.gd`, `verificar_consequencias.gd`, `verificar_celular.gd`, `verificar_linkadao.gd`, `verificar_agenda_v2.gd`, `verificar_contratos_v2.gd`, `verificar_daily.gd`, `verificar_trabalho.gd`, `verificar_evolucao.gd`, `verificar_pets_v2.gd`, `verificar_comportamentos_pets_v2.gd`, `verificar_hud_relogio.gd`, `verificar_celular_v4_interacao.gd` (4287 checagens) e `tools/validar_celular_v4.py`. Aceite visual e funcional: PENDENTE.

Execução em 2026-12-27, depois do deploy antecipado da sprint (mesmo ambiente Linux): `rodar_testes.gd` com 556 testes e 0 falhas (novos: 5 em `test_sprint_v2.gd`). Sem falhas: `verificar_quadro_sprint` (sem janela e com janela em 1688×780, com a etapa nova do deploy), `verificar_trabalho`, `verificar_expediente_v4` (110), `verificar_expediente_lote3` e `verificar_daily`. Aceite: PENDENTE.

Execução em 2026-12-27, depois da candidatura livre da Carreira V1 (cópia em Linux arm64, Godot 4.8 oficial): linha de base 521 testes e 0 falhas; depois, `rodar_testes.gd` com 530 testes e 0 falhas (novos: 8 em `test_compatibilidade_carreira.gd`; em `test_carreira.gd`, 5 testes de bloqueio substituídos e 1 novo de faixas). `verificar_carreira.gd`: 469 verificações e 0 falhas sem janela; com janela, `--resolution` e `--resolucao-atual`, 118 verificações e 0 falhas em cada um de 844×390, 1688×780, 2400×1080 e 1024×768 (tamanho real conferido nos PNG). Sem falhas: `verificar_linkadao`, `verificar_entrevista_v2` (1393), `verificar_celular`, `verificar_contratos_v2`, `verificar_regressoes`, `verificar_trabalho`. **Beckett MCP 1.17** (editor Godot 4.8 com o addon na mesma cópia, servidor local da VM): `validate_script` compilou os 11 scripts alterados; avisos só os anteriores (divisão inteira já anotada em `processo_seletivo.gd` e parâmetro sem uso em `status_candidatura_v4.gd`). Com o jogo rodando numa cena de demonstração fora do Git: `ui_snapshot` leu compatibilidade 17%, dificuldade muito alta e "Back-end: 2 de 30"; `ui_audit` com alvo de 44 px apontou só botões de 24 px já existentes no rodapé e no telefone; `click_button_by_text` enviou a candidatura sênior; `runtime_call` levou o processo até a avaliação final e confirmou reprovação por habilidades com frase do catálogo. Evidências em `_arquivo_local/relatorios_validacao/carreira_compatibilidade/`. Aparelhos: não testado. Aceite: PENDENTE.

Execução em 2026-12-27, depois do catálogo completo do DevLab (mesmo ambiente Linux): `rodar_testes.gd` com 514 testes, 0 falharam (novos: `test_catalogo_100_por_area_e_20_por_faixa` e `test_todo_desafio_tem_solucao_reconhecida`, que avalia os 500 desafios no motor). `verificar_devlab_jogo.gd`: 0 falhas sem janela e com janela em 1688×780; as duas contagens fixas da trilha (5 desafios e 2 bloqueados) passaram a vir do catálogo (100 e 40). Sem falhas: `verificar_celular` e `verificar_linkadao`. `verificar_celular_v4_interacao`: só as 9 falhas conhecidas de fonte no Linux. Capturas de desafios novos de cada modo em `_arquivo_local/relatorios_validacao/devlab_catalogo/`. Outras resoluções e aparelhos: não testado nesta rodada. Aceite: PENDENTE.

Execução em 2026-12-27, depois da Academia V1 (cópia do projeto em Linux arm64, Godot 4.8 oficial, janelas com Xvfb e OpenGL 3): `rodar_testes.gd` com 489 testes, 0 falharam (novos: 8 em `test_academia_v1.gd`). `verificar_academia_v1.gd`: 0 falhas sem janela e com janela em 844×390, 1688×780, 1280×720 e 2340×1080; cutscene ativa medida entre 8,78 e 9,06 s. Sem falhas: `verificar_saude_v2` (1237), `verificar_celular`, `verificar_banco_v2`, `verificar_contratos_v2`, `verificar_trabalho`, `verificar_expediente_lote3`, `verificar_daily`, `verificar_agenda_v2` (3305), `verificar_hud_relogio`, `verificar_regressoes`, `verificar_devlab_jogo`, `verificar_introducao` e `tools/validar_paper.py` (544 sprites). `verificar_celular_v4_interacao`: só "Fechar não cresceu (100×23)" no Linux. **Correção:** nas rodadas anteriores com Xvfb, `--tam=` não mudava a janela e todas as capturas "844×390, 1280×720 e 2340×1080" do BoletoBank V2 e do Contratos V2 tinham saído em 1688×780. Refeitas agora com `--resolution LxA` (tamanho real conferido em cada PNG): BoletoBank V2 e Contratos V2 com 0 falhas nas quatro resoluções. Capturas em `_arquivo_local/relatorios_validacao/`. Aparelhos Android e iOS: não testado. Aceite: PENDENTE.

Execução em 2026-12-27, depois do BoletoBank V2 e do balanceamento (cópia do projeto em Linux arm64, Godot 4.8 oficial, capturas com Xvfb): `rodar_testes.gd` com 481 testes, 0 falharam. `verificar_banco_v2.gd`: 0 falhas sem janela e com janela em 844×390, 1688×780, 1280×720 e 2340×1080. Sem falhas: `verificar_contratos_v2`, `verificar_trabalho`, `verificar_expediente_lote3`, `verificar_expediente_v4` (110), `verificar_quadro_sprint`, `verificar_daily`, `verificar_agenda_v2` (3305), `verificar_saude_v2` (1244), `verificar_devlab_jogo`, `verificar_hud_relogio`, `verificar_introducao`, `verificar_regressoes`, `verificar_celular` e `verificar_linkadao`. `verificar_celular_v4_interacao`: só "Fechar não cresceu (100×23)" no Linux (métrica de fonte). Capturas em `_arquivo_local/relatorios_validacao/boletobank_v2/`. Aceite: PENDENTE.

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
