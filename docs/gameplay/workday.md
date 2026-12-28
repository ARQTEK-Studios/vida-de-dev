# Expediente

Cena `scenes/trabalho/trabalho.tscn`. `core/trabalho.gd` guarda a jornada.

## Entrada unificada (ADR 0027)

Contratos → **Abrir expediente**, casa → **Trabalhar**, o convite automático do relógio e as ações de expediente da Agenda abrem `ui/entrada_trabalho.gd`. As consultas e ações por id ficam em `core/entrada_trabalho.gd`. O botão Trabalhar aparece mesmo sem contrato e, nesse caso, orienta a procurar vagas no Linkadão. Sem expediente disponível, o modal informa o próximo horário.

O convite remoto aparece 30 **minutos de jogo** antes do início (30 s reais no ritmo normal, 20 s no rápido, 10 s no máximo). O presencial aparece 120 minutos de jogo antes. O modal pausa o relógio e bloqueia o fundo até a decisão. **Agora não** usa a regra existente `adiar_entrada`: o relógio volta, o convite não se repete no dia e a entrada manual continua possível, com as consequências existentes de atraso e falta. `ui/convite_daily.gd` cuida somente da daily.

A cena guarda o id do contrato durante o expediente. Retomar uma viagem ou um expediente em andamento, e entrar na daily, continuam abrindo a cena existente. A partida mantém um vínculo por vez.

## Jornada

Escalas explícitas 7h–16h, 8h–17h e 9h–18h são respeitadas. Texto flexível usa 9h–18h. Híbrido: escritório segunda, quarta e sexta; remoto terça e quinta. O despertar pode antecipar até 2 horas a entrada presencial.

Fases incluem pronto, trajeto, aguardando, justificativa, onboarding, daily, quadro, desafio, interrupção, retorno e concluído. Em trânsito ou no escritório não dá para dormir nem aceitar outro emprego. Fechar e continuar retoma local e etapa.

Onboarding pode ser pulado, com efeito na confiança. Daily, justificativa, onboarding e interrupção usam a Videochamada V3 (`ui/videochamada_trabalho.gd` sobre `ui/videochamada_v3/`, candidata): palco inteiro, sem os botões globais do expediente, relógio parado durante a reunião (motivos `daily` e `reuniao`). Daily e conversa são obrigatórias: Encerrar fica desligado e o rodapé diz o motivo. Onboarding e call do colega pedem confirmação; confirmar vale a resposta de saída que já existe. O quadro e o Editor de Gambiarra são candidatos do Expediente V4: palco inteiro, cabeçalho único, indicadores oficiais, daily em faixa própria, três colunas e rodapé com as sete ações do expediente. O editor mostra o ticket real, evidência do catálogo, alternativas sem pré-seleção e Executar só depois da escolha. Voltar ao quadro preserva o desafio aberto. Distribuição inicial pendente impede abrir o expediente.

Não há hora extra. O expediente encerra no horário. Bloco novo precisa de 90 minutos livres. Retorno tardio termina no máximo às 23:00.

Colegas e chefes do catálogo de reunião declaram combinação com Paper Doll. Quem não tem paper doll completo, como o cabelo `baguncado` ou `cavanhaque` sem arquivo, continua no `BonecoDev`.

A pose padrão na sala é a frontal em pé do paper doll, com respiração. Se `PostoV1.preset_de` reconhecer a aparência, e a fase não for trajeto nem conversa, a sala mostra a estação no lugar da figura em pé. Isso inclui os 10 defaults legados e as geometrias V2 com cabelo e acessórios que têm arquivo. O proprietário aprovou o Posto de Trabalho V2 em 2026-12-19. Daily, justificativa, onboarding e interrupção continuam com o rosto frontal. Não há sprite de andar ou de café. A digitação existe só na estação.

## Releases, deploy e sustentação (ADR 0030)

Com `entregas_v1` ligada, o quadro abre **Release e sustentação**. Preparação, deploy, rollback e atividades complementares consomem tempo pelas regras do expediente. Se uma dessas ações cruzar a daily, o painel fecha e a ação continua depois da reunião. O painel pausa o relógio enquanto o jogador decide. Ver [entregas V1](entregas-v1.md).
