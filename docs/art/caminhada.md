# Caminhada do personagem

Candidata a aceite visual e funcional. A casa jogável anda com a caminhada modular V3C.2 para as 72 geometrias do Paper Doll. V3A e V3B.1 permanecem no disco para rollback. O Character Lab continua disponível.

## O que está integrado

`CatalogoCaminhada` prefere `CatalogoCaminhadaV3C` quando a geometria tem atlas e o Paper Doll está completo. Cabelo, barba, óculos e cor não entram na elegibilidade do corpo. `peca=camisa` resolve `social`. `FiguraPersonagem.definir_caminhada` mostra o quadro composto por `CompositorCaminhadaV3C`. Não há segundo compositor de moradia, relógio, save nem motor de navegação.

A V3C.2 cobre masculino e feminino; magro, médio, musculoso e gordo; baixo, médio e alto; camiseta, moletom e camisa social. Cabelos careca, raspado, curto, longo e cacheado. Barba curta, longa, bigode e óculos quando o catálogo tem arte. `cavanhaque` e `baguncado` continuam sem arte de caminhada.

Canvas 128×256. Pés em (64, 244). Filtro Nearest. Escala 1. Cada look tem atlases 512×1024: corpo, roupa, calça e calçado, mais mapas de corpo, roupa e calça. Colunas 0–3 são os quadros; linhas são frente, costas, direita e esquerda. A esquerda já vem espelhada.

Frente reusa cabeça, expressão, piscar, fala, cabelo e acessórios aprovados do Paper Doll. Costas e lados usam `caminhada_v3c/cabecas/<sexo>/<direcao>/`. De costas não desenha barba nem bigode. A altura desloca só a cabeça e os acessórios (+14, 0, −14), mais o bob [0, −1, 0, −1]. O corpo já traz a altura. A respiração não soma bob durante a marcha.

A recoloração segue o Paper Doll: G/128, Pintada se a chave não está em `cores_personalizadas`. Calçado e óculos não tingem.

A posição lógica do pé é ponto flutuante. Só o desenho arredonda. A fase da passada segue a distância percorrida. Velocidade: 180 px/s na lateral e 64 px/s na vertical. Cadência: 210 ms por quadro.

Estados: parado em idle com a pose de descanso; deslocamento real entra em walk; ao chegar, a ação só dispara depois da parada. Cancelar a rota volta a idle e não dispara a ação antiga. A pausa da HUD congela coordenada, quadro e rota; ao retomar, o percurso continua. Reduzir movimento congela o quadro 0 e ainda permite o deslocamento.

## Character Lab

O modo Caminhada usa `CatalogoCaminhada`. Qualquer geometria suportada anda, inclusive moletom. Controles: quatro direções, pausa, reiniciar, reduzir movimento e âncoras. A faixa do laboratório ainda atravessa mobília.

## Casa jogável

Com `Settings.caminhada_casa`, a quitinete chama `definir_caminhada` para qualquer aparência com atlas V3C.2. Clique no piso desloca. Clique no pet anda até o animal e executa o cuidado existente. Clique na geladeira anda até o ponto da rotina; a casa continua sem estoque e sem ação nova de comer. Dormir anda até a cama e só então abre a cutscene. Trabalho remoto anda até a mesa. Trabalho presencial anda até a porta. O convite automático do relógio usa o mesmo percurso. A rotina autônoma permanece. O cachorro e as animações do pet não mudam.

O piso jogável é uma faixa estreita. Se o pet fecha o corredor, o personagem não atravessa o animal e não dispara a ação no meio do caminho. Ele espera, o pet cede passagem andando para além do destino, e a caminhada retoma até a chegada. Cancelar a rota continua voltando a idle sem executar a ação.

A chegada depois do Novo Jogo abre a porta e faz o personagem entrar quando há caminhada e a altura passa. Altura alta ainda não atravessa a porta. Cabelo sem arte entra por corte curto e fica parado, sem deslizar.

Apartamento e casa continuam só no laboratório. Com circulação ligada, o laboratório chama `ativar_circulacao` com o id da moradia.

## Pendências

- Pose nova de sentar, deitar, comer ou acariciar.
- Passagem de altura alta pela porta.
- `cavanhaque` e `baguncado`.
- Aceite visual do proprietário.

Contrato do pacote: [production/caminhada-v3c2.md](production/caminhada-v3c2.md). Rollback V3A: [production/personagem-v3a-caminhada.md](production/personagem-v3a-caminhada.md).
