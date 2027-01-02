# Sistema de personagens

O desenho jogável é `FiguraPersonagem` (`ui/figura_personagem.gd`). Ele escolhe:

- `PaperDoll`, quando `CatalogoPaper.combinacao_pronta` confirma cabeça, corpo, calça, calçado e roupa.
- `BonecoDev`, quando falta arquivo. Cabelo `baguncado`, camisa xadrez e várias peças antigas caem aqui. O chefe Tito usa `cabelo: curto` e entra no Paper Doll.

`RetratoDev` só aparece na vitrine da criação quando a combinação não está pronta. `BonecoDev.sentado` ainda existe para o personagem padrão antigo no expediente. Não é a pose aprovada de programar. Essa pose, de costas, está em `PostoTrabalho` e só entra quando `PostoV1.preset_de` reconhece a aparência: um dos 10 defaults do V1 e do V2A, ou a pose V2 da mesma geometria com cabelo e acessórios que têm arquivo. Cabelo longo e cacheado, na vista frontal, saem de `cabelos_frontais_v2/`.

O mesmo `FiguraPersonagem` está na criação, na casa, no escritório, no expediente, na entrevista, nas conversas, em Empregos, nos NPCs e no fim de jogo. O desktop do desafio mostra só um recorte do rosto.

NPCs saem de listas com aparência, jeito de falar e efeito. `Aparencia.gerar_npc` sorteia corpo, altura, cabelo da coleção (`careca`, `curto`, `longo`, `cacheado`), roupa e acessório. `careca` vira `raspado` na normalização. Se o sorteio da barba cai em `cavanhaque`, o NPC recebe `curta` (estilo com arte aprovada); `cavanhaque` continua na lista de sorteio e a sequência da semente não muda. Recrutadores, chefes e colegas não são um único modelo repetido.

A aparência permanente entra no save. Expressão temporária, quadro de piscar ou fala e o quadro da respiração não entram. `Aparencia.normalizar` preenche ids que faltam e remove olho, sobrancelha e boca soltos, porque esses traços já estão na cabeça pintada.

`Aparencia.CAMADAS` e `Aparencia.ANCORA_PE` descrevem o contrato antigo do boneco. O paper doll obedece `prova.json`, não essa lista.

A caminhada é candidata a aceite visual. `CatalogoCaminhada` prefere o pacote modular V3C.2: as 72 geometrias andam com o cabelo, a barba, os óculos e as cores da aparência. Frente reusa a cabeça aprovada. Costas e perfil usam cabeças direcionais. Parado volta ao Paper Doll frontal. Cabelo sem arte não ganha pose e não é trocado. A casa jogável chama essa caminhada quando o atlas existe. Detalhe em [caminhada.md](caminhada.md).
