# Berserk: Vale de Godo

RPG de ação HD-2D: sprites 2D em cenários 3D pixelados, com luz e sombra em tempo real. Feito na Godot 4.8.

![Combate nos Campos de Batalha](docs/gameplay.gif)

| Vale de Godo | Campos de Batalha |
|---|---|
| ![Forja iluminada à noite](docs/vale.jpg) | ![Guts enfrentando inimigos](docs/combate.jpg) |

> Projeto de fã, não oficial e sem fins comerciais. *Berserk* é obra de Kentaro Miura e pertence aos seus detentores de direitos. A arte foi gerada com apoio de IA.

## O que tem no jogo

- 18 regiões: um vale seguro, 10 áreas abertas com ondas de inimigos e 7 masmorras com chefe.
- Combate com espada, canhão, besta, rolamento e modo fúria.
- História em atos, missões, diário, equipamentos e progresso salvo.
- Três níveis de pixelização, alternados com `F2`.

## Da web para a Godot

O projeto começou como um [protótipo em TypeScript e Canvas 2D](https://github.com/lucassoneca/game-berserk), com motor próprio. Luz, profundidade e colisão feitas à mão encareciam cada região nova, então refiz o jogo na Godot.

## Organização

| Parte | Arquivos em `scripts/` |
|---|---|
| Conteúdo em dados | `StageDb`, `EnemyDb`, `QuestDb`, `LoreDb` |
| Construção dos cenários | `StageBuilder`, `ValleyBuilder`, `DungeonRun` |
| Personagens e combate | `Player3D`, `Enemy3D`, `EnemyProjectile3D`, `VfxManager3D` |
| Progresso e salvamento | `GameState` |
| Interface | `Hud`, `WorldMapPanel`, `JournalPanel`, `NarrativeOverlay` |

## Rodando

1. Instale a [Godot 4.8](https://godotengine.org/download) ou mais recente.
2. Importe o `project.godot` e pressione `F5`.

**Controles:** `WASD` mover · `Shift` correr · `Espaço` rolar · clique ou `J` atacar · `C` canhão · `K` besta · `Q` fúria · `E` interagir · `I` mochila · `L` diário · `M` mapa
