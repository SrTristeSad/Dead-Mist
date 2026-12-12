# Dead Mist

Sobrevivência 3D offline em Godot 4.3 ou superior. Base permanente, expedições procedurais através da névoa e chegada sempre no centro da região.

## Como testar
1. Baixe o repositório pelo botão Code > Download ZIP e extraia.
2. No gerenciador do Godot 4, importe o arquivo project.godot.
3. Abra o projeto e pressione F6 na cena principal ou F5 para jogar.

## Controles
WASD / setas: andar. E: coletar. F: atacar. P: plantar. R: regar. Q: comer. G: beber. F5: salvar durante o jogo (no editor, F5 inicia o jogo). Roda do mouse: zoom. Os botões da interface também acionam as interações; setas na interface permitem testar movimento por toque.

## Protótipo 0.2
- A base conserva alterações dos recursos e árvores plantadas. O salvamento guarda inventário, necessidades e tempo de jogo; ao reabrir, começa na base.
- A névoa da base abre uma nova expedição. Qualquer borda da expedição retorna à base. A região externa é descartada ao sair (decisão provisória).
- Recursos, tipos de região e quantidade de zumbis variam proceduralmente. A chegada no centro tem área livre.
- Árvores passam por quatro estágios. Regar uma vez aumenta a velocidade de crescimento em 18% a partir desse momento.
- Zumbis vagam, perseguem e atacam. Combate e coleta são ações de proximidade provisórias.
- Fome, sede, coleta de frutos e água.
- Sem multiplayer, servidor, assets comerciais ou plugins.

## Limitações
Os modelos são geometria provisória, não são assets Synty. O cenário ainda não tem casas pré-fabricadas, interiores decorados, armas visualmente equipáveis, agricultura de alimentos ou navegação avançada de zumbis. A câmera e a interface precisam de teste visual e ajuste em aparelhos reais. Ainda não há exportação Android configurada. A base conserva recursos, mas os zumbis são recriados a cada carregamento da região. Ao morrer, o jogador volta à base sem perder os itens (provisório).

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
