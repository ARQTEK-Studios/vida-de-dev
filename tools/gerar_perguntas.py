# Gera data/perguntas.json. A alternativa certa é sempre a primeira aqui; o jogo embaralha.
# tipo: "conceito" (saber) ou "fluxo" (o que fazer numa situação de trabalho)
# Distratores: plausíveis, no mesmo registro técnico e com comprimento parecido.
# Cada um erra por conceito vizinho, confusão comum, causa trocada, escopo errado,
# prática aceitável em outro contexto ou exagero de uma boa prática.
import json, sys

Q = []
def q(stack, nivel, tipo, enunciado, certa, erradas, explicacao):
    Q.append({"stack": stack, "nivel": nivel, "tipo": tipo, "enunciado": enunciado,
              "opcoes": [certa] + erradas, "explicacao": explicacao})

# ---------------- GERAL (vale para qualquer vaga) ----------------
G = "geral"
q(G, "junior", "conceito", "O que o git commit faz?",
  "Grava as mudanças preparadas no histórico local",
  ["Envia as mudanças preparadas para o repositório remoto",
   "Cria uma branch nova a partir do histórico atual",
   "Junta a branch atual com as mudanças já baixadas"],
  "O commit grava no repositório local. Para mandar ao servidor é o push.")
q(G, "junior", "conceito", "Qual a diferença entre git pull e git fetch?",
  "O fetch só baixa as mudanças; o pull baixa e junta na sua branch",
  ["O pull só baixa as mudanças; o fetch baixa e junta na sua branch",
   "Os dois só baixam; a junção na branch acontece depois, no push",
   "O fetch junta na branch; o pull só atualiza as referências remotas"],
  "fetch atualiza as referências remotas; pull faz fetch e depois merge ou rebase.")
q(G, "junior", "fluxo", "Primeiro dia na empresa e o projeto não roda na sua máquina. O que você faz?",
  "Lê o README, tenta o passo a passo e pergunta ao time mostrando o erro",
  ["Reinstala o runtime e as dependências, assumindo que o ambiente local está corrompido",
   "Espera o onboarding formal e evita mexer no repositório até a sessão marcada",
   "Copia a pasta do projeto de um colega e segue sem anotar o que falhou"],
  "Pedir ajuda com o erro em mãos e o que você já tentou economiza tempo de todo mundo.")
q(G, "junior", "conceito", "Numa sprint, o que é a daily?",
  "Uma reunião curta para alinhar o que foi feito, o que vem e os bloqueios",
  ["Uma reunião de status em que o time estima de novo as tarefas da sprint",
   "Um encontro para revisar o código entregue no dia anterior",
   "Uma cerimônia para o PO apresentar o andamento do roadmap"],
  "A daily deve ser curta e focada em bloqueios. Ao menos na teoria.")
q(G, "junior", "conceito", "O que é um code review?",
  "Outra pessoa revisa seu código antes de entrar na branch principal",
  ["O autor revisa o próprio código depois do merge na branch principal",
   "Uma checagem automática do pipeline que libera o código sem leitura humana",
   "Um pareamento em que se explica o código, sem pedir ajuste antes do merge"],
  "Revisão de código pega bugs cedo e espalha conhecimento no time.")
q(G, "pleno", "fluxo", "Você achou um bug grave no código de um colega na véspera da entrega. O que faz?",
  "Avisa o colega e o time com o passo a passo para reproduzir",
  ["Corrige em silêncio no próprio ramo e só comenta o bug ao colega depois da entrega",
   "Abre o chamado no quadro e espera o colega dono do código aparecer para tratar",
   "Pede para adiar a entrega sem mostrar ainda como o bug acontece"],
  "Bug compartilhado cedo e sem caça às bruxas é o mais barato de corrigir.")
q(G, "pleno", "conceito", "Para que serve um merge request (pull request)?",
  "Propor mudanças numa branch e discutir antes de juntar",
  ["Enviar a branch ao remoto para o CI publicar direto em produção",
   "Juntar duas branches locais sem passar pelo repositório compartilhado",
   "Registrar o commit na branch principal sem abrir discussão"],
  "É o lugar do review, dos testes automáticos e da conversa sobre a mudança.")
