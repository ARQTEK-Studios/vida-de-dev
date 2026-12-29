# Empresas V1 — evolução corporativa

Lote 5. Decisão: [ADR 0032](../decisions/v1/0032-evolucao-corporativa.md). Flag `empresas_v1`, desligada por padrão. Para testar numa sessão: `godot ... -- --empresas-v1`.

## Arquivos

| Arquivo | Papel |
|---|---|
| `core/empresas.gd` | Estado, ciclos, eventos, influência do jogador e leitura para a tela. |
| `data/empresas/empresas_v1.json` | Perfis, setores, empresas antigas, motor, eventos, situações e pesos do jogador. |
| `scenes/celular/app_empregos.gd` | Aba "Empresa" no app Contratos. |
| `tests/test_empresas.gd` | 17 testes do domínio. |
| `tests/verificar_empresas.gd` | Verificador da aba com celular real, clique, toque e capturas. |

## Indicadores

Todos vão de 0 a 100: saúde financeira, maturidade técnica, satisfação dos clientes, dívida técnica (menor é melhor), clima organizacional e crescimento.

## Quando a empresa muda

Só à noite, em `Simulation.dormir`. Abrir a tela, salvar ou carregar não muda nada.

| Ciclo | Quando | O que acontece |
|---|---|---|
| Diário | Toda noite | Satisfação anda 1 ponto em direção ao alvo (maturidade, dívida e clima). |
| Semanal | Dia múltiplo de 7 | Dívida, clima e crescimento se aproximam dos alvos. Pode haver evento semanal. |
| Mensal | Dia múltiplo de 30 | Nova fase da economia. Saúde e maturidade se aproximam dos alvos. Pode haver evento mensal. |
| Sprint | A cada 14 ou 21 dias, conforme o perfil | Entrega simulada dos outros times. A janela de influência do jogador recomeça. |

## Eventos corporativos

| Evento | Ciclo | Condição | Chance | Intervalo |
|---|---|---|---:|---:|
| Investimento | Mensal | Crescimento ≥ 55 e saúde ≤ 70 | 20% | 90 dias |
| Expansão | Mensal | Saúde ≥ 60 e crescimento ≥ 65 | 20% | 120 dias |
| Novos clientes | Semanal | Satisfação ≥ 55 | 12% | 21 dias |
| Cancelamento de contrato comercial | Semanal | Satisfação ≤ 50 | 20% | 21 dias |
| Contratação | Mensal | Saúde ≥ 50 e crescimento ≥ 50 | 20% | 45 dias |
| Reestruturação | Mensal | Saúde ≤ 50 | 25% | 120 dias |
| Layoff | Mensal | Saúde ≤ 35 | 30% | 150 dias |
| Mudança de gestor | Mensal | Sempre | 12% | 120 dias |
| Congelamento salarial | Mensal | Saúde ≤ 45 | 30% | 180 dias |
| Investimento em infraestrutura | Mensal | Saúde ≥ 55 e maturidade ≤ 75 | 20% | 90 dias |
| Crise financeira | Mensal | Saúde ≤ 60 | 20% | 120 dias |
| Crise tecnológica | Semanal | Dívida ≥ 60 | 15% | 45 dias |

Os efeitos e as frases estão no JSON. Exemplos: "Recebemos investimento. Agora podemos contratar mais reuniões." e "A empresa está passando por uma otimização de talentos." A frase sempre pertence ao evento que aconteceu.

## Influência do jogador

Só na empresa do contrato atual, e no máximo ±3 por indicador em cada janela de sprint.

| Fato | Efeito |
|---|---|
| Meta da sprint cumprida | Satisfação +1, maturidade +1 |
| Meta da sprint perdida | Satisfação −1 |
| Release publicada sem bugs | Satisfação +1, maturidade +1 |
| Release publicada com bugs | Satisfação −1, dívida +1 |
| Rollback | Satisfação −1, maturidade −1 |
| Refatoração concluída | Dívida −2, maturidade +1 |
| Incidente P0/P1 (pico) | Satisfação −3 |
| Incidente P2/P3 | Satisfação −1 |
| Incidente grave resolvido | Satisfação +2 |
| Incidente leve resolvido | Satisfação +1 |

Cada fato conta uma vez, pela chave que o próprio registro já tem. Salvar e carregar não conta de novo.

## O que a empresa muda no expediente

Com a flag ligada, crescimento ≥ 70 deixa as solicitações do PO mais frequentes (+2 de peso). Saúde ≤ 30 ou dívida ≥ 75 deixa problemas de ambiente e integração mais frequentes (+2). Não há promoção, demissão nem troca de contrato. `Empresas.derivados` já calcula orçamento, estabilidade, pressão de demandas e abertura para promoção para o Lote 6.

## Tela

App Contratos, aba "Empresa". Esquerda: logo, nome, perfil, fase da economia, situação e comunicados internos (data em dourado, texto com rolagem). Direita: os 6 indicadores com valor e barra (verde ≥ 60, dourado 35 a 59, coral < 35; a dívida usa a escala invertida). Voltar retorna a "Meus contratos". Layout de 584×354 dentro do painel, VT323, mesma moldura das outras abas.

## Equilíbrio medido

Simulação de 2 anos com 66 empresas, sementes 42, 7 e 1234: médias perto de 50 em todos os indicadores, situações variadas (cerca de 55% estáveis, 20% em crise financeira, 10% em expansão, 10% com engenharia madura) e todos os 12 eventos acontecendo. Valores PROPOSTOS; podem ser ajustados no JSON.
