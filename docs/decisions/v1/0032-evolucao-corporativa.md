# ADR 0032 — Evolução corporativa (empresas dinâmicas)

| Campo | Valor |
|---|---|
| Identificador | ADR-0032 |
| Versão de destino | V1 |
| Data | 2026-12-28 |
| Status da decisão | Sistema solicitado pelo proprietário (Lote 5). Valores de dinâmica e de eventos PROPOSTOS, ajustáveis em JSON. |
| Status de execução | IMPLEMENTADA, CANDIDATA A ACEITE VISUAL/FUNCIONAL |
| Aceite visual | PENDENTE |
| Feature flag | `empresas_v1`, desligada por padrão |
| Relacionados | [0003](../0003-persistencia-versionada.md), [0013](../0013-linkadao-v1.md), [0017](0017-recrutamento-entrevista-e-estagio.md), [0030](0030-entregas-deploy-rollback.md), [0031](0031-eventos-dinamicos-incidentes.md) |

## Contexto

As empresas eram nomes estáticos. Os Lotes 3 e 4 passaram a registrar releases, bugs em produção, incidentes e decisões, mas nada disso mudava a empresa. O Lote 5 pede empresas com estado próprio, que evoluam com ou sem o jogador, e com influência limitada dele.

## Decisão

- **Identidade.** Nenhum cadastro novo de empresas. O id é o `id_proposto` do Linkadão (60 empresas). As seis empresas das vagas fixas antigas (TechNorte, Kaboom Labs, Banco Itaquá, ZapFood, DataCaju, Nuvem Sertaneja) e qualquer contrato antigo fora do catálogo usam `legado:<nome>`. `Empresas.id_de` resolve as duas formas.
- **Catálogo** em `data/empresas/empresas_v1.json`: 9 perfis corporativos (startup, fintech, banco, consultoria, big tech, varejo digital, SaaS, indústria, mídia), cada um com faixas iniciais dos 6 indicadores, volatilidade e duração de sprint; mapa de todos os 45 setores do Linkadão para um perfil; mapa das empresas antigas; regras de situação; 12 eventos corporativos; pesos da influência do jogador.
- **Estado** em `GameState.empresas` (campo novo, opcional): por empresa, os indicadores 0–100 (saúde financeira, maturidade técnica, satisfação dos clientes, dívida técnica, clima organizacional, crescimento), o último dia de cada tipo de evento, o histórico recente (8 itens) e a janela de influência do jogador. Também guarda o último dia processado, a fase da economia, a fila de registros e as chaves já aplicadas.
- **Valores iniciais** determinísticos por semente e id, dentro da faixa do perfil.
- **Motor** em `core/empresas.gd`. `Empresas.novo_dia(s)` é chamado só por `Simulation.dormir`, depois de `s.dia` avançar. Cada dia é processado uma vez; o dia processado fica salvo. Ciclos:
  - diário: satisfação anda em direção a um alvo calculado pela maturidade, dívida e clima;
  - semanal (dia múltiplo de 7): dívida, clima e crescimento se aproximam dos seus alvos; variação de crescimento pela volatilidade; sorteio de evento semanal;
  - mensal (dia múltiplo de 30): fase da economia (−1, 0, +1) sorteada pela semente e pelo mês; saúde e maturidade se aproximam dos alvos; sorteio de evento mensal;
  - sprint (a cada `sprint_dias` do perfil): entrega simulada dos outros times, com chance igual ao clima; a janela de influência do jogador recomeça.
- **Equilíbrio.** Cada indicador volta aos poucos para um alvo (meio da faixa do perfil, ajustado pelos outros indicadores e pela economia), um quinto da distância por ciclo, no máximo 2 pontos. Eventos são os choques.
- **Sorteios** por hash de `[semente, empresa, dia, motivo]`. Salvar e carregar não muda nem repete resultados.
- **Eventos** (12): investimento, expansão, novos clientes, cancelamento de contrato comercial, contratação, reestruturação, layoff, mudança de gestor, congelamento salarial, investimento em infraestrutura, crise financeira e crise tecnológica. Cada um tem ciclo, condição (mínimos e máximos dos indicadores), probabilidade, intervalo mínimo, efeitos e frases satíricas. No máximo um evento por empresa por ciclo. O evento é identificado por empresa, tipo e dia; aplicar de novo não faz nada. A frase sai do id, então não ocupa o save.
- **Influência do jogador**, só na empresa do contrato atual, lida de registros que já têm id:
  - deploys de release (`historico_producao`, por `tentativa_id`): limpa ou com bugs;
  - rollbacks;
  - incidentes (pelo id do evento), graves se tiveram pico P0 ou P1;
  - incidentes resolvidos;
  - fim de sprint e refatoração concluída, registrados por `Empresas.registrar` em `Trabalho` e `EventosDinamicos.concluir_card`.
  Cada chave é aplicada uma vez (`aplicados`). A soma por indicador dentro da janela de sprint fica limitada a ±3. O jogador influencia, mas não controla a empresa.
- **Integração com o Lote 4.** `Empresas.ajuste_peso` soma 2 ao peso dos eventos do PO quando o crescimento passa de 70, e 2 aos eventos de ambiente e integração quando a saúde cai a 30 ou a dívida passa de 75. Com a flag desligada, devolve 0.
- **Preparação para o Lote 6.** `Empresas.derivados` calcula orçamento, estabilidade, pressão de demandas e abertura para promoção. Nada usa esses valores ainda. Não há promoção, demissão nem troca de contrato automática. Layoff, reestruturação e mudança de gestor são narrativos e não mudam `s.emprego`.
- **Interface.** Aba "Empresa" no app Contratos, ao lado de "Meus contratos" e "Propostas", visível com a flag ligada e um contrato selecionado. Mostra nome, perfil, fase da economia, situação, os 6 indicadores com barra e cor, e os comunicados internos com rolagem. A tela só lê `Empresas.visao`; sem estado salvo, calcula os valores iniciais sem gravar nada.

## Alternativas

- Criar um cadastro próprio de empresas: descartado; duplicaria o Linkadão e os nomes dos contratos.
- Simular o passado inteiro ao ligar a flag no meio do jogo: descartado; a simulação começa na noite em que a flag está ligada.
- Atualizar ao abrir a tela: descartado pela regra do lote; a tela só lê.
- Guardar a frase de cada comunicado no save: descartado; a frase é derivada do id.
- Deriva sem alvo (crescimento livre da dívida): testada e descartada. Em 2 anos, 48 de 66 empresas chegavam à dívida máxima e a saúde média caía para 34.

## Consequências e compatibilidade

- O campo `empresas` é opcional, como `trabalho.entregas` e `trabalho.eventos_dinamicos`. O schema continua 17, sem migração. Save antigo carrega com o campo vazio. Desligar a flag preserva os dados e para a simulação.
- Tamanho no save: cerca de 80 KB depois de 2 anos (66 empresas).
- Custo: 730 noites em cerca de 0,3 s numa VM arm64.
- Contratos e propostas existentes continuam iguais. Continua existindo um contrato ativo por vez.

## Pendências

Aceite visual e funcional, aprovação dos valores de dinâmica e de eventos, decisão sobre ligar a flag, testes em Android e iOS e com toque físico. Promoções (Lote 6) e múltiplos contratos ficam fora deste lote.