q(G, "pleno", "fluxo", "O PO pediu \"só um botãozinho\" no meio da sprint. O que você faz?",
  "Estima, mostra o impacto na sprint e decide com o time e o PO",
  ["Aceita o pedido e inclui na sprint, compensando o tempo depois",
   "Recusa o pedido de imediato, porque a sprint já foi planejada",
   "Implementa o botão e deixa o impacto para a retrospectiva"],
  "Escopo novo tem custo. Deixar visível evita sprint estourada e hora extra escondida.")
q(G, "pleno", "conceito", "O que é débito técnico?",
  "Atalhos no código que deixam mudanças futuras mais caras",
  ["Falhas conhecidas em produção que o time ainda não corrigiu",
   "Código legado estável, que por isso não deve ser alterado",
   "Horas extras combinadas para recuperar o atraso da sprint"],
  "Débito técnico tem juros: quanto mais tempo, mais caro mexer.")
q(G, "senior", "fluxo", "O time vive apagando incêndio e não entrega o planejado. Como sênior, o que você propõe?",
  "Medir de onde vêm os incidentes e reservar tempo da sprint para atacar as causas",
  ["Aumentar o plantão e o tempo de resposta, mantendo o mesmo volume de entregas",
   "Publicar só depois de um ciclo longo de testes manuais em homologação",
   "Redistribuir os incidentes entre as pessoas, sem mexer no planejamento"],
  "Dado na mão (origem dos incidentes) transforma reclamação em prioridade de backlog.")
q(G, "senior", "conceito", "Num pós-mortem de incidente, o objetivo principal é:",
  "Entender as causas e evitar que se repita, sem procurar culpado",
  ["Identificar o responsável técnico e registrar a falha no desempenho",
   "Documentar a linha do tempo para o cliente, sem mudar o processo",
   "Confirmar que o monitoramento avisou a tempo e encerrar o incidente"],
  "Pós-mortem sem culpa incentiva as pessoas a contarem o que realmente aconteceu.")
q(G, "senior", "fluxo", "Um júnior está travado há dois dias e não pediu ajuda. O que você faz?",
  "Chama para parear, entende o bloqueio e combina de ele pedir ajuda mais cedo",
  ["Espera o fim da sprint para ver se a tarefa anda com o material que ele já tem",
   "Reatribui a tarefa a outra pessoa e deixa o júnior numa atividade menor",
   "Envia a documentação do módulo e pede um relatório no fim do dia"],
  "Mentorar é parte do trabalho do sênior. Parear resolve o problema e ensina o caminho.")
q(G, "senior", "conceito", "O que é uma ADR (Architecture Decision Record)?",
  "Um registro curto de uma decisão de arquitetura, com contexto e consequências",
  ["Um diagrama atualizado da arquitetura, sem registrar o motivo da escolha",
   "Uma ata de reunião técnica com a lista de quem participou da conversa",
   "Um ticket de refatoração aberto depois que o código da decisão já mudou"],
  "ADR responde \"por que fizemos assim?\" anos depois, quando ninguém lembra.")
q(G, "senior", "fluxo", "O chefe quer reescrever o sistema inteiro do zero. Qual sua recomendação?",
  "Migrar por partes, substituindo módulos aos poucos com o sistema no ar",
  ["Reescrever o núcleo primeiro e só então religar o restante do sistema",
   "Congelar funcionalidades novas até a reescrita completa ficar pronta",
   "Trocar a linguagem e o framework, mantendo o mesmo desenho de módulos"],
  "Reescrita total é arriscada. Estrangular o legado aos poucos entrega valor no caminho.")

# ---------------- FRONT-END ----------------
F = "front"
q(F, "junior", "conceito", "Em HTML, qual tag é usada para um link?",
  "<a>", ["<link>", "<button>", "<nav>"],
  "A tag <a> com o atributo href cria links. A <link> é para CSS e afins.")
q(F, "junior", "conceito", "No CSS, o que o display: flex faz?",
  "Organiza os filhos em linha ou coluna com alinhamento flexível",
  ["Empilha os filhos em bloco e ignora o alinhamento entre irmãos",
   "Cria uma grade de linhas e colunas com áreas nomeadas",
   "Posiciona o elemento em relação à janela, fora do fluxo"],
  "Flexbox distribui e alinha elementos em uma direção.")
