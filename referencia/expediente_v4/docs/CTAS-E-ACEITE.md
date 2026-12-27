# Critérios de aceite verificáveis — Expediente V4

Status inicial: proposta visual aprovada; implementação funcional ainda não executada no projeto real.
Todos os testes partem dos sistemas existentes, com fixture que reproduz a captura (sprint 1 dia 10/15, 30 planejado, 12 retrabalho, 30 concluído).

| ID | Dado / ação | Resultado mensurável |
|---|---|---|
| EX-01 | Abrir quadro | Um header e um rodapé; header <= 42px lógicos (conteúdo interno pode ter 2 linhas), sem vazios que roubam o quadro. |
| EX-02 | Fixture 30/12/30 | Escopo 42, restantes 12, barra 30/42 (tolerância visual 1px); sem duplicar valores. |
| EX-03 | Escopo 0 | Não há NaN/divisão por zero. |
| EX-04 | 30 cards por coluna + scroll em A fazer | Apenas A fazer altera offset; demais e rodapé estáveis. Todos os cards acessíveis. |
| EX-05 | Título longo e ID grande | Cabe dentro do card ou quebra/ellipsis + detalhe; pontos e CTA nunca cortados. |
| EX-06 | Clique/toque/Enter em card elegível | Uma transição; editor recebe exatamente o ID e dados do ticket. |
| EX-07 | Estado cotidiano bloqueado (daily, expediente encerrado etc.) | CTA bloqueado com motivo e zero mudança de domínio. |
| EX-08 | Sprint sem cards | Empty state correto por coluna; scroll inexistente quando não necessário. |
| EX-09 | Iniciar editor | Um header, um footer; nenhum footer global duplicado; evidência do ticket real, nenhum placeholder fake. |
| EX-10 | Abrir editor sem resposta | Nenhuma pré-seleção; Executar desabilitado, nenhuma avaliação. |
| EX-11 | Trocar escolha / navegar teclado | Uma escolha ativa; focus distinto; nada de impacto antecipado, respostas sem cores reveladoras. |
| EX-12 | Executar com escolha | Uma avaliação; repetição de mouse/toque/tecla não duplica alteração. |
| EX-13 | Alternativas embaralhadas | IDs mantidos, resultado independente da posição; estado restaurado após interrupção seguindo regra existente. |
| EX-14 | Correta | 0 bugs (antes de efeitos externos), XP e pts elegíveis registrados uma vez conforme domínio. |
| EX-15 | Parcial | 2 bugs base; XP elegível único; retrabalho conforme regra existente. |
| EX-16 | Errada | 10 bugs base; zero XP; estado/retrabalho conforme regra existente. |
| EX-17 | Card de bug ou XP já pago | Não conceder XP indevido/duplicado. |
| EX-18 | N5 não desbloqueado, skill 2/5 | Claudete exibida bloqueada ou conforme UI corrente, não executa; nenhuma cobrança. |
| EX-19 | Habilidades disponíveis | Ação e custo vêm do domínio; somente um acionamento válido; sem novo poder implícito. |
| EX-20 | Daily chama no editor | Convite/pausa com regras vigentes; retorno ao ticket e tempo restantes; sem seleção/XP duplicados. |
| EX-21 | Voltar, timeout, cancelamento, Zlack | Comportamento vigente; nenhuma execução por sair/fechar; modal captura input; ações de fundo bloqueadas. |
| EX-22 | Ações rodapé quadro (Casa, Celular, Pausa, Almoço, Cumprir restante, Menu) | Cada botão invoca método real, sem regressão nas interrupções e confirmação de saída. |
| EX-23 | Resultado e toast XP/nível | Aparecem após avaliação; feedback técnico + sátira; nenhuma sobreposição com CTA/modal. |
| EX-24 | 844×390, 1688×780, 1280×720, 2340×1080 | Retângulos no viewport lógico/safe area; sem intersecções de CTAs entre si; sem clipping não intencional. |
| EX-25 | Mouse, touch simulado, teclado | Hitboxes >=42×42 lógicos para ações primárias; foco consistente, sem clique atravessando modal. Teste físico mobile separado. |
| EX-26 | Pergunta e opções longas | Scroll no painel; CTA Executar e Voltar sempre fixos e acessíveis. |
| EX-27 | Fontes/iconografia | VT323 legível, filtro Nearest, ícones coloridos por estado, sem upscale borrado; contraste de texto normal alvo 4.5:1. |
| EX-28 | Após carregamento de save anterior | Sem migração nova; sessão e pontos não corrompidos; zero progresso duplicado. |
| EX-29 | Execução suíte antiga | 0 regressões; não remover nem enfraquecer asserts para obter verde. |
| EX-30 | Capturas reais/visual | Todas as telas especificadas e fluxo GIF; aceite humano explícito pendente. |

## Evidências reais
Capturas: quadro cheio (30/42), vazio, scroll independente, card selecionado, daily bloqueando, editor sem escolha, seleção com Executar ativo, longa alternativa, habilidade bloqueada, cada resultado, Zlack e daily interrompendo/retornando, toast nível. Capturar em 844×390 e 1688×780 reais em janela, e verificar outros formatos. Em headless declarar impossibilidade de captura real; não fingir screenshot usando mockup.
Registre comandos, contagens de testes, falhas e limitações. Se não houver Godot na máquina, não declarar execução. Guardar em pasta local de relatórios, sem commit/push.
