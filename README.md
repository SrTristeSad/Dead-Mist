# Dead Mist

Sobrevivência 3D offline em Godot 4.3 ou superior. Base permanente, expedições procedurais através da névoa e chegada sempre no centro da região.

## Como testar
1. Baixe o repositório pelo botão Code > Download ZIP e extraia.
2. No gerenciador do Godot 4, importe o arquivo project.godot.
3. Abra o projeto e pressione F6 na cena principal ou F5 para jogar.

## Controles
WASD / setas: andar. E: coletar. F: atacar. P: plantar. R: regar. Q: comer. G: beber. F5: salvar durante o jogo (no editor, F5 inicia o jogo). Roda do mouse: zoom. Os botões da interface também acionam as interações; setas na interface permitem testar movimento por toque.

## Protótipo 0.10
- A base conserva alterações dos recursos e árvores plantadas. O salvamento guarda inventário, necessidades e tempo de jogo; ao reabrir, começa na base.
- A névoa da base abre uma nova expedição. Qualquer borda da expedição retorna à base. A região externa é descartada ao sair (decisão provisória).
- Recursos, tipos de região e quantidade de zumbis variam proceduralmente. A chegada no centro tem área livre.
- Árvores passam por quatro estágios. Regar uma vez aumenta a velocidade de crescimento em 18% a partir desse momento.
- Zumbis vagam, perseguem e atacam. Combate e coleta são ações de proximidade provisórias.
- Fome, sede, coleta de frutos e água.
- Sem multiplayer, servidor, assets comerciais ou plugins.

## Limitações
Os modelos são geometria provisória, não são assets Synty. O cenário ainda não tem casas pré-fabricadas, interiores decorados, armas visualmente equipáveis, navegação avançada de zumbis. A câmera e a interface precisam de teste visual e ajuste em aparelhos reais. Ainda não há exportação Android configurada. A base conserva recursos, mas os zumbis são recriados a cada carregamento da região. Ao morrer, o jogador volta à base sem perder os itens (provisório).

## Organização
scenes/ — entrada do jogo.
scripts/game.gd — sessão, transições, interação e salvamento.
scripts/zone.gd — geração de regiões.
scripts/player.gd / zombie.gd — entidades.
scripts/resource.gd — recursos e crescimento.
scripts/art.gd / fog.gdshader — visual provisório.
tests/ — testes de fumaça.

## Construção e fabricação (0.2)
B ativa/desativa construção; N troca piso/parede/porta; V gira; C coloca; T abre/fecha porta próxima. Prévia verde/vermelha indica disponibilidade. Paredes e portas exigem piso adjacente. Construções apenas na base, com persistência e colisão. O piso custa 3 madeira, parede 4 madeira, porta 5 madeira e 1 ferro.

1 fabrica machado (3 madeira, 2 pedra); 2 picareta (3 madeira, 3 pedra); 3 lança (4 madeira, 2 ferro). Ferramentas melhoram coleta/combate automaticamente; ainda não são exibidas na mão. Sem durabilidade nesta versão. Fome, sede e plantio anteriores preservados. Zumbis não atacam através de paredes, mas ainda não contornam obstáculos de forma inteligente.

## Atualizar no Windows
Feche o jogo e o Godot. Execute `ATUALIZAR.bat` na pasta que contém `project.godot`.
- Se você baixou o ZIP, o script usa o PowerShell do Windows para baixar a branch main, validar o projeto e copiar arquivos novos ou alterados. Não exige Git. Faz backup dos arquivos substituídos em uma pasta irmã e tenta restaurá-los se a cópia falhar. Arquivos locais extras não são removidos. O BAT em execução não é substituído; baixe uma nova cópia manualmente se o próprio atualizador mudar.
- Se você clonou com Git, o script exige a branch main e uma árvore de trabalho limpa, e aplica somente atualizações fast-forward, sem descartar alterações locais.
- Os salvamentos em `user://` (fora da pasta do projeto) não são modificados pelo atualizador. Não execute com o editor aberto. É necessária internet.