q(F, "junior", "conceito", "Em JavaScript, qual a diferença entre == e ===?",
  "O === compara valor e tipo; o == converte os tipos antes",
  ["O == compara valor e tipo; o === converte os tipos antes",
   "Os dois comparam o tipo; só o === ignora diferença de caixa",
   "O === compara a referência; o == compara só o conteúdo"],
  "Por isso 0 == \"0\" é true e 0 === \"0\" é false.")
q(F, "junior", "fluxo", "O botão funciona no seu navegador mas não no do cliente. Primeiro passo?",
  "Perguntar navegador e versão e reproduzir com o console aberto",
  ["Atualizar a biblioteca do botão e pedir para o cliente limpar o cache do navegador",
   "Republicar o front e tratar o relato como um caso isolado daquele navegador",
   "Trocar o botão por um link, que costuma se comportar igual em mais navegadores"],
  "Reproduzir o ambiente do usuário e olhar o console mostra o erro real.")
q(F, "junior", "conceito", "No React, o que é uma prop?",
  "Um valor que o componente pai passa para o filho",
  ["Um estado interno que o componente filho altera por conta própria",
   "Um evento que o filho dispara só quando o componente pai é montado",
   "Um estilo local aplicado pelo componente na primeira renderização"],
  "Props descem do pai para o filho e são só leitura no filho.")
q(F, "pleno", "conceito", "No React, quando o useEffect com array de dependências vazio roda?",
  "Uma vez, depois que o componente aparece na tela",
  ["A cada renderização, porque o array vazio não limita o efeito",
   "Só quando alguma prop muda, mesmo com o array de dependências vazio",
   "Antes da primeira pintura, para buscar os dados a tempo da tela"],
  "Com [] ele roda após a montagem (e a limpeza na desmontagem).")
q(F, "pleno", "conceito", "O que é CORS?",
  "Uma regra do navegador que controla requisições entre origens diferentes",
  ["Uma regra do servidor que criptografa o corpo das requisições HTTP",
   "Um cache do navegador que guarda respostas vindas de outras origens",
   "Um cabeçalho que autentica o usuário entre dois domínios distintos"],
  "O servidor precisa autorizar a origem com os cabeçalhos Access-Control-Allow-*.")
q(F, "pleno", "fluxo", "A tela de listagem trava com 10 mil itens. O que você tenta primeiro?",
  "Paginar ou virtualizar a lista para renderizar só o que aparece",
  ["Aumentar o tamanho da página e carregar os 10 mil itens de uma vez",
   "Guardar a lista inteira no estado e filtrar só depois de cada clique",
   "Trocar a lista por uma tabela, que o navegador costuma desenhar mais rápido"],
  "Virtualização desenha só os itens visíveis e resolve a maioria dos casos.")
q(F, "pleno", "conceito", "Por que usar a tag <button> em vez de uma <div> clicável?",
  "O botão já vem com foco, teclado e leitor de tela funcionando",
  ["A div clicável já recebe foco assim que ganha um evento de clique",
   "Não há diferença de acessibilidade se o visual dos dois for o mesmo",
   "O botão só é necessário quando o formulário precisa enviar os dados"],
  "Acessibilidade de graça: Tab, Enter, Espaço e o papel certo para leitores de tela.")
q(F, "senior", "conceito", "O que mede a métrica LCP (Largest Contentful Paint)?",
  "Quanto tempo o maior elemento visível leva para aparecer",
  ["Quanto tempo o primeiro byte da página leva para chegar ao navegador",
   "O tempo até a página responder ao primeiro clique ou toque do usuário",
   "O tamanho, em pixels, do maior arquivo carregado durante a página"],
  "LCP é uma das Core Web Vitals e mede a sensação de carregamento.")
q(F, "senior", "fluxo", "Três times mexem no mesmo front gigante e vivem quebrando o código uns dos outros. Proposta?",
  "Definir fronteiras claras: módulos com donos, contratos e testes, ou micro-frontends se fizer sentido",
  ["Exigir que uma única pessoa do time aprove todos os commits do front antes de cada merge",
   "Separar o repositório em três cópias independentes, uma para cada time, sem contrato comum",
   "Adotar uma biblioteca nova de componentes e congelar o código atual durante um ciclo inteiro"],
  "Fronteira e dono diminuem conflito. Micro-frontend é ferramenta, não obrigação.")
