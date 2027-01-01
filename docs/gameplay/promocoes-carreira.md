# Promoções e carreira V1 (sublotes 6A, 6B e 6C)

Status: **CANDIDATO A ACEITE VISUAL/FUNCIONAL**. Flags `desempenho_v1` e `promocoes_v1` desligadas em `data/carreira/d20_v1.json`. Com as flags desligadas, o jogo mantém o comportamento anterior.

| Sublote | ADR | Código | Configuração |
|---|---|---|---|
| 6A Desempenho profissional | [0036](../decisions/v1/0036-desempenho-profissional.md) | `core/desempenho.gd` | `data/carreira/desempenho_v1.json` |
| 6B Avaliação e D20 de promoção | [0037](../decisions/v1/0037-d20-promocao.md) | `core/motor_d20.gd`, `core/promocoes.gd` | `data/carreira/promocoes_v1.json` |
| 6C Reunião, proposta e contrato | [0038](../decisions/v1/0038-promocao-proposta-contrato.md) | `core/promocoes.gd`, `Game.promocao`, `scenes/celular/app_empregos.gd`, `ui/videochamada_trabalho.gd` | `data/carreira/promocoes_v1.json` |

Para revisar numa sessão: `godot -- --desempenho-v1` ou `godot -- --promocoes-v1`. A segunda opção liga as duas flags.

## 6A — Desempenho profissional

### O que foi reaproveitado

- `Carreira` e `data/carreira/cargos_v1.json`: cargo do contrato, requisitos e compatibilidade técnica.
- Evolução (`Progressao`): habilidades técnicas.
- `QuadroSprint` e `Trabalho`: tentativas, entregas, bugs, prazos e meta da sprint.
- `Releases`: deploys e entregas anteriores.
- `EventosDinamicos`: decisões técnicas, colaboração e incidentes.
- `AgendaTrabalho`: participação na daily.
- `Empresas`: índices usados depois pelas promoções.

### Componentes

| Componente | Peso | Cálculo | Origem |
|---|---:|---|---|
| Qualidade técnica | 25% | Média ponderada das partes disponíveis: nota das tentativas (40), retrabalho por bugs sobre pontos (25), deploys menos incidentes (20) e decisões técnicas (15) | `Trabalho` ao responder tarefa, `Releases`, `EventosDinamicos` |
| Habilidades técnicas | 20% | Compatibilidade de `Carreira.avaliar` para o cargo atual ou pretendido | `Progressao` |
| Confiança do gestor | 20% | `trabalho.confianca` | `Trabalho` |
| Cumprimento das sprints | 15% | Sprints cumpridas (60) e entregas no prazo (40) nas últimas 6 sprints fechadas | Fechamento da sprint |
| Trabalho em equipe | 10% | Dailies (50), ajuda a colegas (30) e colaboração em eventos (20) | Daily, interrupção, justificativa, `EventosDinamicos` |
| Tempo de empresa | 10% | Dias de contrato sobre 180 | `emprego.inicio_dia` |

Partes sem dados ficam fora da média interna. Um componente sem nenhum dado vale 50. Faixas: 80 Excelente, 60 Bom, 40 Regular, abaixo disso Abaixo do esperado.

`Desempenho.avaliar(s, cargo_pretendido = "")` é somente leitura. O indicador não duplica recompensas nem penalidades.

### Hora extra

Hora extra não dá bônus nem penalidade direta. Tentativas, entregas, releases, confiança e habilidades contam do mesmo jeito dentro ou fora do horário. Uma entrega em hora extra feita até o prazo da feature conta como no prazo, e uma sprint concluída em hora extra conta como cumprida. Entregas depois do prazo e pendências continuam como prazo perdido.

### Persistência

`emprego.desempenho` é opcional. Na primeira criação, recupera tentativas da sprint atual e entregas das releases anteriores. Cada registro tem chave própria. Ao encerrar o contrato, `candidatura.desempenho_final` guarda a última nota.