## Agricultura, cozinha e armazenamento (0.3)
- X alterna cenoura e batata; H planta o cultivo escolhido. E colhe plantas adultas. R rega árvores e cultivos (crescimento 18% mais rápido, uma única rega). Cenoura leva 70 s, batata 90 s e árvore 100 s de jogo. Plantas continuam crescendo durante expedições. O tempo não avança com o jogo fechado.
- Cenouras dão 3 alimentos e 2 sementes; batatas dão 3 tubérculos, que também podem ser replantados. Há plantas silvestres e 2 sementes de cenoura e 2 batatas iniciais.
- B/N/C permitem construir fogueira (3 madeira + 5 pedra) e baú (6 madeira + 1 ferro). K inicia o cozimento perto da fogueira (1 batata + 1 madeira), depois retira o alimento após 12 s. Q consome automaticamente um alimento disponível; batata crua não é consumida.
- Cada baú guarda até 60 unidades. L seleciona um item, J guarda até 5 unidades e U retira até 5. Conteúdos e preparo em andamento persistem na base. Não há deterioração, durabilidade ou limite de mochila nesta versão. Modelos de plantas e estações provisórios.

## Animais, caça e criação (0.4)
- Expedições podem ter galinhas e coelhos silvestres, que fogem quando percebem o jogador de perto e com visão livre. F ataca zumbis prioritariamente ou caça animais silvestres próximos. Galinha rende 1 carne; coelho 2. Não é possível atacar os domesticados nesta versão.
- M captura animal silvestre por 1 fruto (galinha) ou 1 cenoura (coelho). Ele será solto na base, em uma área livre. M perto de um domesticado alimenta por 180 segundos com o mesmo alimento. Criação limitada a 12, sem morte por fome; sem alimentação não produzem nem reproduzem.
- Galinhas fêmeas adultas alimentadas produzem 1 ovo a cada 45 segundos, até 4 acumulados; O coleta. Casais da mesma espécie alimentados, adultos e próximos podem ter filhotes a cada 120 segundos. Filhotes crescem em 90 segundos. Produção e reprodução avançam durante expedições, não com o jogo fechado. Animais capturados e filhotes sem espaço aguardam uma vaga na base.
- I alterna receitas (batata, carne, ovo); K inicia ou retira o preparo de 12 segundos. Q come alimentos prontos. Baús aceitam os novos itens. Carne assada recupera 45 de fome e ovo cozido 22. Modelos provisórios e movimento simples; cercados dedicados, ataques de zumbis aos animais, alimentação automática e abate de domesticados ainda não implementados. Valores são provisórios.

## Cercas, ruínas e comportamento (0.5)
- B/N/V/C: cerca (2 madeira) e portão (3 madeira + 1 ferro), sem piso obrigatório. T alterna portas e portões; estruturas bloqueiam movimento de jogadores, animais e zumbis. A posição da porteira aberta é conservada. Ainda não há atribuição de animais a um cercado; eles mantêm a área de pastagem anterior.
- Regiões externas podem ter até quatro casas/galpões abandonados, com dois interiores, paredes, janelas, portas abertas e uma caixa de saque por estrutura. O centro continua livre. Recursos comuns e spawns não se sobrepõem às ruínas. E recolhe saques e recursos se houver acesso livre. Não há teto fechado para preservar a visão isométrica.
- Zumbis detectam o jogador por linha de visão, lembram a última posição por cinco segundos e tentam desviar de obstáculos com sondas e direção de contorno persistente. Não é navegação global por navmesh, e labirintos podem travá-los. Ataques a construções e animais ainda não implementados. Arte provisória.

## Equipamentos e inventário (0.6)
- Z alterna equipamentos disponíveis; TAB abre/fecha a mochila com quantidades e seleção de equipamento. 1/2/3 fabricam e equipam ferramentas; E seleciona automaticamente o machado/picareta apropriado para coleta. F usa o item equipado. Modelos originais provisórios na mão e animações de golpe, coleta e disparo.
- Machado/picareta têm 40 usos; lança 35. Gastam durabilidade em impactos e quebram, podendo ser fabricados novamente. Salvamentos anteriores recebem durabilidade inicial. Mãos continuam permitindo coleta básica.
- Caixas de saque podem conter uma pistola fictícia e munição. Y inicia recarga de 1,4 s, cancelada se trocar de equipamento; F seleciona o zumbi visível mais próximo, ou animal silvestre, dentro do alcance. A arma não dispara sem alvo visível. Munição e estado de equipamento persistem. Sem recarga automática, sons, projéteis visuais, mira manual, dano localizado ou animações profissionais. O inventário não pausa o jogo e ainda não tem limite de mochila. Valores de balanceamento provisórios.