q(F, "senior", "conceito", "Qual a principal vantagem de renderizar no servidor (SSR)?",
  "Conteúdo chega pronto no primeiro carregamento, bom para SEO e telas lentas",
  ["O servidor envia só o JavaScript, e o navegador monta a página depois",
   "Dispensa cache e CDN, porque cada resposta já sai personalizada",
   "Reduz o trabalho do servidor, que deixa de montar o HTML da página"],
  "SSR melhora o primeiro conteúdo visível e a indexação, com custo no servidor.")

# ---------------- BACK-END ----------------
B = "back"
q(B, "junior", "conceito", "Qual verbo HTTP é usado para criar um recurso numa API REST?",
  "POST", ["GET", "PUT", "PATCH"],
  "POST cria, GET lê, PUT/PATCH atualiza e DELETE remove.")
q(B, "junior", "conceito", "O que significa o status HTTP 404?",
  "O recurso não foi encontrado",
  ["O servidor falhou ao processar o pedido",
   "O pedido foi aceito e ainda está em processamento",
   "O cliente não tem permissão para ver o recurso"],
  "4xx é erro de quem pediu. 5xx é erro do servidor.")
q(B, "junior", "conceito", "Em SQL, o que faz SELECT * FROM clientes WHERE ativo = true?",
  "Busca todas as colunas dos clientes ativos",
  ["Atualiza a coluna ativo de todos os clientes da tabela",
   "Apaga os clientes cuja coluna ativo está verdadeira",
   "Conta os clientes ativos, sem devolver as colunas"],
  "SELECT lê, WHERE filtra. Ninguém foi apagado. Desta vez.")
q(B, "junior", "fluxo", "Você rodou um UPDATE sem WHERE em produção. O que faz primeiro?",
  "Avisa o time na hora e ajuda a restaurar pelo backup",
  ["Roda o mesmo UPDATE de novo, agora com WHERE, para tentar corrigir as linhas",
   "Espera o próximo backup automático e só então avisa o restante do time",
   "Reinicia o banco, na expectativa de desfazer a transação já confirmada"],
  "Quanto antes o time souber, menor o estrago. Lição: transação e revisão antes de mexer em produção.")
q(B, "junior", "conceito", "Em Java, o que é uma NullPointerException?",
  "Tentar usar um objeto que é null",
  ["Tentar acessar um índice fora do tamanho da lista",
   "Uma falha de rede ao buscar um objeto remoto",
   "Estourar a pilha numa chamada recursiva sem fim"],
  "Clássico do Java. Optional e checagens ajudam a evitar.")
q(B, "pleno", "conceito", "O que é um índice num banco de dados?",
  "Uma estrutura que acelera buscas em uma ou mais colunas",
  ["Uma cópia da tabela usada só para backup e restauração",
   "Uma restrição que impede valores repetidos em qualquer coluna",
   "Um cache de consultas guardado na memória da aplicação"],
  "Índice acelera leitura e deixa escrita um pouco mais cara.")
q(B, "pleno", "conceito", "O que significa uma operação ser idempotente?",
  "Repetir a mesma chamada dá o mesmo resultado que fazer uma vez",
  ["A chamada só pode ser feita uma vez e depois passa a falhar",
   "A operação sempre cria um recurso novo a cada repetição",
   "O resultado muda a cada chamada, mesmo com os mesmos dados"],
  "Essencial com filas e retentativas: cobrar duas vezes o mesmo boleto não pode acontecer.")
q(B, "pleno", "fluxo", "A API está lenta e a tela mostra 20 consultas ao banco por requisição. O que você suspeita?",
  "Problema de N+1: uma consulta por item em vez de buscar tudo junto",
  ["Falta de índice na chave primária da tabela principal da listagem",
   "O pool de conexões está pequeno demais para vinte consultas",
   "A API serializa o JSON de forma síncrona e isso multiplica as idas"],
  "Buscar os relacionamentos de uma vez (join ou batch) resolve o N+1.")
q(B, "pleno", "conceito", "Para que serve uma fila de mensagens (SQS, RabbitMQ, Kafka)?",
  "Desacoplar sistemas e processar trabalho de forma assíncrona",
  ["Guardar o estado permanente da aplicação no lugar do banco",
   "Garantir que toda mensagem seja processada na hora, em ordem",
   "Substituir a API síncrona quando o cliente precisa da resposta já"],
  "Quem produz não precisa esperar quem consome. Picos viram fila em vez de erro.")
