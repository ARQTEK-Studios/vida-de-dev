# Carreira V1 — cargos e compatibilidade técnica

Lote 1 de Carreira e Produção V1, em 2026-12-27. **Regras funcionais aprovadas pelo proprietário em 2026-12-27, com as correções finais desta página. Aceite visual pendente.** Decisões no [ADR 0028](../decisions/v1/0028-carreira-v1-cargos-e-elegibilidade.md) e no [ADR 0013](../decisions/0013-linkadao-v1.md).

## Como funciona

- `data/carreira/cargos_v1.json`: dez cargos, nove especialidades, responsabilidades, requisitos, salários, processos seletivos e feature flags.
- `data/carreira/conteudo_cargos_v1.json`: testes, entrevistas, atividades e desafios dos sete cargos novos.
- `core/catalogo_cargos.gd`: lê o catálogo, resolve os requisitos e informa se um cargo está disponível.
- `core/carreira.gd`: compara os requisitos com `Progressao.valor(s, id)` e lê a senioridade de cada contrato. Não grava nada.
- `core/linkadao.gd`: inclui a comparação em `Linkadao.oportunidade`.
- `ui/linkadao/requisitos_carreira_v4.gd`: compatibilidade técnica com o valor atual e o exigido de cada uma das cinco habilidades, no detalhe do Linkadão logo após o resumo da vaga (e do motivo de bloqueio, quando houver). As responsabilidades vêm em seguida. Limitação conhecida (844×390): em cargo indisponível (flag desligada), o aviso de bloqueio deixa a lista de habilidades abaixo da dobra; título e compatibilidade continuam visíveis.

## Compatibilidade técnica (revisão 2026-12-27)

O bloqueio por habilidades foi revogado. Qualquer vaga disponível aceita candidatura, seja qual for o nível geral ou os pontos nas habilidades. Só barram: candidatura duplicada, espera de 30 dias, vaga encerrada e cargo desligado por feature flag.

- `Carreira.avaliar` compara as cinco habilidades da Evolução (`GameState.progressao`) com os requisitos e calcula a compatibilidade: soma de max(0, min(atual, exigido) − 1) ÷ soma de max(0, exigido − 1). Se nenhum requisito passa de 1, o resultado é 100%. O percentual é arredondado para baixo e fica em no máximo 99% enquanto faltar algum requisito.
- A faixa (normal, moderada, alta, muito alta) é registrada na candidatura no envio e endurece o processo: menos tempo e menos ajudas no teste, nota mínima maior (teto 100%) e mais nervosismo na entrevista. Tabela no [ADR 0028](../decisions/v1/0028-carreira-v1-cargos-e-elegibilidade.md).
- O teste ainda elimina por desempenho. A avaliação final, depois da entrevista, exige impressão mínima e todas as habilidades exigidas, relidas da Evolução. Sem elas não há proposta.
- Reprovações recebem uma frase de `data/carreira/reprovacoes_v1.json` pelo motivo real.
- O detalhe da vaga mostra o percentual, um comentário, a dificuldade estimada e cada habilidade com valor atual e exigido.
- Candidaturas enviadas antes da revisão seguem a regra anterior. Contratos não mudam.

## Requisitos propostos

O balanceamento continua **proposto** (`balanceamento: "proposto"`). A matriz abaixo deve ser aprovada antes de consolidar os números. A compatibilidade técnica e a avaliação final já usam estes valores.

As únicas habilidades técnicas são Front-end, Back-end, DevOps, IA e QA. Não foram criados atributos. Valores inteiros de 1 a 100. Custo = soma de (requisito − 1), porque todo atributo começa em 1.

Back-end usa a referência da especificação, exceto Principal Engineer e Engineering Manager, que são propostas. Front-end, DevOps, IA e QA trocam os valores da especialidade principal com Back-end.

