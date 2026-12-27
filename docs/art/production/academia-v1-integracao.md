# Academia V1: integração da cutscene

Status: **CANDIDATA A ACEITE VISUAL/FUNCIONAL** (2026-12-27). Decisão em [ADR 0026](../../decisions/v1/0026-saude-v2-autocuidado-e-pet.md), revisão de 2026-12-27.

## Pacote

`vida-de-dev-academia-v1-assets.zip` arquivado em `_arquivo_local/pacotes/importados/`. Entrou no projeto só `assets/art/autocuidado/academia_v1/`: 13 cenários 844×390 (12 países e neutro), 8 braços RGBA 180×176 (o halter já está desenhado no braço), 8 máscaras binárias e `layout.json`. Demo, `project.godot`, originais, prévia MP4 e composições do pacote ficaram de fora. A prévia MP4 é composição de camadas, não captura do Godot.

## Regra da atividade

Aprovada pelo proprietário em 2026-12-27, em `Consequencias.CUIDADOS["academia"]`: 60 min, custo base R$ 30 escalado pela região (`Catalogo.parcela_na_regiao`), energia −15, humor +8, estresse −12, uma vez por dia, só em casa e antes das 23h, com energia de pelo menos 15. A cutscene não muda nada disso.

## Fluxo

1. Saúde › Autocuidado › Academia abre a confirmação de sempre (`ConsumoAutocuidado.previa`).
2. Confirmar valida uma **cópia** da confirmação (`Game.validar_cuidado_saude`). Recusada: fica na Saúde com o motivo, sem cena e sem efeito.
3. Válida: `Game.cutscene_iniciar()` pausa o relógio pelo motivo automático `cutscene`; o celular esconde telefone e painel e mostra `CutsceneAutocuidado` por cima de tudo.
4. Duas roscas simultâneas de 4 s (8 s) com entrada e saída de 0,4 s. Medido no jogo: 8,78 a 9,06 s ativos. Sem loop, sem texto, botão ou menu sobre o treino. Toque, clique e teclas (Esc incluso) não atravessam.
5. Ao concluir: `Game.cutscene_finalizar()` e `Game.confirmar_cuidado_saude(pedido)` (revalida e consome a confirmação; aplica uma vez). A Saúde volta com a linha de status: "Treino concluído: Energia −15 · Humor +8 · Estresse −12 · −R$ 30,00." e uma frase curta quando cabe.
6. Com "Reduzir movimento": quadro parado de 1,2 s, sem fade, mesmo efeito.
7. Se o app sai da árvore no meio da cena (troca de app, fechar celular, sair da casa), a cena é cancelada sem efeito e o relógio é liberado. Fechar o jogo no meio também não aplica nada: o efeito só existe no fim. Nada novo entra no save.

**Daily no meio:** mesma política já aprovada para os outros cuidados. A confirmação avisa "Há um evento obrigatório às HH:MM" e a atividade mantém a duração; ao passar o horário, o agendador registra a daily (convocada ou perdida) uma vez. Se o proprietário quiser que a academia pare na daily, isso é regra nova.

## Regionalização

`CatalogoAcademia.resolver_fundo_academia(grupo, lugar)`: residência atual (`regiao_grupo`/`regiao_lugar`), país por `Feriados.pais_da_regiao`. Lugar fora do catálogo, país sem arte ou recurso ausente: `neutro`.

| Grupo | Lugar | País | Arte |
|---|---|---|---|
| brasil | São Paulo, Rio de Janeiro, Paraná, Santa Catarina, Rio Grande do Sul, Pernambuco, Paraíba, Ceará, Bahia | Brasil | br |
| brasil | Minas Gerais, Distrito Federal, Amazonas | Brasil | neutro (arte BR é litorânea) |
| eua | Califórnia, Washington, Nova York, Texas, Flórida | EUA | us |
| latam | Argentina / Chile / Colômbia / México | mesmo | ar / cl / co / mx |
| latam | Uruguai | Uruguai | neutro (sem arte) |
| europa | Portugal / Espanha / Alemanha | mesmo | pt / es / de |
| europa | Holanda, Irlanda, Polônia | mesmo | neutro (sem arte) |

`jp`, `ca` e `fr` ficam reservados: o jogo não tem Japão, Canadá nem França. O catálogo de regiões não foi alterado.

## Personagem

Físico pelo `corpo` (magro, medio, musculoso, gordo). Pele pelo algoritmo aprovado do Paper Doll (`PaperDoll.recolorir`): a máscara binária vira um mapa de sombra (G 0 preserva halter, manga e contorno; na pele, luminância relativa ao tom mediano × 128, com luzes comprimidas para até 144, a mesma faixa dos mapas aprovados). Pintada (`pele` fora de `cores_personalizadas`) usa o PNG original. Sexo e altura não mudam o enquadramento. Só o fundo e os dois braços do físico são carregados.

## Áudio

O projeto não tem SFX de academia aprovados. A cena é silenciosa.

## Não testado

Toque em aparelho Android ou iOS. Capturas em janela real foram feitas em Linux com Xvfb (OpenGL 3, Mesa), não no Mac.