q(B, "senior", "conceito", "O que é uma DLQ (dead letter queue)?",
  "Uma fila para onde vão as mensagens que falharam várias vezes",
  ["A fila principal, lida antes de qualquer outra mensagem pendente",
   "Uma fila que descarta mensagens antigas sem registrar a falha",
   "O registro das mensagens entregues com sucesso ao consumidor"],
  "Ela evita que uma mensagem com problema trave a fila e permite investigar depois.")
q(B, "senior", "fluxo", "O pagamento chama um serviço externo que às vezes demora 30 segundos. Como proteger o sistema?",
  "Timeout, retentativa com espera crescente e circuit breaker",
  ["Esperar a resposta o tempo que o serviço externo precisar para concluir",
   "Tentar de novo na hora, sem limite, até o serviço externo responder",
   "Aumentar o pool de threads para absorver as esperas longas do pagamento"],
  "Sem timeout, threads presas derrubam o sistema inteiro em efeito cascata.")
q(B, "senior", "conceito", "No teorema CAP, durante uma partição de rede o sistema precisa escolher entre:",
  "Consistência e disponibilidade",
  ["Consistência e tolerância a partição",
   "Disponibilidade e baixa latência",
   "Atomicidade e isolamento"],
  "Com a rede partida, ou responde (pode estar desatualizado) ou espera (fica indisponível).")
q(B, "senior", "fluxo", "Um job de madrugada processa o mesmo pedido duas vezes de vez em quando. Qual correção?",
  "Tornar o processamento idempotente com uma chave única por pedido",
  ["Rodar o job só quando não houver outros processos ativos no servidor",
   "Aumentar o intervalo do job para reduzir a chance de repetir o mesmo pedido",
   "Gravar um lock em memória por pedido, que se perde se o processo reiniciar"],
  "Chave de idempotência transforma a segunda execução em nada.")

# ---------------- MOBILE ----------------
M = "mobile"
q(M, "junior", "conceito", "No React Native, qual componente mostra texto na tela?",
  "<Text>", ["<View>", "<TextInput>", "<p>"],
  "No React Native não existe HTML. Texto fica sempre dentro de <Text>.")
q(M, "junior", "fluxo", "O app funciona no emulador mas fecha no celular do QA. Primeiro passo?",
  "Ver o log do aparelho (Logcat ou console do Xcode) na hora do erro",
  ["Publicar a mesma build de novo, porque o emulador já passou no fluxo",
   "Pedir ao QA o modelo do aparelho e só então começar a olhar o código",
   "Desligar as animações do app para o aparelho parar de fechar a tela"],
  "O log do aparelho mostra a exceção real. Emulador não é celular de verdade.")
q(M, "junior", "conceito", "Por que não guardar senha em texto puro no armazenamento do app?",
  "Qualquer um com acesso ao aparelho ou backup consegue ler",
  ["O sistema apaga o arquivo local sempre que o aplicativo é atualizado",
   "A senha em texto puro ocupa mais espaço do que o mesmo valor em hash",
   "O armazenamento local recusa texto com caracteres especiais na senha"],
  "Use o armazenamento seguro do sistema (Keychain, Keystore) para dados sensíveis.")
q(M, "pleno", "conceito", "O que é deep link?",
  "Um link que abre uma tela específica dentro do app",
  ["Um link que abre só o site, mesmo com o aplicativo já instalado",
   "Um atalho na tela inicial que sempre abre a home do aplicativo",
   "Um endereço interno que navega só entre telas que já estão abertas"],
  "Deep links levam o usuário direto ao conteúdo, como um produto ou um pedido.")
q(M, "pleno", "fluxo", "A lista do app fica travando ao rolar. O que você verifica primeiro?",
  "Se está usando lista virtualizada (FlatList) e imagens otimizadas",
  ["Se o aparelho está no modo de economia de bateria durante a rolagem",
   "Se a lista precisa ser recarregada por completo a cada gesto de rolagem",
   "Se o tema escuro deixa o redesenho dos itens da lista mais lento"],
  "Renderizar tudo de uma vez e imagens gigantes são as causas mais comuns.")
