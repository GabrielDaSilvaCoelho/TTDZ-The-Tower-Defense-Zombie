# Núcleo da Ruptura — primeiro protótipo

Abra `project.godot` no Godot 4 e pressione F6 ou F5.

- Clique em uma das seis posições e escolha um personagem para recrutar por 50 recursos.
- Clique novamente para melhorar por 40 recursos (máximo nível 3).
- Posições 1–4: ataques à distância. Posição 5: melee na rota inferior; posição 6: melee na rota superior.
- Espaço ou botão Iniciar onda: inicia o ataque seguinte.
- Reiniciar: começa uma partida nova.

O mapa é a versão aprovada. Todos os defensores e zumbis usam as spritesheets fornecidas, com transparência e quadros de 96×96 ou 128×128. Os zumbis são espelhados para avançar à esquerda. A cerca está integrada à imagem; os zumbis param nos pontos de combate das posições 5 e 6. Os defensores corpo a corpo começam com 120 de vida e recebem 12 de dano por golpe de zumbi. Enquanto bloqueiam sua rota, protegem totalmente a base. Cada melhoria acrescenta 40 à vida atual e máxima. Ao morrer, deixam de atacar e bloquear, exibem sua animação de morte e liberam a posição para novo recrutamento por $50. Quando o defensor morre, os zumbis avançam até o ponto marcado mais perto da cerca e só então atacam a torre. Durante esse avanço, não causam dano à base. Novos recrutas interceptam inimigos que ainda não passaram da sua posição. Não há colisões físicas, áudio nem salvamento nesta etapa.

O objetivo desta versão é validar posições, combate e progressão de ondas antes de adicionar arte e sistemas maiores.

Os zumbis chegam pela direita em alturas, intervalos e velocidades variados. Cada um converge para o setor do melee mais próximo (superior ou inferior). Cada melee ataca somente seu setor; atiradores podem atingir ambos. Círculos e números desaparecem nas posições ocupadas; clique no personagem para melhorar.

Nas posições 1–4, escolha entre três soldados e os Gangsters 1 e 3, todos com espera e disparo animados. Nas posições 5 e 6, escolha Cavaleiro, Samurai ou Lutador: cada ataque sorteia uma das três animações fornecidas. As animações mais longas terminam antes do próximo ataque.

As ondas misturam sete tipos de zumbi: os quatro urbanos, Wild Zombie, Zombie Man e Zombie Woman. Todos caminham, atacam e morrem com suas próprias animações; os três últimos também variam seus ataques. Os tipos mantêm o balanceamento inicial, com variação de velocidade entre inimigos.




Novos atiradores: Mago de Fogo, Mago de Raios, Mago Errante, Kitsune e Arqueiro Samurai. São dez opções à distância nas quatro posições elevadas. Os cinco novos usam projéteis próprios animados; magias e flechas aplicam dano ao chegar ao alvo. Preço e dano por nível seguem o padrão dos atiradores.
