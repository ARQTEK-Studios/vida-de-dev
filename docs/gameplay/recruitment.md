# Processo seletivo

Implementado em `core/processo_seletivo.gd` e no app Linkadão (`app_vagas.gd`).

## Linkadão V1 (candidato a aceite visual)

O app tem duas abas (Vagas e Candidaturas), busca por cargo, empresa, stack ou setor, e seis filtros: região (mercado da empresa), senioridade, tecnologia, modalidade, contratação e faixa salarial. A faixa salarial é relativa ao salário de pleno do lugar do jogador: até 70%, de 70% a 120%, acima de 120% e "a combinar". Os filtros só oferecem valores que existem no feed.

O cartão mostra logo, cargo, empresa, senioridade, stack, contratação, local, região, salário e estado. Enquanto a candidatura está na etapa `enviada`, o cartão (no lugar da data) e o resumo do detalhe mostram "Em análise · enviada hoje", "há 1 dia" ou "há N dias"; uma candidatura ignorada aparece igual a uma normal. O detalhe da vaga mostra a frase satírica da empresa, remuneração, modalidade, jornada, requisito, teste técnico, habilidades técnicas exigidas (logo após o resumo), vantagens (empresa e benefício da vaga), desvantagens (empresa e "Na prática") e cultura. O botão do detalhe segue o `ProcessoSeletivo`: candidatar, fazer teste, entrar na chamada, ver proposta ou só informar.

As empresas vêm de `data/linkadao/empresas_v1.json`, sempre da região do jogador. O setor escolhe o tipo de empresa e os perfis escolhem a stack. Ver o [ADR 0013](../decisions/0013-linkadao-v1.md).

O feed nasce com 6 vagas no dia 1. Nos dias seguintes entram de 1 a 3 vagas, e mais uma quando o lugar tem índice de vagas 70 ou mais. O teto é 12 abertas. A vaga dura de 5 a 12 dias. Vaga com processo ativo não some. A semente do save torna o feed determinístico. Tipos de empresa: startup, banco, consultoria, bigtech, agencia, agro. Eles mudam contrato, salário, tempo de resposta e ghosting. O selo "Contratação urgente" responde mais rápido. "Somos uma família" aumenta o ghosting.

Candidatura congela as condições. A empresa responde num intervalo próprio. Ghosting vira "sem resposta" após 10 dias, e a vaga pode ser tentada de novo na hora.

Teste: júnior 5 perguntas e 60%, pleno 8 e 75%, sênior 10 e 90% (nota mínima base). A dificuldade da candidatura soma `nota_extra` à nota mínima (`nota_minima_da`, ADR 0028): moderada +5, alta +10, muito alta +15, teto 100. O prazo acaba às 23:00 do terceiro dia. Reprovar ou perder o prazo bloqueia a mesma vaga por 30 dias. Energia abaixo de 30 reduz o tempo. Stack aumenta o tempo em 3 segundos por ponto, a partir de 25 segundos.

Aprovado: convite às 8h do dia seguinte. A entrevista em si está em [interviews.md](interviews.md).

Há 69 perguntas de teste em `data/perguntas.json`, geradas por `tools/gerar_perguntas.py`. Não edite esse JSON à mão. A alternativa certa é a primeira no gerador; o jogo embaralha. Os três distratores são plausíveis para quem estuda o tema, no mesmo registro técnico e com comprimento parecido. Cada um erra por um motivo concreto: conceito vizinho, confusão comum, causa trocada, escopo errado, prática aceitável em outro contexto ou exagero de uma boa prática. Piada, meme e resposta fora do assunto ficam de fora. Numa pergunta de fluxo, as quatro ações são defensáveis e uma é claramente melhor. A sátira continua na explicação depois da resposta. `tests/test_banco_perguntas.gd` falha se a certa tiver mais que o dobro do comprimento médio das outras ou se uma alternativa casar com marcadores de piada. Regenerar com `python3 tools/gerar_perguntas.py data/perguntas.json`. A entrevista V2 usa `data/entrevista_v2/dialogos.json` (17 árvores, 188 alternativas), validado por `DialogoEntrevista.validar` e pelos testes. As 15 perguntas antigas de `data/entrevista.json` (`tools/gerar_entrevista.py`) ficam só para rollback.

A cena do teste é `scenes/teste/teste_tecnico`. Título e progresso ficam em linhas separadas. Perguntas rolam. O botão Próxima fica no rodapé.

## Planejado para a V1 (não implementado)

Ajuste de origem na entrevista (Bootcamp −3, Autodidata −4), atributos na nota e contrato específico de estágio. A fórmula aguarda aprovação. Ver [ADR 0017](../decisions/v1/0017-recrutamento-entrevista-e-estagio.md). Feed social do Linkadão é V2 ([ADR 0021](../decisions/v2/0021-linkadao-rede-social.md)).

## Carreira V1, lote 1 (2026-12-27, candidato)

O detalhe da vaga no Linkadão mostra o cargo, as responsabilidades e, na última seção, a compatibilidade técnica: percentual, dificuldade estimada e cada habilidade com valor atual e exigido. A candidatura é livre (revisão 2026-12-27 do ADR 0028): habilidades insuficientes deixam o teste mais curto, com menos ajudas e nota mínima maior, e a entrevista mais tensa. Na avaliação final, sem as habilidades exigidas não há proposta. A reprovação traz uma frase satírica do motivo real. Com as flags padrão, o feed gera júnior, pleno e sênior. Os sete cargos novos, incluindo Estagiário, têm testes e entrevistas próprios e podem ser liberados individualmente. Ver [Carreira V1](career-v1.md).