q(M, "pleno", "conceito", "Por que apps pedem permissão (câmera, localização) na hora do uso?",
  "O usuário entende o motivo e aceita mais, e as lojas exigem justificativa",
  ["Pedir todas as permissões na instalação evita interromper o fluxo depois",
   "A permissão pedida na hora do uso reduz o consumo de bateria do aparelho",
   "As lojas recusam aplicativos que pedem permissão depois da tela de login"],
  "Contexto aumenta a aceitação. Pedir tudo no primeiro segundo é recusa garantida.")
q(M, "senior", "conceito", "O que é uma estratégia offline-first?",
  "O app funciona com dados locais e sincroniza quando a internet volta",
  ["O app só abre quando não há rede, para forçar o uso do cache local",
   "O app desliga a sincronização e trata o aparelho como fonte única",
   "O app guarda só a tela inicial e busca o restante sempre na rede"],
  "Bom para totens e lugares com sinal ruim. A parte difícil é resolver conflitos na sincronização.")
q(M, "senior", "fluxo", "Uma versão nova do app quebrou o login e metade dos usuários já atualizou. O que fazer?",
  "Desligar o recurso por feature flag ou corrigir pelo back-end enquanto sai a versão nova",
  ["Esperar a revisão da loja e não alterar o servidor até a versão nova da build sair",
   "Pedir que todos atualizem e manter o login quebrado nas versões anteriores do app",
   "Tirar o aplicativo da loja até a versão corrigida passar de novo pela revisão"],
  "App não tem rollback instantâneo. Feature flag e controle pelo servidor são a rede de segurança.")
q(M, "senior", "conceito", "Para detectar celular com root ou jailbreak, a ideia é:",
  "Proteger dados sensíveis em apps críticos, como os de banco",
  ["Impedir que o app rode em aparelhos com o sistema desatualizado",
   "Melhorar o desempenho, porque o aparelho modificado costuma ser mais lento",
   "Cumprir um requisito visual das lojas sobre a barra de status do sistema"],
  "Aparelho comprometido facilita interceptar dados. Apps financeiros costumam checar.")
q(M, "senior", "fluxo", "O app de banco precisa de login rápido sem perder segurança. Qual combinação?",
  "Biometria do sistema liberando um token guardado no armazenamento seguro",
  ["Guardar a senha no armazenamento comum do app e pedir só a digital",
   "Usar um PIN curto gravado no aplicativo, sem o cofre do sistema",
   "Manter a sessão aberta sem prazo, para não pedir o login de novo"],
  "A biometria não envia dado biométrico ao servidor: ela só libera a chave local.")

# ---------------- DEVOPS ----------------
D = "devops"
q(D, "junior", "conceito", "O que é um container (Docker)?",
  "Um pacote com a aplicação e tudo o que ela precisa para rodar igual em qualquer lugar",
  ["Uma máquina virtual completa, com sistema operacional próprio, kernel isolado e disco dedicado",
   "Um servidor físico reservado para executar uma única aplicação, sem compartilhar o hardware",
   "Uma imagem de disco da aplicação que só inicia no mesmo provedor de nuvem em que foi gerada"],
  "Fim do \"na minha máquina funciona\". Em tese.")
q(D, "junior", "conceito", "O que é CI (integração contínua)?",
  "Cada mudança é testada e construída automaticamente ao subir o código",
  ["O código segue para produção sozinho a cada commit na branch principal",
   "Uma revisão manual obrigatória antes de qualquer build do projeto",
   "Um ambiente de homologação atualizado só no encerramento da sprint"],
  "CI pega problemas cedo, a cada push.")
q(D, "junior", "fluxo", "O pipeline ficou vermelho depois do seu commit. O que faz?",
  "Abre o log da etapa que falhou e corrige antes de seguir",
  ["Roda o pipeline de novo, sem mudar o código, até a etapa passar",
   "Segue com o merge e deixa a correção para o próximo commit",
   "Desliga a etapa que falhou para o restante do fluxo continuar"],
  "Pipeline vermelho é aviso, não decoração. O log mostra onde quebrou.")