## Mouse e modelos externos (0.7)
- Clique esquerdo em zumbi/animal silvestre para atacar o alvo escolhido. Clique em árvore, pedra, ferro, frutos, planta ou caixa para coletar. Respeita alcance, tempo entre ações e obstáculos. Clique no terreno gira e executa golpe sem alvo com arma branca. E/F continuam funcionando. A mochila bloqueia cliques no mundo.
- Execute BAIXAR_MODELOS.bat uma vez para instalar modelos CC0 Kenney e Quaternius. Veja assets/README.md. O jogo carrega modelos disponíveis e mantém fallback. Não estão inclusos no ZIP do repositório. A integração de animações e orientação requer teste visual. O sobrevivente com equipamento ainda usa rig provisório.

## POLYGON Starter (0.8)
Execute INSTALAR_POLYGON.bat e selecione a pasta onde estão os ZIPs originais. Use Godot 4.6.2 ou superior para o Starter. Os assets Synty são locais e ignorados pelo Git: não os publique no repositório. O código prioriza personagens, árvores, rochas e caixas do Starter; o personagem usa poses procedurais simples no esqueleto e o zumbi é uma variante de material provisória. Sem os assets, mantém os modelos anteriores. O instalador também extrai os quatro pacotes FBX opcionais, mas não os integra à jogabilidade ainda. Casas e veículos do Starter foram identificados para uso posterior; os interiores existentes não foram substituídos. Validação visual e ajuste da pose/encaixe de ferramentas pendentes.

## Terreno e vegetação (0.9)
- Malha contínua triangulada, colisão correspondente e altura interpolada para posicionar recursos, zumbis e animais. Base plana para preservar construções antigas; expedições com relevo, trilhas, centro plano, transição suave para a névoa e áreas niveladas em torno das casas. Floresta morta e região rochosa adicionadas. A abundância continua variável.
- Com Starter instalado, uma das cinco peças de terreno POLYGON pode ser inserida em uma área livre da expedição, com o colisor original; a altura é amostrada a partir das faces da malha de colisão. Montanhas POLYGON no horizonte, árvores com variação de altura e árvores mortas nas regiões apropriadas. Sem assets, a malha procedural permanece funcional. A instalação corrige o caminho res://assets/Synty para res://Assets/Synty nos recursos de texto. Reexecute INSTALAR_POLYGON.bat mesmo se já instalou o pacote. O repositório continua sem os assets originais. A geração e o aspecto visual com os assets locais precisam de teste no Godot 4.6.2.

## Atmosfera, florestas e iluminação (0.10)
- Relógio global, um dia completo a cada 12 minutos reais, início às 08:00. Amanhecer, dia, entardecer e noite com transição de luz, cor ambiente, sombras solares e luz lunar. O relógio usa o tempo de jogo já salvo e não reinicia ao atravessar a névoa; não avança com o jogo fechado. A noite ainda permite ver o entorno. Não altera dano ou quantidade de zumbis.
- Névoa com cinco camadas, movimento em duas escalas, opacidade mais forte na borda e cor/largura que acompanham a iluminação. A transição de regiões continua no raio de 36. Não é névoa volumétrica; GL Compatibility permanece.
- Árvores de expedições são distribuídas em agrupamentos por ruído, com clareiras e trilhas mais livres. A geração tem fallback para não exigir que toda árvore esteja em um agrupamento. Grama renderizada por MultiMesh, reduzindo objetos e chamadas de desenho. A base e os recursos salvos continuam preservados.
- Tocha de base: selecione no modo construção (B/N/C), custo 2 madeira e 1 pedra; luz quente e chama pulsante, permanece acesa sem combustível nesta versão. Não se trata de tocha portátil. O relógio e valores de iluminação são provisórios. Teste visual com POLYGON instalado ainda necessário.

