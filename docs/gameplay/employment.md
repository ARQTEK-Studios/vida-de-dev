# Emprego e proposta

Depois da entrevista aprovada, a etapa vira `proposta`. A mensagem e o app Contratos mostram salário, contrato, escala e início. Apagar a mensagem não remove a proposta.

## App Contratos V2 (candidato, 2026-12-27)

Prancha em `referencia/contratos_v2/`. Painel cheio do celular (584×354): cabeçalho com o estado do vínculo, abas **Meus contratos** e **Propostas**, corpo e rodapé fixo com Voltar, Abrir expediente e Fechar painel. Código em `scenes/celular/app_empregos.gd` (id `empregos`); dados em `core/contratos_v2.gd` (`ContratosV2`, só leitura).

- **Meus contratos:** cartão com logo do Linkadão (ou iniciais), empresa, cargo, chips de regime (CLT/PJ) e modalidade, remuneração mensal; cartões Jornada (dias e horário) e Contrato (início, vínculo, status); gestor pelo Paper Doll com a saudação do catálogo. Sem contrato, mostra estado vazio.
- **Propostas:** lista das propostas que ainda podem ser respondidas e as últimas respondidas (aceita, recusada, expirou). O detalhe mostra jornada, início, prazo e regra de pagamento. Aceitar e Recusar usam a confirmação do celular e `Game.responder_proposta`; a resposta repetida é recusada pelo domínio. Aceitar com contrato ativo avisa que o atual será encerrado.
- **Abrir expediente** abre o modal unificado exclusivamente para o id do contrato selecionado ([ADR 0027](../decisions/v1/0027-unificacao-contratos-e-expediente.md)). O aviso mostra a disponibilidade e a modalidade efetiva do dia, ou o motivo do bloqueio e o próximo horário. Contratos é o aplicativo central dos vínculos; o aplicativo Expediente saiu do celular.
- **Seleção** pelo id estável (a candidatura que virou contrato). Selecionar e trocar de aba não grava nada.
- **Total contratado** soma o salário bruto dos contratos ativos. Não é saldo nem líquido.
- Frases satíricas estáveis por id (`ContratosV2.FRASES`), sem trocar informação essencial.

Hoje existe **um vínculo por vez** (regra acima). A interface já tem lista com rolagem própria, soma e aviso de jornadas sobrepostas para dois ou mais vínculos, exercitados só pelo verificador. Múltiplos vínculos simultâneos dependem de decisão aprovada, schema novo e regras de expediente, banco e agenda por contrato (lote futuro, não iniciado).

A proposta vence às 23:00 do terceiro dia, contando o recebimento. O início é o primeiro dia da escala depois do prazo. Aceitar mantém os outros processos abertos. Aceitar outra proposta encerra o emprego anterior na hora. Recusa ou expiração bloqueia a mesma vaga por 30 dias.

`s.emprego` guarda empresa, cargo, contrato, salário em centavos, escala, dias, início, chefe, stack e pagamentos previstos. As condições ficam congeladas na candidatura. O chefe é sorteado sem repetir o anterior e aplica um efeito inicial de estresse.

Pagamentos em meses que o calendário civil descreve na interface, sem alterar o dia absoluto do save. CLT: dia 15 (40%) e dia 30. PJ: dia 10 ou quinto dia útil, conforme o contrato. O primeiro mês é proporcional aos dias de vínculo. Plantão condicional não muda os dias regulares. O banco credita e preserva recebíveis na troca de emprego.

Confiança muda com atraso, falta, saída antecipada, daily e entregas. PIP e demissão estão em `Consequencias`: PIP abaixo de 20, recuperação em 35, demissão em 10, depois de review. Confiança não altera o salário contratado.

Não há negociação de proposta nesta versão.

## Senioridade por contrato (2026-12-27)

`Carreira.contratos(s)` lê a senioridade do contrato atual e dos anteriores, sem alterar o save. `ContratosV2.contratos` expõe esse valor em `cargo_id`. A tela de Contratos continua mostrando o cargo como antes. Contratos existentes mantêm salário, cargo e condições. Ver [Carreira V1](career-v1.md).

Os sete cargos novos usam atividades e desafios próprios quando sua feature flag está ligada. O proprietário deseja vários empregos simultâneos; o diagnóstico e a migração proposta estão em [múltiplos contratos](../architecture/multiple-contracts-proposal.md). Atualmente continua existindo um vínculo ativo por vez.