### Interface

Aba Carreira em Contratos: cargo atual, salário, tempo de empresa, desempenho e última sprint. "Ver avaliação" abre a composição com rolagem. Sem `promocoes_v1`, não há botão de promoção.

### Integração futura com a Negociação Salarial

`NegociacaoSalarial.indicadores` continua usando `EventosDinamicos.reputacao_atual`. Trocar esse valor por `Desempenho.avaliar` é uma decisão posterior.

## 6B — Avaliação e D20 de promoção

### Política

```text
bonus_desempenho = floor(desempenho * 11 / 100)
resultado = d20 + bonus_desempenho
classe_dificuldade = 20
```

Faces 1 a 8: falha crítica. Face 20: sucesso crítico. Faces 9 a 19: sucesso se `resultado >= 20`. O desempenho usado é o calculado para o cargo pretendido.

| Desempenho | Bônus | Aprovação | Falha normal | Falha crítica |
|---:|---:|---:|---:|---:|
| 0 | 0 | 5% | 55% | 40% |
| 25 | 2 | 15% | 45% | 40% |
| 50 | 5 | 30% | 30% | 40% |
| 75 | 8 | 45% | 15% | 40% |
| 100 | 11 | 60% | 0% | 40% |

### Transições

`transicoes` em `promocoes_v1.json` começa igual a `evolucao` do catálogo e pode ser editada. A partir de Sênior há mais de um caminho, nas trilhas técnica e de liderança.

### Oportunidades

Cada cargo tem uma oportunidade por ciclo de 60 dias, estável pela semente, empresa e cargo. A chance depende do cargo, do tipo de empresa e do índice `abertura_promocao` de `Empresas`. Com `empresas_v1`, abertura ou orçamento abaixo de 20 restringe promoções.

### Requisitos obrigatórios

1. Habilidades exigidas pelo cargo pretendido.
2. Ausência de restrição da empresa.
3. Oportunidade aberta.
4. Tempo mínimo de empresa (0 por padrão).
5. Espaço para aumento dentro da faixa do novo cargo.

O jogador pode solicitar sem cumpri-los. Se for aprovado e houver bloqueio, o gestor explica o motivo e não há proposta.

## 6C — Reunião, proposta e contrato

1. Botão Promoção nos detalhes do contrato ativo ou na aba Carreira.
2. Seleção: cargo atual, salário, desempenho, tempo de empresa, próximos cargos, requisitos, oportunidade, chance estimada e disponibilidade.
3. Reunião na Videochamada V3 com três argumentos do histórico. Sair antes de responder não consome a solicitação.
4. `Game.promocao` grava o D20 em `s.d20.tentativas` e o resultado em `emprego.promocoes` antes da reação.
5. Aprovação elegível gera proposta com novo cargo, remuneração atual e proposta, percentual, vigência e responsabilidades.
6. Aceitar e recusar pedem confirmação. Negociar pode ser usado uma vez.
7. No aceite, o cargo muda e o salário fica pendente até o próximo ciclo de folha. `proposta.cargo_na_vigencia` adia também o cargo.

Notificações de convite, proposta, aceite, recusa e expiração chegam em Mensagens com o atalho "Abrir Carreira".

### Conflito com reajuste salarial

- `conflito_reajuste: "incorporar"`: a proposta parte do salário do reajuste pendente. No aceite, o reajuste anterior é marcado com `substituido_por` e substituído pelo da promoção.
- `"bloquear"`: impede nova avaliação enquanto houver reajuste pendente.
- Com proposta aberta, a negociação salarial fica indisponível.

### Histórico profissional

`emprego.promocoes.carreira` lista cada mudança. Ao encerrar o contrato, `candidatura.promocoes` preserva essa lista e `Carreira.contrato` mostra o último cargo do vínculo encerrado.

### Expediente