## Céu e clima (0.11)
- Execute ATUALIZAR.bat e INSTALAR_SKY.bat, escolhendo o ZIP original SIMPLE_Sky_SourceFiles(1).zip com o Godot fechado. Use Godot 4.6.2+ e aguarde a importação FBX. Os arquivos fonte não são incluídos no GitHub; permanecem em assets/synty_source/sky/. O jogo funciona sem o pacote, mantendo a cor de fundo e o clima procedural.
- Os seis modelos de nuvem e a cúpula são carregados quando importados, com a textura original. As nuvens movem-se pelo vento e ficam fora da área central para não encobrir o jogador. Chuva por MultiMesh (até 220 gotas), céu limpo, nublado, chuva e tempestade, transições de 18 s. A chuva altera luz ambiente e nevoeiro. O clima é calculado pelo tempo global e semente da base, não reinicia ao viajar nem ao carregar o jogo. Períodos de 100 s são provisórios; não há relâmpagos, trovões, poças, irrigação automática ou efeitos de frio. A câmera isométrica limita a visibilidade da cúpula. A integração FBX e a orientação visual precisam de teste local.

## Casas e veículos abandonados (0.12)
- O modelo de casa SM_PolygonApocalypse_Bld_House_01 do POLYGON Starter é usado como fachada distante. Como o pacote traz a casa inteira em uma malha, ao se aproximar ela é substituída pelo interior aberto já jogável, com móveis, entrada, colisões e saque. A troca tem histerese de 10/12 m. Não é um interior original da Synty. A geometria e os encaixes precisam de revisão visual.
- Carros abandonados SM_PolygonCity_Veh_Car_Small_01 aparecem próximos às trilhas em expedições, com maior frequência no bairro. O terreno sob eles é nivelado. Clique/E saqueia ferro, água, madeira e/ou munição, uma única vez por veículo na região atual. O veículo e sua colisão permanecem após saque. Não são dirigíveis, não podem ser desmontados e não há física de veículos nesta versão. Sem o Starter instalado, usa um modelo simplificado. A geração dos pontos não depende da presença dos assets.
- Os ZIPs Synty permanecem locais. Se já instalou o Starter, basta ATUALIZAR.bat. Os arquivos de assets não foram incluídos no GitHub público.

## Defesa do abrigo (0.13)
- Parede 90 PV, porta 65, cerca 45, portão 55. Zumbis causam 6 de dano por ataque à primeira defesa que obstrui um alvo próximo ou lembrado. Estruturas danificadas mostram PV e desaparecem ao chegar a zero. Tecla 4 repara a defesa danificada mais próxima em 25 PV por 1 madeira. Clique na estrutura mostra condição. Resistência é persistida e salvamentos antigos ganham PV máximos. Valores provisórios.
- Zumbis podem perseguir animais visíveis ou percebidos de perto atrás de uma defesa. Animais fogem de zumbis percebidos; mortes de animais domésticos removem o registro do rebanho e são salvas. Não há ataques à base quando o jogador está em expedição.
- Na base, reforços surgem perto da névoa com intervalo de 55–85 segundos e limite de 4 zumbis simultâneos, evitando o jogador e os animais. Se não houver espaço ou atingir o limite, tenta novamente após 15 segundos. Não há hordas nem navegação global; ataques e balanceamento precisam de teste em jogo.