q(D, "pleno", "conceito", "Para que serve um rollback?",
  "Voltar para a versão anterior quando o deploy dá problema",
  ["Avançar para a próxima versão, pulando a que apresentou a falha",
   "Desfazer só o último commit, sem publicar de novo no ambiente",
   "Recriar o servidor do zero e reinstalar todas as dependências"],
  "Ter rollback rápido é o que deixa fazer deploy com frequência sem medo.")
q(D, "pleno", "conceito", "O que é infraestrutura como código (Terraform, CDK)?",
  "Descrever servidores e serviços em código versionado em vez de clicar no console",
  ["Programar a aplicação em código direto no servidor que já está em produção",
   "Comprar e configurar máquinas apenas pelo painel do provedor, sem descrever em código",
   "Guardar scripts de código soltos no servidor, sem histórico versionado das mudanças"],
  "Versionar a infraestrutura permite revisar, repetir e desfazer mudanças.")
q(D, "pleno", "fluxo", "O deploy de sexta às 18h quebrou produção. O que faz primeiro?",
  "Rollback para estabilizar e depois investiga com calma",
  ["Corrigir direto em produção e só então avisar o restante do time",
   "Esperar o próximo horário comercial para mexer no deploy quebrado",
   "Reiniciar os servidores e acompanhar se o erro desaparece sozinho"],
  "Primeiro estabiliza, depois investiga. E talvez repense o deploy de sexta às 18h.")
q(D, "senior", "conceito", "O que são SLI, SLO e SLA?",
  "Indicador medido, meta interna e compromisso com o cliente",
  ["Três níveis de severidade usados no plantão de incidentes",
   "Métricas de processador, memória e disco do mesmo servidor",
   "Três etapas do pipeline: construir, testar e publicar"],
  "Ex.: SLI latência, SLO 99% abaixo de 300 ms, SLA com multa se cair de 99,5%.")
q(D, "senior", "fluxo", "Alerta toca de madrugada toda noite e ninguém age. O que você muda?",
  "Revisa os alertas: só alerta o que exige ação, com runbook do que fazer",
  ["Aumenta o volume e a frequência do alerta para o plantão não ignorar",
   "Encaminha todos os alertas para um canal único, sem filtrar o ruído",
   "Troca o plantão para o horário comercial e mantém os mesmos alertas"],
  "Alerta que não exige ação vira ruído e esconde o problema de verdade.")
q(D, "senior", "conceito", "O que é deploy canário?",
  "Liberar a versão nova para uma parte pequena dos usuários antes de todos",
  ["Publicar a versão nova para todos os usuários e observar o primeiro dia",
   "Liberar a versão só no ambiente de homologação, sem chegar à produção",
   "Trocar o tráfego inteiro de uma vez e voltar se o monitoramento reclamar"],
  "Se der problema, só uma fatia pequena é afetada e o rollback é rápido.")
q(D, "senior", "fluxo", "A conta da nuvem dobrou de um mês para o outro. Como investiga?",
  "Olha o custo por serviço e por tag para achar o que cresceu",
  ["Troca de provedor de nuvem antes de comparar os itens da fatura",
   "Desliga os ambientes de desenvolvimento e espera a conta do mês baixar",
   "Pede ao financeiro o valor total, sem abrir o detalhe por recurso"],
  "Tags por time e projeto mostram de onde vem o custo.")

# ---------------- DADOS E IA ----------------
A = "dados"
q(A, "junior", "conceito", "Em SQL, para que serve o GROUP BY?",
  "Agrupar linhas para calcular totais por grupo",
  ["Ordenar as linhas pelo nome da coluna escolhida",
   "Filtrar as linhas antes de calcular qualquer total",
   "Remover linhas duplicadas sem calcular agregados"],
  "Ex.: SELECT cidade, COUNT(*) FROM clientes GROUP BY cidade.")
q(A, "junior", "conceito", "O que é um dashboard?",
  "Um painel com indicadores e gráficos para acompanhar números",
  ["Um quadro de tarefas usado para planejar o trabalho da sprint",
   "Uma planilha editável em que cada área lança os próprios dados",
   "Um relatório estático gerado uma vez e depois arquivado"],
  "Bom dashboard responde perguntas. Ruim, só enfeita a TV da sala.")