| Especialidade | Principal | Complementares | Distribuição proposta do custo |
|---|---|---|---|
| Mobile | Front-end | Back-end e QA | 60% Front-end, 20% Back-end, 20% QA |
| Full Stack | Front-end e Back-end | DevOps e QA | 40% Front-end, 40% Back-end, 10% DevOps, 10% QA |
| Ciência de Dados | IA | Back-end e QA | 60% IA, 20% Back-end, 20% QA |
| Engenharia de Dados | Back-end | DevOps e IA | 60% Back-end, 20% DevOps, 20% IA |

O arredondamento preserva o mesmo custo total de cada cargo em todas as especialidades. A vaga salva continua com `stack: "dados"`; `CatalogoCargos.especialidade_da_vaga` usa o título para identificar Engenharia de Dados. Ciência de Dados, Analista de BI e vagas genéricas de Dados usam Ciência de Dados.


### Front-end

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 5 | 1 | 1 | 1 | 1 | 4 |
| Desenvolvedor Pleno | 15 | 2 | 3 | 1 | 3 | 19 |
| Desenvolvedor Sênior | 30 | 3 | 8 | 1 | 5 | 42 |
| Especialista | 65 | 3 | 10 | 1 | 5 | 79 |
| Tech Lead | 35 | 8 | 12 | 2 | 10 | 62 |
| Arquiteto de Software | 40 | 12 | 25 | 3 | 12 | 87 |
| Principal Engineer | 50 | 15 | 28 | 5 | 15 | 108 |
| Engineering Manager | 30 | 10 | 15 | 5 | 12 | 67 |
| CTO | 25 | 15 | 25 | 10 | 15 | 85 |

### Back-end

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 1 | 5 | 1 | 1 | 1 | 4 |
| Desenvolvedor Pleno | 2 | 15 | 3 | 1 | 3 | 19 |
| Desenvolvedor Sênior | 3 | 30 | 8 | 1 | 5 | 42 |
| Especialista | 3 | 65 | 10 | 1 | 5 | 79 |
| Tech Lead | 8 | 35 | 12 | 2 | 10 | 62 |
| Arquiteto de Software | 12 | 40 | 25 | 3 | 12 | 87 |
| Principal Engineer | 15 | 50 | 28 | 5 | 15 | 108 |
| Engineering Manager | 10 | 30 | 15 | 5 | 12 | 67 |
| CTO | 15 | 25 | 25 | 10 | 15 | 85 |

### DevOps

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 1 | 1 | 5 | 1 | 1 | 4 |
| Desenvolvedor Pleno | 2 | 3 | 15 | 1 | 3 | 19 |
| Desenvolvedor Sênior | 3 | 8 | 30 | 1 | 5 | 42 |
| Especialista | 3 | 10 | 65 | 1 | 5 | 79 |
| Tech Lead | 8 | 12 | 35 | 2 | 10 | 62 |
| Arquiteto de Software | 12 | 25 | 40 | 3 | 12 | 87 |
| Principal Engineer | 15 | 28 | 50 | 5 | 15 | 108 |
| Engineering Manager | 10 | 15 | 30 | 5 | 12 | 67 |
| CTO | 15 | 25 | 25 | 10 | 15 | 85 |

### IA

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 1 | 1 | 1 | 5 | 1 | 4 |
| Desenvolvedor Pleno | 2 | 1 | 3 | 15 | 3 | 19 |
| Desenvolvedor Sênior | 3 | 1 | 8 | 30 | 5 | 42 |
| Especialista | 3 | 1 | 10 | 65 | 5 | 79 |
| Tech Lead | 8 | 2 | 12 | 35 | 10 | 62 |
| Arquiteto de Software | 12 | 3 | 25 | 40 | 12 | 87 |
| Principal Engineer | 15 | 5 | 28 | 50 | 15 | 108 |
| Engineering Manager | 10 | 5 | 15 | 30 | 12 | 67 |
| CTO | 15 | 10 | 25 | 25 | 15 | 85 |