## Quadriciclo (0.14)
- Uma expedição pode conter um quadriciclo avariado (chance inicial 40%, condicionado a espaço livre). Clique/E próximo para recuperá-lo com 5 ferros. Um único veículo próprio, tanque inicial de 25%. Modelo SM_Veh_QuadBike_01.fbx e textura do ZIP POLYGON QuadBike, instalado em assets/synty_source/quad/SourceFiles/ pelo INSTALAR_POLYGON.bat. Sem assets usa um quadriciclo provisório.
- 5 monta/desce, 6 abastece; WASD dirige com aceleração e velocidade maior que caminhar. Cada unidade de combustível recupera até 35% do tanque, encontrada em carros abandonados. Consumo por distância; para ao esgotar. Colisões aproximadas e câmera segue o veículo. Não há atropelamento, física real de suspensão, animação de rodas ou piloto sentado; o modelo do jogador fica oculto ao dirigir. Interações de combate, coleta e construção exigem descer.
- Dirigir pela névoa mantém o veículo e o desembarque central. Estacionado na base, permanece na posição. Como as expedições ainda são descartáveis, deixar o veículo em uma expedição ou recarregar o save o retorna à base (guincho abstrato, sem custo). O jogador continua reaparecendo no centro. Propriedade e combustível são salvos; balanceamento provisório e teste visual pendente.

## Arco e besta (0.15)
- O ZIP POLYGON BowAndCrossbow contém FBX/Rigged_Bow_Testing.fbx, Rigged_CrossBow_Testing.fbx, SM_Arrow_01.fbx e SM_Wep_Crossbow_Bolt_01.fbx, e Textures/Texture_01.png. Carregamento local via assets/synty_source/bow/, usando o INSTALAR_POLYGON.bat existente. Fallback de geometria se ausentes. Encaixe e orientação dos FBX são provisórios; não há animação original de corda integrada.
- A mochila oferece fabricação de arco e besta e lotes de cinco flechas/virotes com recursos fictícios do jogo. Z equipa, F/clique atira em alvo visível; arco consome uma flecha, besta requer Y para carregar um virote (1,8 s). Cada disparo usa durabilidade. Flechas e virotes encontrados também em caixas de suprimentos. Virote carregado persiste no save. Projéteis via segmento de colisão, podem bater em obstáculos e não atacam animais domésticos. Sem mira balística, gravidade ou recuperação das flechas nesta versão. Os valores de alcance, custo, dano e velocidade são provisórios.

## Bancada e evolução de ferramentas (0.16)
- Construa a bancada na base (B, N até Bancada, C), custo 8 madeira e 3 ferro. Clique na bancada ou abra TAB perto dela. A mochila tem rolagem para acomodar os novos controles. Fabricação básica permanece disponível fora da base.
- Machado e picareta têm dois níveis. Melhoria custa 2 madeira e 3 ferro, aumenta durabilidade máxima de 40 para 60 e potência de coleta de 2 para 3. Preserva o desgaste absoluto, sem reparo gratuito. Reparo custa 1 madeira e 1 ferro e recupera até metade da durabilidade máxima. Reparo e melhoria exigem bancada próxima e ferramenta selecionada. Ferramentas totalmente quebradas ainda são perdidas; a melhoria desaparece com elas. Níveis são salvos e saves antigos começam no nível 1. Combate permanece inalterado. Valores provisórios; a bancada usa geometria procedural.

## Manejo dos animais (0.17)
- Novo comedouro na base, custo 4 madeira e 2 pedra; capacidade de 20 alimentos compartilhados. Clique ou use 7 próximo ao comedouro para guardar/retirar lotes de até 5 frutos ou cenouras. A reserva fica salva junto às construções. O enchimento aparece no modelo procedural.
- Animais domésticos com fome, sem perigo imediato, podem consumir uma unidade do alimento adequado em comedouros a até 4 m e sem obstáculo no caminho. A alimentação dura 180 s como antes. A cada segundo, a produção e reprodução existentes são atualizadas antes do abastecimento automático para preservar os ciclos de ovos. Comedouros funcionam automaticamente apenas enquanto o jogador está na base.
- O painel permite definir a posição atual de um animal doméstico próximo como seu lar; o animal não é teleportado. Use as cercas/portões existentes para delimitar o cercado. A regra de retorno ao lar continua com raio de 3 m quando não está fugindo. Não há cercado mágico nem teleporte. Não foram adicionados sede dos animais, bebedouros, novas espécies ou navegação de longa distância. Valores provisórios e teste visual local pendente.

