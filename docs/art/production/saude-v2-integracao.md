# Saúde V2: integração

Estado: **CANDIDATA A ACEITE VISUAL/FUNCIONAL** (2026-12-27). Decisão e propostas no [ADR 0026](../../decisions/v1/0026-saude-v2-autocuidado-e-pet.md). Pedido independente; esta tarefa não iniciou o lote 4 do Expediente V2.

## Interface

`scenes/celular/app_saude.gd` mantém a rota `saude` e usa `painel_cheio()`. O painel fica à esquerda, em (20,18,584,354), e o telefone à direita. O tema local `ui/celular_v4/tema_saude_v2.gd` usa VT323, fundo azul-marinho e bordas finas lilás. O filtro é Nearest. Textos em `data/celular_v4/saude_v2.json`.

- `TabContainer` com Saúde, Autocuidado e Pet. As abas têm a largura do texto e ficam à esquerda. Cada aba tem rolagem própria. Trocar de aba não altera o estado.
- Rodapé fixo com Voltar e Fechar painel. Voltar e Esc fecham primeiro a confirmação; depois, o painel.
- **Saúde:** energia, humor e estresse do personagem, estado atual, alertas separados de estresse e burnout, bônus ativos e hard skills. A aposentadoria continua disponível quando a regra permite.
- **Autocuidado:** caminhada, cinema, academia e passeio com o pet. Uma seção expansível mantém café e lanche, terapia e o cuidado atual do pet. Cartões mostram disponível, selecionado, indisponível ou concluído.
- **Pet:** sprite do companheiro em 1:1, nome, espécie e raça, bônus e necessidades. Sem pet, mostra um estado vazio sem ações.

## Responsabilidades

| Módulo | Responsabilidade |
|---|---|
| `scenes/celular/app_saude.gd` | Interface e confirmação |
| `core/saude_personagem.gd` | Leitura da saúde, alertas e hard skills de `Progressao`; stacks anteriores aparecem separadas |
| `core/catalogo_autocuidado.gd` | Catálogo; lê duração, custo e efeitos existentes de `Consequencias.CUIDADOS`. `passeio_pet` é o mesmo id nas duas abas |
| `core/pets_v2/necessidades_pet.gd` | `resumo()` lê o pet sem gravar; as necessidades continuam seguindo o relógio do jogo |
| `core/bonus_saude.gd` | Lista somente bônus ativos: efeito diário do pet e bônus permanente da Faculdade. A aplicação diária continua em `Consequencias` |
| `core/consumo_autocuidado.gd` | Prévia e confirmação de uso único |
| `autoload/game.gd` | `confirmar_cuidado_saude()` valida e chama `cuidar_saude()`, que usa `Consequencias`, `Banco` e `Simulation` e salva |
| `core/inventario_pet.gd` | Adaptador para a futura Mochila, com categorias `racao` e `petisco`; não cria nem consome itens |

A confirmação é recusada se mudar a partida, o dia, o custo, a duração ou os indicadores. A pausa manual bloqueia a execução. A confirmação avisa quando a atividade atravessa um evento obrigatório ou passa das 23:00; a disponibilidade e a duração continuam as das regras existentes.

Depois de uma atividade concluída, a interface emite `animacao_solicitada(atividade, animacao, envolve_pet)`. O cuidado atual do pet usa a animação existente de `CompositorPet`. O sinal permite ligar futuras animações do personagem sem alterar o Paper Doll.

## Pendências

Cinema, academia, passeio compartilhado, alimentar, dar água, brincar e dar petisco estão indisponíveis até a aprovação do balanceamento. O pet ainda não tem estresse salvo; a interface mostra "Pendente" e apresenta separadamente falta de atenção e cansaço. O peixe só tem fome. Não há bônus temporário de saúde no sistema atual.

## Assets reutilizados

Ícones próprios de Cinema e Academia integrados em `assets/art/ui/saude_v2/icones/cinema.png` e `academia.png` (branch de assets `ARQ-78-icones-saude-cinema-academia`, commit `4d884ab`, ARQ-78); `core/catalogo_autocuidado.gd` aponta `VISUAL["cinema"]` e `VISUAL["academia"]` para eles (ARQ-79). Demais ícones reutilizados: `assets/art/ui/novo_jogo_v2/icones/`, `assets/art/ui/expediente_v4/icones/codigo.png`; imagem `assets/art/ui/novo_jogo_v2/props/sem_pet.png`; recorte do calçado `assets/art/personagem/paper/calcados/m_medio_medio.png`; caneca `assets/art/moradias/v1/objetos/decoracao/caneca.png`; ícones e sprites de `CatalogoPets` e `CompositorPet`.

## Validação

```bash
godot --headless -s tests/rodar_testes.gd
godot --headless -s tests/verificar_saude_v2.gd
godot -s tests/verificar_saude_v2.gd -- --escala=1 --capturas --gif
godot -s tests/verificar_saude_v2.gd -- --escala=2 --capturas
```

Saída em `/tmp/saude-v2/`. Resultados em [testing.md](../../technical/testing.md).