### QA

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 1 | 1 | 1 | 1 | 5 | 4 |
| Desenvolvedor Pleno | 2 | 3 | 3 | 1 | 15 | 19 |
| Desenvolvedor Sênior | 3 | 5 | 8 | 1 | 30 | 42 |
| Especialista | 3 | 5 | 10 | 1 | 65 | 79 |
| Tech Lead | 8 | 10 | 12 | 2 | 35 | 62 |
| Arquiteto de Software | 12 | 12 | 25 | 3 | 40 | 87 |
| Principal Engineer | 15 | 15 | 28 | 5 | 50 | 108 |
| Engineering Manager | 10 | 12 | 15 | 5 | 30 | 67 |
| CTO | 15 | 15 | 25 | 10 | 25 | 85 |

### Full Stack

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 3 | 3 | 1 | 1 | 1 | 4 |
| Desenvolvedor Pleno | 9 | 8 | 3 | 1 | 3 | 19 |
| Desenvolvedor Sênior | 18 | 18 | 5 | 1 | 5 | 42 |
| Especialista | 33 | 32 | 9 | 1 | 9 | 79 |
| Tech Lead | 26 | 26 | 7 | 1 | 7 | 62 |
| Arquiteto de Software | 36 | 36 | 10 | 1 | 9 | 87 |
| Principal Engineer | 44 | 44 | 12 | 1 | 12 | 108 |
| Engineering Manager | 28 | 28 | 8 | 1 | 7 | 67 |
| CTO | 35 | 35 | 10 | 1 | 9 | 85 |

### Mobile

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 3 | 2 | 1 | 1 | 2 | 4 |
| Desenvolvedor Pleno | 12 | 5 | 1 | 1 | 5 | 19 |
| Desenvolvedor Sênior | 26 | 10 | 1 | 1 | 9 | 42 |
| Especialista | 48 | 17 | 1 | 1 | 17 | 79 |
| Tech Lead | 38 | 14 | 1 | 1 | 13 | 62 |
| Arquiteto de Software | 53 | 19 | 1 | 1 | 18 | 87 |
| Principal Engineer | 66 | 23 | 1 | 1 | 22 | 108 |
| Engineering Manager | 41 | 15 | 1 | 1 | 14 | 67 |
| CTO | 52 | 18 | 1 | 1 | 18 | 85 |

### Ciência de Dados

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 1 | 2 | 1 | 3 | 2 | 4 |
| Desenvolvedor Pleno | 1 | 5 | 1 | 12 | 5 | 19 |
| Desenvolvedor Sênior | 1 | 10 | 1 | 26 | 9 | 42 |
| Especialista | 1 | 17 | 1 | 48 | 17 | 79 |
| Tech Lead | 1 | 14 | 1 | 38 | 13 | 62 |
| Arquiteto de Software | 1 | 19 | 1 | 53 | 18 | 87 |
| Principal Engineer | 1 | 23 | 1 | 66 | 22 | 108 |
| Engineering Manager | 1 | 15 | 1 | 41 | 14 | 67 |
| CTO | 1 | 18 | 1 | 52 | 18 | 85 |

### Engenharia de Dados

| Cargo | Front-end | Back-end | DevOps | IA | QA | Custo |
|---|---:|---:|---:|---:|---:|---:|
| Estagiário | 1 | 1 | 1 | 1 | 1 | 0 |
| Desenvolvedor Júnior | 1 | 3 | 2 | 2 | 1 | 4 |
| Desenvolvedor Pleno | 1 | 12 | 5 | 5 | 1 | 19 |
| Desenvolvedor Sênior | 1 | 26 | 10 | 9 | 1 | 42 |
| Especialista | 1 | 48 | 17 | 17 | 1 | 79 |
| Tech Lead | 1 | 38 | 14 | 13 | 1 | 62 |
| Arquiteto de Software | 1 | 53 | 19 | 18 | 1 | 87 |
| Principal Engineer | 1 | 66 | 23 | 22 | 1 | 108 |
| Engineering Manager | 1 | 41 | 15 | 14 | 1 | 67 |
| CTO | 1 | 52 | 18 | 18 | 1 | 85 |