## Bebedouros e chuva (0.18)
- Correção da falha de compilação do teste 0.17: nome duplicado feed_bag. Novo bebedouro construível (3 madeira, 4 pedra), capacidade 16 águas, painel pela tecla 8 ou clique. Transferência de até 4 unidades entre mochila e reserva. Água visível no modelo procedural. Reutiliza o item água já existente; não há qualidade ou tratamento nesta versão.
- Animais domésticos bebem automaticamente quando sem hidratação, próximos a 4 m e com caminho visual livre. Uma unidade hidrata por 240 s. Casal hidratado recebe intervalo de reprodução 20% menor após reprodução; sede não mata nem impede a produção antiga. Saves antigos funcionam sem campo water_until. Chuva acumula 1 unidade por 22 s de intensidade máxima, proporcionalmente à intensidade, limitada à capacidade. Chuva e consumo nos bebedouros são simulados somente enquanto o jogador está na base. Valores provisórios; não há verificação de cobertura de telhado. Alimentação e reprodução anteriores preservadas.

## Vacas e porcos (0.19)
- Expedições podem conter bovinos e porcos, com menor frequência que galinhas e coelhos. Captura e alimentação reutilizam M e o comedouro; vacas consomem cenoura, porcos batata. Comedouro aceita batatas dentro da capacidade existente. Modelos low-poly procedurais próprios, quatro patas animadas e colisões adaptadas à espécie e idade. Não são modelos POLYGON importados.
- Bovinos amadurecem em 180 s, porcos em 120 s; intervalos de reprodução de 240 e 150 s, respectivamente, com bônus de hidratação existente. Fêmeas bovinas adultas alimentadas e hidratadas produzem leite a cada 60 s, até 3 unidades por animal, recolhidas pela tecla O (também coleta ovos). Leite armazenável e consumível pela tecla Q, recupera 18 de fome e 12 de sede. Produção simplificada, sem exigir parto ou simular lactação real. Sem deterioração de leite nesta versão. Os limites da criação e compatibilidade dos saves são mantidos. Valores provisórios; teste visual local pendente.

## Cachorro companheiro (0.20)
- Cachorros podem aparecer em expedições (5% dos sorteios de espécie, condicionado ao espaço livre). Use M perto de um cachorro e uma carne assada para domesticar; limite de um, dentro do limite total da criação. Ele entra imediatamente em modo companhia e acompanha transições pela névoa. Mantém vida e alimentação no salvamento.
- Na base, aproxime-se do cachorro e pressione 9 para alternar entre companhia e guarda na posição atual. O cão em guarda fica na base durante expedições. Alimentação manual com M ou pelo comedouro abastecido com carne assada. Comida dura 180 s; sede usa bebedouros existentes. O cão alimentado reage a zumbis próximos visíveis e protege sua área; não ataca animais domésticos. Zumbis continuam podendo feri-lo. Sem reprodução canina nesta versão.
- Modelos low-poly procedurais, animação de quatro patas e cauda; navegação local reutiliza o sistema de desvio, sem navmesh. O cão acompanha a pé (pode ficar para trás do quadriciclo), reaparece junto ao jogador ao atravessar a névoa. Valores e visual provisórios. Sem som de latido ou recuperação médica específica.

## Som ambiente e efeitos (0.21)
- Sons procedurais originais gerados localmente como WAV mono, 22.05 kHz. Vento e chuva em loop, intensidade segue clima; passos por distância percorrida, variante molhada em chuva, sons de coleta, construção, porta e vocalizações aproximadas dos cinco animais. Oito vozes 3D reutilizáveis e dois canais de ambiente. Listener próximo do jogador. Sem rede, sem arquivos de terceiros. Efeitos são placeholders sintéticos, não gravações realistas; não foram adicionados música, motor, sons de combate ou trovões.
- F10 ou botão Áudio: volume geral, ambiente e efeitos; valores salvos junto ao jogo (ao fechar painel, salvar ou autosave). Teste automatizado desativa reprodução mas verifica recursos e configurações. Não há validação auditiva local nesta versão.
- Para substituir um efeito, coloque um WAV/OGG licenciado com o nome exato em assets/audio/ antes de abrir Godot. Nomes e regras em assets/audio/README.md. Sem arquivo externo, o som procedural continua disponível.
