# Casa

Depois da introdução, que roda nela mesma, `scenes/casa/casa.tscn` é o hub. `Moradores` coloca o jogador e o pet. O pet anda pela quitinete, exceto peixe e quando reduzir movimento está ligado. Balão de pensamento e painel de decisão não existem nesta cena. Estão só no ADR 0011, PROPOSTO.

O rosto segue `Expressoes.do_jogador`. Eventos mapeados em `Expressoes.EVENTOS` tocam uma expressão por alguns segundos e depois voltam à base do estado. O relógio não remonta o paper doll se a base não mudou.

Dormir (regra de 2026-12-27, `Balanceamento.sono`) recupera 45% da energia máxima e reduz só 30% do estresse; não muda o humor por si. Exemplos: energia 30 → 75, 80 → 100; estresse 80 → 56, 100 → 70. Arredondamento: o estresse mantido é arredondado para cima (aritmética inteira), então o sono nunca tira mais que 30%. Quem dorme depois das 23h ("apagou") recebe a mesma recuperação e, depois, +6 de estresse. Pet, contas vencidas e humor baixo continuam agindo à noite, depois do sono. Burnout, AVC e o alerta de saúde olham o pico de estresse do dia (antes do sono). Cada sono passa o dia: não há recuperação duas vezes pela mesma ação. Ao acordar, a casa mostra "Descanso concluído" abaixo do relógio, com as variações aplicadas, sem bloquear toque. O fim do dia para o relógio. Todos os pontos de entrada de Dormir abrem a cutscene Sono V1 em primeira pessoa, de 6,4 s (1,2 s com reduzir movimento); o sono é aplicado uma vez, no preto completo. Detalhe em [Sono V1](../art/production/sono-v1-integracao.md).

A cena usa o candidato `CompositorMoradia` com a quitinete inicial. O rollback pintado é `assets/art/casa/quitinete_vazia.png`. `quitinete.png` e `quitinete_noite.png` continuam no disco e não são referenciados. A janela segue a região da partida quando há paisagem. Não há upgrade jogável de móvel, mudança de imóvel nem decoração. Os apps Imóveis e Casa estão desligados. Apartamento e casa existem só no laboratório.

O pet terrestre percorre `area_passeio` com posição lógica contínua. As caixas da mudança ficam no piso, à frente da geladeira, fora do vão da porta. Os potes da cena são só visuais: a casa continua sem estoque de comida e de água.

A iluminação segue o período do relógio: manhã, dia, tarde e noite. A HUD candidata mostra data, hora, velocidades, saldo, energia, humor e estresse. Pausar fica na HUD e abre o modal JOGO PAUSADO. Opções abre a mesma tela do menu, por cima do personagem, do pet e do HUD, e ao fechar devolve o modal. O rodapé fica com Celular e Dormir. Detalhe em [ADR 0024](../decisions/v1/0024-hud-e-controle-temporal.md) e [docs/art/moradias.md](../art/moradias.md).

A quitinete candidata V3B.1 deixa o personagem circular quando a aparência tem preset de caminhada. Clique no piso, rotina autônoma e chegada pela porta entram nesse candidato. A chegada espera o personagem no interior e o pet em `pe_pet` antes de fechar a porta. Sem pose compatível, a identidade permanece e o personagem não atravessa a porta. A mobília inicial candidata V1.2 troca só o desenho da cama e da estação. Não há pose nova de sentar, dormir ou programar na casa. Detalhe em [docs/art/caminhada.md](../art/caminhada.md) e [docs/art/moradias.md](../art/moradias.md).

## Planejado para a V1 (não implementado)

Apartamento e casa jogáveis e melhorias de mobília com efeito. Preços, compra e efeitos aguardam aprovação. Ver [ADR 0020](../decisions/v1/0020-vida-domestica-e-qualidade-visual.md).