## Demonstração de alcance

Em `core/progressao.gd`, os oito atributos começam em 1. Cada ponto aumenta um atributo em 1, até 100, e não pode ser retirado. Pontos técnicos só aumentam habilidades técnicas; pontos livres aumentam qualquer um dos oito atributos. Cada nível ganho depois do início dá 1 ponto técnico e 1 ponto livre. Os pontos iniciais da origem são livres e precisam ser todos distribuídos antes de começar a carreira e ganhar XP.

Para uma origem com nível inicial `L0` e `P0` pontos livres iniciais, no nível `L`:

```text
técnicos(L) = L − L0
livres(L)   = P0 + (L − L0)
total(L)    = P0 + 2 × (L − L0)
custo(R)    = Σ (R[h] − 1), para as cinco habilidades técnicas
```

| Origem | Nível inicial | Livres iniciais | Técnicos até 100 | Livres até 100 | Total até 100 |
|---|---:|---:|---:|---:|---:|
| Faculdade | 5 | 10 | 95 | 105 | 200 |
| Bootcamp | 2 | 4 | 98 | 102 | 200 |
| Autodidata | 1 | 4 | 99 | 103 | 202 |

**Construção:** distribuir os pontos iniciais nas habilidades exigidas. Se sobrarem pontos iniciais, colocá-los em qualquer atributo, porque é obrigatório gastar todos. Depois, a cada nível, usar primeiro os pontos técnicos e então os livres para completar as habilidades que faltam. Nenhum requisito passa de 100, e os dois tipos de ponto podem ser usados em habilidades técnicas. Portanto, qualquer cargo com `custo(R) ≤ total(L)` é alcançável no nível `L`. Como cada requisito precisa de exatamente `R[h] − 1` pontos, essa condição também é necessária.

O maior custo da matriz é o de Principal Engineer: 15/50/28/5/15 em Back-end, ou seja, 14 + 49 + 27 + 4 + 14 = **108**. Isso é menor que 200, o menor orçamento até o nível 100. Logo, as 90 combinações de cargo e especialidade são alcançáveis nas três origens, consideradas uma de cada vez.

O menor nível é `L0` quando `custo ≤ P0`; caso contrário, `L0 + ceil((custo − P0) / 2)`.

| Cargo | Custo | Faculdade | Bootcamp | Autodidata |
|---|---:|---:|---:|---:|
| Estagiário | 0 | 5 | 2 | 1 |
| Desenvolvedor Júnior | 4 | 5 | 2 | 1 |
| Desenvolvedor Pleno | 19 | 10 | 10 | 9 |
| Desenvolvedor Sênior | 42 | 21 | 21 | 20 |
| Especialista | 79 | 40 | 40 | 39 |
| Tech Lead | 62 | 31 | 31 | 30 |
| Arquiteto de Software | 87 | 44 | 44 | 43 |
| Principal Engineer | 108 | 54 | 54 | 53 |
| Engineering Manager | 67 | 34 | 34 | 33 |
| CTO | 85 | 43 | 43 | 42 |

Esses níveis indicam apenas quando há pontos suficientes. Eles não bloqueiam a candidatura.

`tests/test_carreira_cargos.gd` executa essa construção com as funções reais de `Progressao` nas 270 combinações (3 origens × 10 cargos × 9 especialidades) e confere a elegibilidade e o menor nível.

Limites da demonstração:

- Cada cargo é considerado isoladamente. Pontos são permanentes; investir em atributos pessoais ou em outras especialidades reduz os pontos restantes. Maximizar as cinco habilidades técnicas custaria 5 × 99 = 495 pontos, mais do que qualquer origem recebe.
- Saves anteriores ao schema 15 foram migrados sem os pontos iniciais da origem (`Progressao.migrado`). Eles recebem somente os pontos dos níveis ganhos depois. Até o nível 100, têm no máximo 190 pontos (Faculdade), 196 (Bootcamp) ou 198 (Autodidata), ainda acima de 108. Um personagem que já esteja no nível 100 sem as habilidades não ganha novos pontos.
- Ajustes futuros por empresa precisam de uma nova verificação de alcance.