q(A, "junior", "fluxo", "O relatório de vendas mostra o dobro do esperado. Primeira suspeita?",
  "Linhas duplicadas por algum JOIN mal feito",
  ["O filtro da consulta incluiu o período anterior por engano",
   "A soma usou o valor bruto no lugar do valor líquido",
   "O painel mostrou a quantidade de pedidos no lugar do faturamento"],
  "JOIN com relação de um para muitos multiplica linhas sem ninguém perceber.")
q(A, "pleno", "conceito", "O que é ETL?",
  "Extrair dados das fontes, transformar e carregar no destino",
  ["Extrair os dados, testar o modelo e publicar no ambiente",
   "Enfileirar eventos, transmitir e registrar o log em tempo real",
   "Copiar a tabela inteira para o destino, sem etapa de transformação"],
  "É o caminho dos dados do sistema de origem até o data lake ou o dashboard.")
q(A, "pleno", "conceito", "Em aprendizado de máquina, o que é overfitting?",
  "O modelo decora os dados de treino e vai mal com dados novos",
  ["O modelo não consegue aprender nem os próprios dados de treino",
   "O modelo fica grande demais para caber na memória do servidor",
   "O treino mistura de propósito os dados de validação com os de teste"],
  "Por isso se separa treino e validação.")
q(A, "pleno", "fluxo", "O dashboard financeiro demora 40 segundos para abrir. O que você tenta?",
  "Pré-calcular os agregados e colocar cache nas consultas pesadas",
  ["Aumentar o tempo limite da consulta e manter o cálculo completo na abertura",
   "Carregar todos os gráficos em paralelo, sem alterar as consultas atuais",
   "Trocar o painel por uma exportação em planilha gerada no momento do acesso"],
  "Agregar antes e guardar em cache troca 40 segundos por 2.")
q(A, "senior", "conceito", "Num sistema com IA respondendo clientes, o que é RAG?",
  "Buscar documentos relevantes e passar ao modelo para ele responder com base neles",
  ["Treinar o modelo de novo, do zero, com os documentos internos da empresa antes de cada lote",
   "Pedir ao modelo uma resposta livre sobre o tema e só depois conferir as fontes citadas",
   "Guardar as conversas anteriores dos clientes e repetir a última resposta que ficou parecida"],
  "RAG ancora a resposta em fontes da empresa e reduz invenção.")
q(A, "senior", "fluxo", "O agente de IA do atendimento está gastando o dobro do orçamento de tokens. O que faz?",
  "Mede o custo por agente e por modelo, usa modelo menor onde dá e cache do que se repete",
  ["Troca todos os agentes pelo maior modelo disponível, para reduzir novas tentativas de resposta",
   "Corta o contexto no meio de cada conversa do agente, sem medir onde está o gasto de tokens",
   "Deixa o limite de tokens de cada agente estourar e renegocia o valor no fechamento do mês"],
  "Medir por agente mostra onde está o gasto. Nem toda pergunta precisa do maior modelo.")
q(A, "senior", "conceito", "Por que mascarar CPF e dados pessoais antes de mandar para um modelo de IA?",
  "Proteger dados sensíveis e cumprir a LGPD",
  ["Facilitar a leitura dos dados pessoais pelo modelo de linguagem",
   "Reduzir o custo de tokens de cada chamada com dados pessoais",
   "Cumprir uma regra de formatação do banco para dados pessoais"],
  "Dado pessoal só deve ir para onde for realmente necessário.")
q(A, "senior", "fluxo", "O modelo de recomendação piorou do nada em produção. Primeira hipótese?",
  "Os dados mudaram (drift) e o modelo ficou desatualizado",
  ["O servidor de inferência do modelo ficou sem memória disponível para o lote",
   "A API de recomendação passou a responder depois do tempo limite do modelo",
   "O catálogo novo ainda não foi indexado, e o modelo passou a devolver itens genéricos"],
  "Monitorar a distribuição dos dados de entrada avisa antes do estrago.")

for i, p in enumerate(Q):
    p["id"] = "%s_%s_%02d" % (p["stack"], p["nivel"], i)

out = sys.argv[1] if len(sys.argv) > 1 else "perguntas.json"
json.dump({"versao": 1, "perguntas": Q}, open(out, "w"), ensure_ascii=False, indent=1)
from collections import Counter
print(len(Q), Counter((p["stack"], p["nivel"]) for p in Q))
