# Economia

Dinheiro em centavos. A interface usa `Finance.formatar_moeda` e `formatar_curto`.

INSS e líquido CLT estão em `core/finance.gd`, com tabela usada pelo jogo para 2026. O adiantamento CLT é 40% no dia 15. O restante fecha no dia 30.

Aluguel a cada 30 dias. O valor inicial do script é 65000 centavos e a região troca esse número na partida nova.

Contas só são pagas à mão, com confirmação e saldo suficiente. Inadimplência avisa e, depois do prazo em `Consequencias` (`DIAS_AVISO_CONTA` 7, `DIAS_FALENCIA_CONTA` 15), pode encerrar em falência.

O app Banco é o **BoletoBank V2** (candidato, 2026-12-27; prancha em `referencia/boletobank_v2/`): painel cheio com cabeçalho e rodapé fixos e rolagem só no conteúdo. Dados em `core/boletobank.gd` (só leitura).

- **Resumo:** saldo disponível, total das contas abertas, pendências e próximos vencimentos em ordem cronológica, cada um com ícone da categoria, valor, data, barra de urgência e **Pagar agora** à direita. Amarelo: vencida ou a até 3 dias (`BoletoBank.DIAS_URGENCIA`). Contorno lilás: pagamento antecipado. Cinza: saldo insuficiente. Conta paga não tem botão.
- **Pagar agora** abre a confirmação do celular com conta, valor, saldo atual e saldo depois. Confirmar revalida o saldo e paga por `Game.pagar_conta` (o mesmo `Banco.pagar_conta` da aba Contas); duplo toque não paga duas vezes.
- **Contas:** filtros A vencer, Vencidas e Pagas. **Extrato:** movimentações reais, mais recentes primeiro, entrada (▲ verde) e saída (▼ vermelha), categoria e saldo após. **Recebimentos:** previsões de todas as folhas, de qualquer empresa, com total do período (previsto não é saldo) e os demonstrativos (contratado, proporcional, bruto, INSS, IR, líquido).

A data PJ aparece curta (`10/02`); a regra de calendário em `core/` continua conferindo o dia 10 do mês.

Não há freela jogável. A menção a pagamento de freela no desenho antigo do calendário não cria contratos de freela.

Com `banco_horas_v1` ligada, o pagamento de horas extras entra no extrato uma vez, em centavos, na categoria `hora_extra`. Ver [RPG Social e jornada](rpg-social-jornada.md).

Com `negociacao_salarial_v1`, um reajuste aprovado entra na folha do mês seguinte e não altera folhas já criadas. Ver [Negociação Salarial](negociacao-salarial.md).

Com `promocoes_v1`, o salário de uma promoção aceita usa a mesma vigência e folha. Ver [Promoções e carreira](promocoes-carreira.md).

## Planejado para a V1 (não implementado)

Financiamento da Faculdade de R$ 1.000 × 60 (R$ 60.000), só para partidas novas. Hoje o código usa 30.000 centavos × 24, escalado por região. Ver [ADR 0016](../decisions/v1/0016-financiamento-e-economia.md).