As novas responsabilidades são o texto do catálogo de cargos. **Sem `responsabilidades_v1`, as atividades próprias por cargo não mudam o expediente.** Com `expediente.manter_nivel_anterior`, `QuadroSprint.nivel_do_emprego` continua no nível anterior à primeira promoção. Com `responsabilidades_v1` ligada, o expediente passa a usar o cargo promovido ([Responsabilidades e equipe](responsabilidades-equipe.md)). 6F não foi implementado. Cargos avançados não foram liberados no feed.

## Proposta de balanceamento salarial

A faixa do novo cargo vem de `cargos_v1.json`, multiplicada pelo fator do tipo de empresa e convertida por `Catalogo.salario_da_vaga`.

- Posição na faixa: de 0% a 50% conforme o desempenho.
- Sucesso crítico: +20 pontos de posição.
- Índice de orçamento de `Empresas`: de −15 a +10 pontos. Não há orçamento monetário.
- Argumento: +5 se o componente correspondente está em 70 ou mais, −5 se está em 39 ou menos.
- Piso: 8% acima do salário atual, limitado ao teto da faixa.
- Arredondamento de R$ 100.

Exemplo para Paraíba, sem multiplicador de empresa, partindo do meio da faixa atual:

| Transição | Atual | Desempenho 50 | Desempenho 80 | Crítico com 80 |
|---|---:|---:|---:|---:|
| Júnior → Pleno | R$ 3.550 | R$ 6.400 (+80,3%) | R$ 6.700 (+88,7%) | R$ 7.000 (+97,2%) |
| Pleno → Sênior | R$ 6.850 | R$ 10.500 (+53,3%) | R$ 10.900 (+59,1%) | R$ 11.500 (+67,9%) |
| Sênior → Especialista | R$ 11.200 | R$ 13.500 (+20,5%) | R$ 14.000 (+25%) | R$ 14.700 (+31,3%) |
| Sênior → Tech Lead | R$ 11.200 | R$ 13.900 (+24,1%) | R$ 14.400 (+28,6%) | R$ 15.100 (+34,8%) |
| Especialista → Arquiteto | R$ 14.350 | R$ 16.300 (+13,6%) | R$ 16.800 (+17,1%) | R$ 17.500 (+22%) |
| Tech Lead → Engineering Manager | R$ 14.750 | R$ 15.900 (+7,8%) | R$ 16.100 (+9,2%) | R$ 16.800 (+13,9%) |
| Engineering Manager → CTO | R$ 16.450 | R$ 22.400 (+36,2%) | R$ 23.200 (+41%) | R$ 24.400 (+48,3%) |

Os saltos de Júnior para Pleno e de Pleno para Sênior vêm do intervalo entre as faixas do catálogo. Transições laterais ou descendentes do catálogo, como CTO para Arquiteto, ficam bloqueadas por `requisitos.exigir_aumento`.

## Decisões pendentes

| Decisão | Valor atual | Chave |
|---|---|---|
| Cooldown | 30 dias corridos | `cooldown_dias` |
| Confiança na falha crítica | 0 aplicado; proposta de −2 | `confianca_falha_critica`, `confianca_falha_critica_proposta` |
| Regra salarial | Posição na faixa do novo cargo | `salario`, `argumento` |
| Negociação da proposta | Uma tentativa; melhora 15 pontos de posição com desempenho 70 (55 no crítico) e orçamento 35 ou mais | `negociacao` |
| Avaliação espontânea | A cada 45 dias, 50% de chance, desempenho 65 ou mais, convite de 3 dias | `espontanea` |
| Oportunidades | Ciclo de 60 dias e chances por cargo | `oportunidades` |
| Prazo da proposta | 5 dias | `proposta.prazo_dias` |
| Conflito com reajuste | Incorporar | `conflito_reajuste` |
| Pesos do desempenho | 25/20/20/15/10/10 | `desempenho_v1.json` |