## Ajustes por empresa

`empresas` começa vazio: nenhuma empresa altera requisitos hoje. Para configurar, use o id da empresa do catálogo do Linkadão:

```json
"empresas": {
  "id_da_empresa": {
    "pleno": {
      "*": {"qa": 6},
      "back": {"back": 20}
    }
  }
}
```

A ordem é: especialidade, ajuste da empresa para todas as especialidades (`*`), ajuste da empresa para aquela especialidade. Cada ajuste muda só as habilidades informadas. Valores fora de 1–100, fracionários ou habilidades desconhecidas invalidam a comparação.

## Senioridade por contrato

`Carreira.contratos(s)` devolve o contrato atual e os anteriores (candidaturas `contratada`, `encerrada` e `demitido`). Lê, nesta ordem: `s.emprego.nivel`, o `nivel` da candidatura que originou aquele contrato e, em vínculos muito antigos, o título. Sem informação, devolve vazio. `ContratosV2.contratos` expõe o resultado em `cargo_id`. Nada é regravado no save por essa leitura.

Continua existindo um vínculo ativo por vez. O diagnóstico e a proposta para vários empregos simultâneos estão em [múltiplos contratos](../architecture/multiple-contracts-proposal.md). Quando houver promoções no lote 6, será preciso gravar o novo cargo no próprio contrato, com a migração correspondente.


## Cargos, salários e processo seletivo

O salário é um multiplicador do salário de referência de pleno do lugar, ajustado pelo tipo de empresa (0,75 a 1,35) e arredondado. A coluna de exemplo usa a Paraíba, cuja referência é R$ 7.000, antes do ajuste da empresa. Os salários e parâmetros dos sete cargos novos são propostos.

| Cargo | Multiplicador | Exemplo na Paraíba | Teste | Impressão mínima na entrevista | Feed padrão |
|---|---|---|---|---:|---|
| Estagiário | 0,25–0,38 | R$ 1.750–R$ 2.660 | 4 perguntas, 50% | 55 | Desligado (`cargo_estagiario`) |
| Desenvolvedor Júnior | 0,40–0,62 | R$ 2.800–R$ 4.340 | 5 perguntas, 60% | 55 | Disponível |
| Desenvolvedor Pleno | 0,85–1,10 | R$ 5.950–R$ 7.700 | 8 perguntas, 75% | 65 | Disponível |
| Desenvolvedor Sênior | 1,40–1,80 | R$ 9.800–R$ 12.600 | 10 perguntas, 90% | 75 | Disponível |
| Especialista | 1,80–2,30 | R$ 12.600–R$ 16.100 | 5 perguntas, 80% | 75 | Desligado (`cargo_especialista`) |
| Tech Lead | 1,85–2,35 | R$ 12.950–R$ 16.450 | 5 perguntas, 80% | 75 | Desligado (`cargo_tech_lead`) |
| Arquiteto de Software | 2,20–2,70 | R$ 15.400–R$ 18.900 | 5 perguntas, 80% | 78 | Desligado (`cargo_arquiteto`) |
| Principal Engineer | 2,50–3,00 | R$ 17.500–R$ 21.000 | 5 perguntas, 80% | 78 | Desligado (`cargo_principal_engineer`) |
| Engineering Manager | 2,10–2,60 | R$ 14.700–R$ 18.200 | 5 perguntas, 80% | 78 | Desligado (`cargo_engineering_manager`) |
| CTO | 3,00–3,80 | R$ 21.000–R$ 26.600 | 5 perguntas, 80% | 80 | Desligado (`cargo_cto`) |

