# Sono V1 — integração da cutscene de dormir

Status: **CANDIDATA A ACEITE VISUAL/FUNCIONAL** (2026-12-27). Aceite humano pendente. Decisão no [ADR 0026](../../decisions/v1/0026-saude-v2-autocuidado-e-pet.md).

## Assets

`assets/art/autocuidado/sono_v1/` contém 4 quartos RGBA 844×390, 4 cobertas RGBA 844×246, 32 paisagens 448×210 (16 de dia e 16 de noite) e `layout.json`. Importação sem compressão destrutiva, sem mipmaps e com `fix_alpha_border=false`. O shader das pálpebras, adaptado da demonstração, fica em `ui/cutscene_sono.gdshader`.

As janelas já vêm transparentes nos quartos; as molduras fazem parte dessas imagens. A paisagem fica atrás, recortada proporcionalmente no retângulo de `layout.json`. Ordem: paisagem → interior → coberta → pálpebras. Paisagem e interior se movem juntos; a coberta é independente.

O pacote foi extraído em pasta temporária. Prévia, atlas, GIFs e demonstração não foram copiados para o jogo. O ZIP original continua na raiz, onde o proprietário o colocou; o jogo não o lê.

## Imóvel, localidade e período

`core/catalogo_sono.gd` resolve a arte a cada abertura. O imóvel vem do `CompositorMoradia` da cena atual; fora da casa, vale `quitinete`, a única residência jogável. O save não tem campo de imóvel.

| ID do imóvel | Quarto e coberta | Disponibilidade |
|---|---|---|
| `quitinete` (e o apelido `kitnet`) | `quitinete`: quarto compacto, coberta azul xadrez | Jogável |
| `apartamento` | `apartamento`: quarto moderno, coberta verde-azulada | Laboratório |
| `casa` | `casa`: quarto independente, coberta clara | Laboratório |
| Desconhecido ou com quarto/coberta ausente | `neutro` | Fallback |

A localização vem de `GameState.regiao_grupo` e `regiao_lugar`, nunca do emprego, da riqueza, da origem ou da aparência. Para quitinete, apartamento e quarto neutro, a paisagem oficial da residência em `CatalogoMoradiasV1` tem prioridade (Paraíba, São Paulo e Amazonas, nas quatro variantes do relógio). Essas imagens são quadradas e recebem recorte central proporcional. Sem paisagem oficial, usa-se o pacote. A arte `br` representa só o litoral de João Pessoa e, por isso, fica restrita à Paraíba; ela entra se a paisagem oficial da Paraíba estiver ausente.

A casa usa `neutro_jardim`, com `neutro_bairro` e `neutro_rural` como reservas, porque as vistas de país mostram centros urbanos ou marcos. Quitinete e apartamento sem arte específica usam `neutro_urbano`.

Período pelo relógio do jogo, em `CatalogoMoradiasV1.periodo_de`: manhã antes de 09:00, dia de 09:00 a 16:59 e tarde de 17:00 a 18:59 mostram **dia**; a partir de 19:00 mostra **noite**. O jogo não tem faixas separadas de amanhecer e anoitecer.

O interior mantém a luz quente pintada. À noite fica com as cores originais; de dia recebe o ajuste leve `Paleta.SONO_INTERIOR_DIA` da demonstração. A quitinete jogável também preserva essa luz pintada à noite: a janela muda para a paisagem noturna e o interior não recebe tinta azul. Não há interiores diferentes por período na cutscene.

A mobília e as camas existentes são vistas de frente e não têm versão em primeira pessoa. A cutscene usa a coberta do tipo de imóvel e não altera a mobília.

Sem arte específica: Uruguai, Holanda, Irlanda e Polônia; no Brasil, todos os estados exceto Paraíba, São Paulo e Amazonas. Não há paisagem residencial específica para nenhuma casa. `jp`, `ca` e `fr` (Japão, Canadá e França) ficam reservados e não habilitam países. Todos os tipos de imóvel cadastrados têm quarto próprio.

### Matriz do catálogo atual

Gerada por `CatalogoSono.resolver`. Cada célula mostra 12:00 / 21:00.

