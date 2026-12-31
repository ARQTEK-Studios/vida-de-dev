# Jogo

Vida de Dev é um simulador satírico de carreira, em pixel art, pensado para celular na horizontal. O jogador cria o personagem, escolhe pet, origem e região, muda para uma quitinete e usa o celular como menu.

O loop atual vai da candidatura ao expediente: Linkadão, teste, entrevista, proposta, contratação, deslocamento, daily, sprint e minigames. RPG Social, jornada flexível e banco de horas estão implementados com flags desligadas ([ADR 0034](../decisions/v1/0034-rpg-social-jornada-banco.md)). A negociação salarial também está implementada com flag desligada ([ADR 0035](../decisions/v1/0035-negociacao-salarial.md)). Salário, contas, saúde e confiança já alteram a partida. Freela, startup e contratar funcionários não estão implementados. Os ícones Mochila, Imóveis, Casa e AbreFácil aparecem desligados na grade. Contratos centraliza os vínculos profissionais; AbreFácil ocupa a antiga posição do aplicativo Expediente ([ADR 0027](../decisions/v1/0027-unificacao-contratos-e-expediente.md)).

Fins de jogo implementados: aposentadoria, burnout, AVC por estresse e falência.

O pet atual tem efeito diário de humor, estresse e energia, cuidado no app Saúde e o candidato de necessidades e comportamento. O sistema RPG de bônus, balões e decisões contextuais está só no ADR 0011, PROPOSTO. As habilidades jogáveis continuam as cinco stacks.

Textos em português do Brasil, curtos, sem empresas reais. A sátira fica em nomes inventados e na linha "Na prática" das vagas.

## Saúde V2

O app Saúde tem as abas Saúde, Autocuidado e Pet. As atividades existentes exigem confirmação e mantêm seus valores e o limite de uma vez por dia cada. As novas atividades estão indisponíveis até a aprovação do balanceamento. Ver [integração](../art/production/saude-v2-integracao.md).

## Responsabilidades e equipe (ADR 0040 e 0041, candidato)

Atividades e permissões por cargo contratado e gestão de uma equipe de NPCs no expediente, com flags desligadas. Ver [Responsabilidades e equipe](responsabilidades-equipe.md).

## Continuidade e energia (ADR 0039, candidato)

Lote corretivo com `continuidade_v1` desligada: ciclo contínuo do expediente, refinamento e consumo de energia por atividade. Ver [Continuidade do expediente](continuidade-expediente.md).
