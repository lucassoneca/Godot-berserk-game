# Pasta de Modelos 3D Rigados (.glb) — Berserk 3D Total

Coloque aqui o primeiro personagem exportado do Tripo / Meshy / Mixamo:
- `guts.glb` — modelo principal (malha + textura + esqueleto Mixamo + clipes `idle`, `walk`, `run`, `roll`).

Se exportar clipes de animação em arquivos GLB separados (ex.: baixados do Mixamo),
coloque-os em `assets/characters/anims/` (ex.: `idle.glb`, `walk.glb`, `run.glb`, `roll.glb`, `attack.glb`):
o script `scripts/PlayerRig3D.gd` carrega e mescla tudo automaticamente no `AnimationTree`!

Importante no export:
- Pose neutra (A-pose ou T-pose), sem arma na mão e sem capa longa rígida.
- Remesh entre 10k e 30k faces.
- Clipes de locomoção marcados como **In Place** (o código do Godot move o `CharacterBody3D`).

