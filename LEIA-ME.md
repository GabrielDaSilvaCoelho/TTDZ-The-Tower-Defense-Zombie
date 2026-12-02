# Núcleo da Ruptura

Projeto de defesa contra ondas de zumbis feito no Godot 4.7. Abra `project.godot` e execute com F5. A cena inicial é `scenes/menu_scene.tscn`.

## Como jogar

- Abra a loja clicando no mercador à esquerda. Escolha um defensor e clique em uma posição vazia.
- As quatro posições elevadas são para atacantes à distância. As duas posições da rua são para combatentes corpo a corpo.
- Inicie a onda pelo botão ou pela tecla Espaço. Os defensores atacam automaticamente.
- Use a loja para evoluir ataque, alcance e velocidade de tiro dos atiradores, ou ataque, vida e resistência dos combatentes corpo a corpo.
- Proteja a vida da base. Zumbis derrotados dão recursos; um chefe aparece a cada duas ondas. Os quatro chefes surgem em ordem embaralhada.
- O tutorial interativo explica a primeira partida. O menu de pausa reúne instruções e configurações.

## Pastas

- `scenes/`: menu e partida.
- `scripts/core/`: combate, ondas, economia e áudio.
- `scripts/ui/`: interface, loja, instruções e indicadores.
- `scripts/environment/`: movimento da fumaça e do cenário.
- `shaders/`: efeitos visuais do cenário e da interface.
- `assets/defenders/`: sprites dos personagens à distância e corpo a corpo.
- `assets/enemies/`: sprites dos zumbis e dos quatro chefes.
- `assets/environment/`, `assets/npc/`, `assets/ui/`, `assets/tutorial/`, `assets/audio/`, `assets/fonts/`: demais recursos do jogo.
- `tests/`: verificações automatizadas do projeto.
- `dev/`: imagens e registros gerados durante o desenvolvimento; não são necessários para executar o jogo.

Para conferir os chefes pelo terminal, execute o Godot com `--headless --path . --script res://tests/test_bosses.gd`.
