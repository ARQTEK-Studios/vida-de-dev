# Lote 2 — Motor de Probabilidades D20: proposta arquitetural

2026-12-27. **Proposta histórica, substituída pela implementação.** Ver [D20 V1](../gameplay/d20-v1.md) e [ADR 0029](../decisions/v1/0029-motor-d20.md). O texto abaixo registra a proposta anterior; a fórmula aprovada é `floor(habilidade / 10)`.

## Objetivo

Criar uma regra única e testável para resolver ações incertas de trabalho, deploys, incidentes e, futuramente, decisões de liderança. A elegibilidade das vagas continua determinística: o D20 não libera candidatura sem as habilidades exigidas. Testes técnicos e entrevistas mantêm suas regras atuais.

## Componentes

| Componente | Responsabilidade |
|---|---|
| `data/carreira/d20_v1.json` | Dificuldades, limites dos modificadores, resultados e textos. |
| `core/motor_d20.gd` | Funções estáticas puras. Recebe o estado e a descrição da ação; calcula a prévia e resolve a rolagem. |
| `core/conhecimento_tecnico.gd` | Leitura central das cinco habilidades da Evolução por especialidade, sem converter `s.stacks`. |
| Chamadores | `Trabalho`, e futuramente sprint, deploy e incidentes, aplicam as consequências do resultado. |
| Interface | Mostra a chance antes da ação, o dado, os modificadores e o resultado. Animação respeita `Settings.reduzir_movimento` e tem pose parada. |

## Resolução proposta

```text
total = d20 + modificador técnico + modificadores de contexto
sucesso = total >= dificuldade
```

- `d20`: inteiro uniforme de 1 a 20.
- Modificador técnico: `floor((habilidade - 1) / 10)`, de 0 a 9.
- Especialidade combinada: média ponderada das habilidades principais e complementares. Proposta: 70% para as principais, divididos igualmente entre elas, e 30% para as complementares. Sem complementares, 100% para as principais.
- Contexto: energia abaixo de 30 dá −2; estresse igual ou acima de 80 dá −2. Limitar a soma dos modificadores de contexto entre −3 e +3.
- Dificuldades sugeridas: fácil 8, normal 12, difícil 16, muito difícil 20.
- Resultado natural 1: falha crítica. Resultado natural 20: sucesso crítico. Os demais resultados seguem o total.
- Sucesso com margem de até 2 pode ser parcial, se essa regra for aprovada.

A prévia deve enumerar os 20 resultados possíveis, considerando críticos e parciais, para mostrar a probabilidade exata.

Exemplo: Back-end 30 dá modificador +2. Sem outros modificadores, dificuldade 12 exige dado 10 ou mais: 11 resultados em 20, ou 55%.

## Persistência e determinismo

- Guardar no save um contador de rolagens e os resultados das ações já resolvidas, com identificador estável: `contrato_id + ação + tentativa`.
- Derivar cada rolagem de `s.semente` e do identificador da ação, sem alterar o gerador de vagas.
- Reabrir a tela, carregar o save ou repetir o toque devolve o mesmo resultado e não aplica a consequência novamente.
- Guardar no registro: dado, modificadores, dificuldade, resultado e versão das regras.
- Adicionar os campos em `to_dict`, `from_dict` e `migrar`, com novo schema. Saves anteriores começam sem histórico de D20.
- Limitar o histórico, mantendo os identificadores necessários para impedir repetição.

## Integração progressiva

1. Implementar o motor e os testes com feature flag desligada.
2. Integrar a uma ação de trabalho como piloto, sem alterar XP ou pagamento duas vezes.
3. Usar o motor nos lotes 3 e 4 para deploys e incidentes.
4. Manter as escolhas dos desafios atuais como decisão do jogador. A recomendação inicial é usar o D20 somente em ações novas de risco, preservando os desafios de múltipla escolha.

## Testes previstos

- Enumeração das 20 faces para cada dificuldade e verificação das probabilidades.
- Limites dos atributos 1 e 100, especialidades combinadas e modificadores de contexto.
- Críticos, sucesso parcial e falha.
- Repetição da mesma ação após salvar e carregar.
- Independência entre contratos.
- Ausência de alteração em `s.stacks` e na elegibilidade.
- Interface com movimento normal e reduzido.

## Decisões necessárias

Aprovar a fórmula, os pesos das especialidades combinadas, os modificadores de contexto, as regras de críticos, a primeira ação integrada e a migração do save.