| Grupo / lugar | `quitinete` | `apartamento` | `casa` |
|---|---|---|---|
| brasil / São Paulo | `oficial_sao_paulo` (dia) / `oficial_sao_paulo` (noite) | `oficial_sao_paulo` (dia) / `oficial_sao_paulo` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Rio de Janeiro | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Minas Gerais | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Paraná | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Santa Catarina | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Rio Grande do Sul | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Distrito Federal | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Pernambuco | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Paraíba | `oficial_paraiba` (dia) / `oficial_paraiba` (noite) | `oficial_paraiba` (dia) / `oficial_paraiba` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Ceará | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Bahia | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| brasil / Amazonas | `oficial_amazonas` (dia) / `oficial_amazonas` (noite) | `oficial_amazonas` (dia) / `oficial_amazonas` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| latam / Argentina | `ar` (dia) / `ar` (noite) | `ar` (dia) / `ar` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| latam / Chile | `cl` (dia) / `cl` (noite) | `cl` (dia) / `cl` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| latam / Colômbia | `co` (dia) / `co` (noite) | `co` (dia) / `co` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| latam / México | `mx` (dia) / `mx` (noite) | `mx` (dia) / `mx` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| latam / Uruguai | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| eua / Califórnia | `us` (dia) / `us` (noite) | `us` (dia) / `us` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| eua / Washington | `us` (dia) / `us` (noite) | `us` (dia) / `us` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| eua / Nova York | `us` (dia) / `us` (noite) | `us` (dia) / `us` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| eua / Texas | `us` (dia) / `us` (noite) | `us` (dia) / `us` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| eua / Flórida | `us` (dia) / `us` (noite) | `us` (dia) / `us` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| europa / Portugal | `pt` (dia) / `pt` (noite) | `pt` (dia) / `pt` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| europa / Espanha | `es` (dia) / `es` (noite) | `es` (dia) / `es` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| europa / Alemanha | `de` (dia) / `de` (noite) | `de` (dia) / `de` (noite) | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| europa / Holanda | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| europa / Irlanda | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |
| europa / Polônia | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_urbano` (dia) — fallback / `neutro_urbano` (noite) — fallback | `neutro_jardim` (dia) — fallback / `neutro_jardim` (noite) — fallback |

## Fluxo

Pontos de entrada:

- Casa: botão **Dormir** do rodapé.
- Casa: botão **Dormir ▶** do painel de fim do dia, às 23:00.
- Celular: `Celular.dormir()`, API antiga; a tela inicial do celular V4 não tem botão Dormir.
- Expediente: **Dormir e começar outro dia**, quando o expediente terminou e o personagem está em casa.

Não há atalho de teclado dedicado; Enter ou Espaço acionam o botão com foco. A cama da moradia não é um ponto de entrada.

Na casa, Dormir e o celular andam até a cama e só então chamam `Game.iniciar_sono()`. Fora da casa, o expediente continua chamando a cutscene direto. A ação exige estar em casa, fora de trajeto, com a partida ativa e sem pausa manual ou modal de entrada. Não há confirmação nem horário mínimo. Ação inválida mantém o comportamento anterior e não abre a cutscene.

`ui/fluxo_sono.gd` trava a ação, oculta a cena, o celular e as camadas globais e adquire a pausa `cutscene` de `Game`, a mesma da Academia V1. `ui/cutscene_sono.gd` estende `CutsceneAutocuidado` e é somente visual.

| Tempo | Apresentação |
|---|---|
| 0–0,25 s | Entrada com fade curto, dentro do movimento inicial |
| 0–2,4 s | Câmera sobe e coberta se acomoda |
| 2,4–4 s | Repouso; a coberta se move 2 px |
| 4–6 s | Pálpebras curvas se fecham |
| 6 s | Preto completo; `Game.dormir()` revalida, aplica e salva uma vez |
| 6,4 s | Retorno automático e aviso "Descanso concluído" |

Com **Reduzir movimento**, a cena mostra o quadro de repouso parado e faz fades curtos: o sono é aplicado em 1,0 s e a cena termina em 1,2 s.

Pausa manual, árvore pausada, segundo plano e perda de foco congelam a apresentação. Ao voltar do segundo plano ou recuperar o foco, ela continua de onde parou. Não há ação para pular ou cancelar.

Interrupção forçada (saída da cena, novo jogo ou carregamento): antes do preto, nenhum sono é aplicado; depois do preto, o sono já salvo permanece. Em ambos os casos, a trava e a pausa adquirida são liberadas e as texturas são descartadas. Outros motivos de pausa continuam como estavam.

O quadro lógico é 844×390, com filtro Nearest e escala proporcional. Em telas de outra proporção, como 1280×720, ficam faixas pretas externas para mostrar o quadro inteiro.

## Regras preservadas

`Simulation.dormir()` e `Balanceamento.sono()` já aplicavam a recuperação aprovada e não foram alterados.

- Energia +45, limitada a 0–100.
- Estresse × 0,70, arredondado para cima. Os indicadores são inteiros: 33 → 23,1 → 24; 1 → 0,7 → 1. `tests/test_sono_v1.gd` verifica os 101 valores.
- Às 23:00, +6 de estresse depois da recuperação.
- O sono não altera diretamente o humor. Pet, contas, banco, fechamento do expediente, daily, processos seletivos e consequências de saúde continuam na mesma ordem.
- Cada sono avança um dia. O despertar vem de `Trabalho.hora_acordar()`: 07:00, ou antes quando o trabalho presencial começa cedo.
- O aviso mostra as variações registradas pelo próprio sono, antes dos efeitos posteriores da noite.
- A frase existente do aviso foi mantida: "Você reiniciou. Os problemas continuam em produção."
- Save continua no schema 16. A cutscene e o aviso não entram no save.

## Áudio

Silenciosa. O pacote não traz áudio, e o projeto não tem efeitos aprovados de lençol, ambiente de quarto ou respiração.

## Testes e pendências

`tests/test_sono_v1.gd` e `tests/verificar_sono_v1.gd`. Resultados em [testing.md](../../technical/testing.md). Evidências locais em `_arquivo_local/relatorios_validacao/sono_v1/`.

Pendências: aceite visual e funcional do proprietário; teste em Android e iOS; paisagens específicas para as localidades e para as casas que usam fallback.
