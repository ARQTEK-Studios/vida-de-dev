# ADR 0027 — Unificação de Contratos e Expediente

| Campo | Valor |
|---|---|
| Identificador | ADR-0027 |
| Data | 2026-12-27 |
| Versão de destino | V1 |
| Status da decisão | CONFIRMADA pelo pedido do proprietário |
| Status de execução | CANDIDATA A ACEITE VISUAL/FUNCIONAL |
| Aceite visual | PENDENTE |
| Relacionados | [0004](../0004-celular-menu.md), [0017](0017-recrutamento-entrevista-e-estagio.md), [0024](0024-hud-e-controle-temporal.md), [0025](0025-expediente-v2.md) |

## Contexto

O celular tinha dois aplicativos para o trabalho: Contratos mostrava o vínculo e Expediente abria a jornada. A casa e o convite automático também iniciavam o expediente por caminhos próprios.

## Decisão

Contratos (`empregos`) é o aplicativo central dos vínculos profissionais e mantém o layout aprovado do Contratos V2. A aba se chama **Meus contratos**, e o cabeçalho mostra a remuneração mensal contratada total. O ícone Expediente saiu da navegação. AbreFácil passou da segunda página para essa posição e continua indisponível, como os outros aplicativos futuros. As rotas antigas `trabalho` e `expediente` abrem Contratos.

`ui/entrada_trabalho.gd` é o controlador único, instalado pelo `Game`. Contratos → Abrir expediente, casa → Trabalhar, o relógio e as ações de expediente da Agenda usam esse controlador. `core/entrada_trabalho.gd` consulta e revalida disponibilidade, contrato, pontualidade e modalidade pelo id do contrato, delegando a `Trabalho` e `Transporte`. A cena do expediente guarda o id durante toda a jornada e bloqueia ações se o vínculo mudar.

| Acesso anterior | Acesso atual |
|---|---|
| Ícone Expediente do celular | Contratos → Abrir expediente |
| `Celular.abrir_app("trabalho")` e `selecionar_app("trabalho")` | Contratos |
| Contratos → Abrir expediente | Modal unificado do contrato selecionado |
| Casa → Trabalhar | Modal unificado |
| Convite automático em `ui/convite_daily.gd` | Modal unificado |
| Agenda → iniciar ou abrir expediente | Modal unificado |
| Retomada de viagem, escritório ou daily | Cena existente do expediente |

## Horários e modalidades

`Trabalho.JANELA_ENTRADA = 30` são **minutos de jogo** antes do início. Correspondem a 30 segundos reais no ritmo normal, 20 no rápido e 10 no máximo. O convite remoto aparece nessa abertura. O presencial recebe o convite 120 minutos de jogo antes; o domínio continua permitindo sair para o escritório antes desse aviso, até o fim do expediente. Híbrido usa escritório na segunda, quarta e sexta e remoto na terça e quinta, ou remoto quando há home office autorizado para o dia.

Remoto inicia o fluxo existente. Presencial mostra os transportes com tempo, custo, energia e chegada prevista. O sinal `entrada_confirmada(contrato_id, destino)` informa `"mesa"` ou `"porta"` para futuras animações; nenhuma animação nova foi implementada.

## Pausa e cancelamento

O modal escurece o fundo, bloqueia ações e prende o foco. Usa a pausa automática `entrada_modal`, além da pausa `expediente` existente. Ao fechar, remove somente a própria pausa e mantém a velocidade escolhida.

**Agora não** reutiliza `Trabalho.agir("adiar_entrada")`: grava `jornada.entrada_adiada`, libera o relógio e não repete o convite naquele dia. O jogador ainda pode entrar manualmente. Atraso, falta e demais consequências continuam sendo os de `Trabalho`. Esc fecha o modal da mesma forma; na seleção de transporte, Esc volta à tela anterior.

## Limites

A partida continua com um vínculo por vez. A interface lista todos os contratos disponíveis sem limite fixo e informa sobreposição de horários sem penalidade. A seleção entre várias empresas foi verificada com contextos adicionais em memória (`contextos_adicionais`), que a partida não preenche. Empregos simultâneos jogáveis exigem aprovação, schema novo e regras por contrato.

Economia, progressão e schema do save (16) não mudaram. O contexto `Game.contrato_expediente` é temporário; ao carregar, é derivado do vínculo atual.

O arquivo antigo `scenes/celular/app_trabalho.gd` ficou sem uso no jogo ativo e permanece apenas porque a cópia de rollback `referencia/celular/v3_rollback/scenes/celular.gd` ainda o referencia.

## Alternativas

Manter os dois aplicativos preservaria a duplicação. Criar múltiplos vínculos persistentes mudaria o save e regras de vários sistemas sem aprovação.