| Cargo | Responsabilidades | Processo seletivo | Atividades próprias | Possibilidades de evolução |
|---|---|---|---|---|
| Estagiário | Acompanhar o time, implementar funcionalidades simples, escrever testes e corrigir defeitos com supervisão. | Candidatura → Teste de fundamentos e aprendizado → Entrevista com supervisão → Proposta | Reproduzir um defeito com orientação; Documentar o que aprendeu; Revisar entrega com a supervisão; Executar roteiro de testes | Desenvolvedor Júnior |
| Desenvolvedor Júnior | Implementar funcionalidades, depurar, escrever testes, integrar sistemas e corrigir defeitos. | Candidatura → Teste técnico → Entrevista → Proposta | Atividades existentes por especialidade e senioridade | Desenvolvedor Pleno |
| Desenvolvedor Pleno | Implementar funcionalidades, depurar, escrever testes, integrar sistemas e corrigir defeitos. | Candidatura → Teste técnico → Entrevista → Proposta | Atividades existentes por especialidade e senioridade | Desenvolvedor Sênior |
| Desenvolvedor Sênior | Implementar funcionalidades, depurar, escrever testes, integrar sistemas e corrigir defeitos. | Candidatura → Teste técnico → Entrevista → Proposta | Atividades existentes por especialidade e senioridade | Especialista, Tech Lead, Arquiteto de Software |
| Especialista | Resolver problemas de alta complexidade, melhorar desempenho e segurança e investigar falhas. | Candidatura → Teste de diagnóstico e segurança → Entrevista técnica aprofundada → Proposta | Analisar perfil de execução; Investigar causa de falha; Reproduzir condição de corrida; Validar correção sob carga | Arquiteto de Software, Principal Engineer, Tech Lead |
| Tech Lead | Distribuir atividades conforme a competência do time, revisar código, gerenciar riscos, aprovar deploys e negociar com o PO. | Candidatura → Teste de decisões técnicas e revisão → Entrevista de liderança técnica → Proposta | Distribuir atividades do time; Revisar proposta técnica; Negociar escopo da sprint; Avaliar liberação de deploy | Arquiteto de Software, Principal Engineer, Engineering Manager |
| Arquiteto de Software | Desenhar sistemas, escolher tecnologias e integrações e cuidar de escalabilidade, resiliência, custos de infraestrutura e dívida técnica. | Candidatura → Teste de arquitetura e integrações → Entrevista de desenho de sistemas → Proposta | Registrar decisão de arquitetura; Avaliar limites entre serviços; Dimensionar capacidade; Planejar redução de dívida técnica | Principal Engineer, CTO |
| Principal Engineer | Definir a direção técnica de sistemas, escolher tecnologias e integrações e cuidar de escalabilidade, resiliência, custos e dívida técnica. | Candidatura → Teste de estratégia técnica → Entrevista de influência entre times → Proposta | Definir padrão técnico compartilhado; Alinhar direção entre times; Avaliar risco sistêmico; Orientar mentoria técnica | CTO, Arquiteto de Software |
| Engineering Manager | Gerir e contratar pessoas, cuidar do orçamento e dos investimentos e priorizar o trabalho do time. | Candidatura → Teste de gestão e planejamento → Entrevista de gestão de pessoas → Proposta | Preparar conversa individual; Revisar plano de desenvolvimento; Planejar capacidade do time; Estruturar processo de contratação | CTO |
| CTO | Gerir a área de tecnologia, definir contratações, orçamento, investimentos, prioridades e decisões estratégicas. | Candidatura → Teste de estratégia e governança → Entrevista executiva → Proposta | Avaliar investimento tecnológico; Definir prioridade estratégica; Revisar risco institucional; Planejar estrutura da área | Arquiteto de Software, Principal Engineer, Engineering Manager |

Cada cargo novo tem, em `data/carreira/conteudo_cargos_v1.json`, perguntas de teste, quatro árvores de entrevista, três desafios de trabalho, três temas de sprint e quatro atividades. O conteúdo é específico do cargo e compartilhado entre as especialidades desse cargo. As possibilidades de evolução são informativas: o jogador se candidata a outra vaga. Promoções internas pertencem ao lote 6.

