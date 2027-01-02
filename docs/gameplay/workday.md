# Expediente

Cena `scenes/trabalho/trabalho.tscn`. `core/trabalho.gd` guarda a jornada.

## Entrada unificada (ADR 0027)

Contratos → **Abrir expediente**, casa → **Trabalhar**, o convite automático do relógio e as ações de expediente da Agenda abrem `ui/entrada_trabalho.gd`. As consultas e ações por id ficam em `core/entrada_trabalho.gd`. O botão Trabalhar aparece mesmo sem contrato e, nesse caso, orienta a procurar vagas no Linkadão. Sem expediente disponível, o modal informa o próximo horário.

O convite remoto aparece 30 **minutos de jogo** antes do início (30 s reais no ritmo normal, 20 s no rápido, 10 s no máximo). O presencial aparece 120 minutos de jogo antes. O modal pausa o relógio e bloqueia o fundo até a decisão. Na casa, confirmar o remoto anda até a mesa e o presencial anda até a porta, inclusive quando o convite veio do relógio. Só então a cena do expediente abre. **Agora não** usa a regra existente `adiar_entrada`: o relógio volta, o convite não se repete no dia e a entrada manual continua possível, com as consequências existentes de atraso e falta. `ui/convite_daily.gd` cuida somente da daily.

A cena guarda o id do contrato durante o expediente. Retomar uma viagem ou um expediente em andamento, e entrar na daily, continuam abrindo a cena existente. A partida mantém um vínculo por vez.

## Jornada

Escalas explícitas 7h–16h, 8h–17h e 9h–18h são respeitadas. Texto flexível usa 9h–18h. Híbrido: escritório segunda, quarta e sexta; remoto terça e quinta. O despertar pode antecipar até 2 horas a entrada presencial.

Fases incluem pronto, trajeto, aguardando, justificativa, onboarding, daily, quadro, desafio, interrupção, retorno e concluído. Em trânsito ou no escritório não dá para dormir nem aceitar outro emprego. Fechar e continuar retoma local e etapa.

Onboarding pode ser pulado, com efeito na confiança. Daily, justificativa, onboarding e interrupção usam a Videochamada V3 (`ui/videochamada_trabalho.gd` sobre `ui/videochamada_v3/`, candidata): palco inteiro, sem os botões globais do expediente, relógio parado durante a reunião (motivos `daily` e `reuniao`). Daily e conversa são obrigatórias: Encerrar fica desligado e o rodapé diz o motivo. Onboarding e call do colega pedem confirmação; confirmar vale a resposta de saída que já existe. O quadro e o Editor de Gambiarra são candidatos do Expediente V4: palco inteiro, cabeçalho único, indicadores oficiais, daily em faixa própria, três colunas e rodapé com as sete ações do expediente. No cabeçalho do quadro, os valores de energia e estresse têm rótulos visíveis "Energia" e "Estresse" (14 px, segunda linha do cabeçalho) com `tooltip_text` e `accessibility_name`. O editor mostra o ticket real, evidência do catálogo, alternativas sem pré-seleção e Executar só depois da escolha. Voltar ao quadro preserva o desafio aberto. Distribuição inicial pendente impede abrir o expediente.

Com `jornada_flexivel_v2` desligada, não há hora extra e o expediente encerra no horário. Com a flag ligada, o jogador escolhe encerrar ou continuar; só o trabalho depois do fim vira hora extra. Ver [RPG Social e jornada](rpg-social-jornada.md). Bloco novo precisa de 90 minutos livres. Retorno tardio termina no máximo às 23:00.

Colegas e chefes do catálogo de reunião declaram combinação com Paper Doll. Quem não tem paper doll completo, como o cabelo `baguncado` ou `cavanhaque` sem arquivo, continua no `BonecoDev`.

A pose padrão na sala é a frontal em pé do paper doll, com respiração. Se `PostoV1.preset_de` reconhecer a aparência, e a fase não for trajeto nem conversa, a sala mostra a estação no lugar da figura em pé. Isso inclui os 10 defaults legados e as geometrias V2 com cabelo e acessórios que têm arquivo. O proprietário aprovou o Posto de Trabalho V2 em 2026-12-19. Daily, justificativa, onboarding e interrupção continuam com o rosto frontal. Não há sprite de andar ou de café. A digitação existe só na estação.

## Sprint de cinco dias corridos (ADR 0033)

Novas sprints duram cinco dias corridos, incluindo fins de semana e feriados. O contrato define os dias de trabalho, e a capacidade considera jornada, reuniões, almoço e reserva para release. Sprints anteriores terminam no calendário original. Ver [sprint de cinco dias](sprint-cinco-dias.md).

## Releases, deploy e sustentação (ADR 0030)

Com `entregas_v1` ligada, o quadro abre **Release e sustentação**. Preparação, deploy, rollback e atividades complementares consomem tempo pelas regras do expediente. Se uma dessas ações cruzar a daily, o painel fecha e a ação continua depois da reunião. O painel pausa o relógio enquanto o jogador decide. Ver [entregas V1](entregas-v1.md).

## Eventos dinâmicos e incidentes (ADR 0031)

Com `eventos_v1` ligada, o expediente gera até 2 eventos por dia, com intervalo de 120 minutos, além da daily. O botão **Eventos** do quadro abre a lista e o histórico. Decisões obrigatórias congelam o relógio. Ver [eventos V1](eventos-v1.md).

## Continuidade e energia (ADR 0039, candidato)

Com `continuidade_v1`, o quadro vazio mostra uma ação contextual para deploy, recuperação, incidente ou refinamento. Cards e botões mostram o custo de energia. Quando falta energia, uma única mensagem aparece no quadro e os itens bloqueados mostram cadeado e tooltip. Ver [Continuidade do expediente](continuidade-expediente.md).