### Liberação progressiva

As sete flags em `feature_flags` começam `false`. Para liberar um cargo, mudar sua flag para `true`. `CatalogoCargos.disponivel` também exige salário, processo seletivo, testes, entrevistas e trabalho completos. Sem isso, o cargo não entra no feed e novas candidaturas são recusadas.

Com alguma flag ligada, a última vaga inicial e a última vaga de cada dia são de um cargo novo liberado. Se o feed estiver cheio e não tiver nenhum cargo novo liberado, o gerador substitui uma vaga sem candidatura. Desligar a flag impede novas candidaturas àquele cargo; candidaturas e contratos existentes continuam.

Os cargos novos usam os tipos de contrato das empresas existentes. O Estagiário ainda não tem um contrato de estágio separado.

## Stacks antigas

A Evolução é a fonte oficial de conhecimento técnico. O inventário de consumidores e a substituição progressiva estão em [transição das stacks antigas](legacy-stacks-transition.md). Nenhum valor de `s.stacks` foi convertido.

## Divergências com decisões anteriores

| Especificação Carreira e Produção V1 | Situação anterior | Tratamento no lote 1 |
|---|---|---|
| Bloquear candidatura sem as habilidades | ADR 0013 e 0017: candidatura sem requisitos de habilidade | Bloqueio revogado em 2026-12-27: candidatura livre, compatibilidade define a dificuldade e a avaliação final exige os requisitos |
| Dez cargos disponíveis | Só júnior, pleno e sênior tinham teste, entrevista, salário e sprint | Sete cargos novos implementados e desligados por feature flags |
| Mobile e Dados usando as cinco habilidades | ADR 0015: não converter Mobile em Front-end nem Dados em IA | Equivalências aprovadas para elegibilidade; valores antigos preservados |
| Várias empresas com senioridades diferentes | Um vínculo por vez (ADR 0017) | Proposta de migração aguardando aprovação |
| Requisitos para dez cargos | A tabela fornecida tem oito cargos | Principal Engineer e Engineering Manager recebem valores propostos |
| Detalhe da vaga com habilidades atuais e indicadores individuais de compatibilidade | Resumo só com o exigido (pedido anterior) | Revisão 2026-12-27: percentual, dificuldade, atual e exigido por habilidade |
| Novos layouts com aceite visual antes da integração definitiva | O projeto integra telas como candidatas para permitir a avaliação | Detalhe integrado como candidato; aceite pendente |

## Pendências

- Aceite funcional e visual do proprietário e teste em Android e iOS.
- Aprovação do balanceamento e liberação gradual dos cargos novos.
- O feed ainda gera vagas de front, back, mobile, devops e dados. Gerar vagas exclusivas de IA, QA e Full Stack exige conteúdo próprio de teste, entrevista e trabalho.
- Múltiplos contratos, transição das stacks antigas e o [motor D20 do lote 2](../architecture/d20-proposal.md) são propostas.

## Testes

`tests/test_carreira.gd`, `tests/test_carreira_cargos.gd` e `tests/verificar_carreira.gd`. `tests/apoio_carreira.gd` prepara personagens elegíveis nos testes de recrutamento. Resultados em [testes](../technical/testing.md).

## Carreira e Produção V1, lote 3 (2026-12-27)

O [ciclo de releases, deploy, rollback e sustentação](entregas-v1.md) está implementado e é candidato a aceite. A flag `entregas_v1` vem ligada.

## Carreira e Produção V1, lote 4 (2026-12-27)

Os [eventos dinâmicos e incidentes](eventos-v1.md) estão implementados e são candidatos a aceite. A flag `eventos_v1` vem ligada. Os indicadores ficam registrados para os lotes seguintes, que não foram iniciados.

## Promoções (ADR 0036–0038)

Com `promocoes_v1`, o cargo do contrato ativo pode mudar por promoção aceita. Cargos avançados continuam fora do feed. Ver [Promoções e carreira](promocoes-carreira.md).
