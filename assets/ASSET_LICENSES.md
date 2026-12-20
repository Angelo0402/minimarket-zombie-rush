# Minimarket — Licencias de assets (Arte/Mundo, bloques 2-3)

Fecha de verificación: 2026-12-19 (EST) / re-verificado 2026-12-20 UTC.
Regla: nada de pago, nada con login sin Angelo. Solo original o licencia libre verificada.
Bloque 2 fue documentación sin GIF; bloque 3 integra 7 zombies más con GIF de gameplay real.

## Integrado en el juego (PRUEBA, commits a374e8c + bloque 3)

### Polyy.AI — [FREE] 3D Zombies Pack
- Autor: Polyy.AI
- Fuente: https://polyyai.itch.io/3d-zombies-pack
- Licencia declarada en la fuente: **CC0 1.0 Universal** (public domain dedication,
  https://creativecommons.org/publicdomain/zero/1.0/). Uso comercial OK, sin atribución
  obligatoria, modificar/remixar OK. Texto completo en `assets/zombies/LICENSE-CC0.txt`.
- Caveat honesto: la página añade "Don't resell unmodified" (no revender los archivos
  crudos como pack propio). Eso no es CC0 puro, pero no afecta usarlos dentro del juego.
  No revender el pack tal cual.
- Pack: 16 zombies GLB, rig humanoide 52 huesos (nombres Mixamo), 5 anims c/u
  (Idle/Shamble/Drag/Reach/Attack), texturas PBR 1024px embebidas, glTF 2.0.
- Descarga bloque 3 (2026-12-19 EST): ZIP gratis de itch.io sin login ni pago
  ("3D Zombies Pack.zip", 79,674,946 bytes,
  SHA256 5695ead533d6590d69ae9b80b59172da61eb242adb6cb8133f2490edb8d054e5).
  El `LICENSE.txt` dentro del ZIP repite CC0 1.0 de Polyy.AI (mismo texto que
  `assets/zombies/LICENSE-CC0.txt`). Alturas/tris abajo salen del README del pack.
- Integrados (10 de 16), en `assets/zombies/`, pools por tipo en `main.gd`
  `character()`: walker 6, runner 2, brute 2, altura normalizada por tipo.

| Archivo | Modelo en la fuente | Tris | Alto | SHA256 |
|---|---|---|---|---|
| zombie_grocer.glb | Zombie Grocer | 15,317 | 1.85 m | 5242e8bcea18ea65e6bdffacff0aef3128aab9e308a03074beea4e46904eee71 |
| zombie_red_dress.glb | Zombie Red Dress | 9,650 | 1.65 m | ae770dce27b4e0607a65d41c6aaa242e3515de5201fdb07c9fcd964d58950caa |
| zombie_cop.glb | Zombie Cop | 11,437 | 1.80 m | 69cae47bd168b6d9e76bbe209de5bca2287e39b45df973a2e5beb85dd053440a |
| zombie_chef.glb | Zombie Chef | 7,584 | 1.85 m | 4fcea7105c76f017ffcb87309b2b5de028dd7f4f3798d668c1604b61f3d396cf |
| zombie_butcher.glb | Zombie Butcher | 9,586 | 1.85 m | 28321c2cf1a32056d37d0c6a6ca1e55dece24c80baa55f402e4eb6e8a210f02a |
| zombie_overalls.glb | Zombie Overalls | 7,809 | 1.25 m | b5b9038e624f3ac03aa5a2cd28c70df8f31e28713c58eb40e9a7476c6f1db3be |
| zombie_runner.glb | Zombie Runner | 8,126 | 1.80 m | 7a0e7c3c081fec80244268d162c9fcfb40f5fdaaa903dbda5d53fc3b8f8a30d3 |
| zombie_red_hoodie.glb | Zombie Red Hoodie | 12,888 | 1.30 m | c382e87760847303ccf45ee9a0e812dcdaf54800c797fafbda44c0497bd49494 |
| zombie_brute.glb | Zombie Brute | 10,477 | 1.95 m | 291b7819c417e6ce251459bac4a435d77895deb039f6a5348ae6e53efe67ab10 |
| zombie_bloater.glb | Zombie Bloater | 9,483 | 1.75 m | 994deb00a1321e9cc1f38daf959f16108b2ced6a8852ad01c96895555ebdbfd8 |

- No integrados todavía (6 de 16, misma CC0, quedan para otro bloque si Angelo
  quiere): Rotten Suit 7,310 tris, Ragged 11,176, Green Sweater 10,496,
  Office Clerk 13,033, Yellow Hoodie 19,839 y Bathrobe 18,917 (estos dos
  últimos pesados para horda móvil). Peso actual `assets/zombies/`: ~78 MB
  con texturas extraídas; comprimir texturas es del asiento Optimización.

- Las texturas `zombie_*_0.png` / `zombie_*_1.png` son las PBR extraídas por Godot de
  esos GLB; misma licencia CC0.
- Crédito opcional (no obligatorio por CC0): "Zombie models by Polyy.AI (itch.io), CC0."

## Descartado — no usar, no descargar

### Sketchfab laos Black Female Zombie (LAOMUSIC ARTS) — PAGO
- URL: https://sketchfab.com/3d-models/laos-black-female-zombie-898747fbdc1f4730a62a8d1d83a4566e
- No es gratis: sin "Download Free" ni licencia CC en Sketchfab; es vitrina de venta.
- Precio verificado fuera: **$190.00 USD en RenderHub**
  (https://www.renderhub.com/laomusic-arts/laos-black-female-zombie); también en
  ArtStation Marketplace con Standard License.
- Rigged (11,583 polys, 1.82 m) pero sin animaciones declaradas, pensado para render
  Arnold/Maya. Aun pagando habría que animarlo. **Descartado por precio.**

### Sketchfab tag codzombies — IP ajena
- URL: https://sketchfab.com/tags/codzombies
- Contenido típico: Juggernog, Ray Gun, Thundergun, Mystery Box, perk machines,
  Dempsey/Nikolai/Richtofen, rips declarados ("Ripped from Call of Duty: Black Ops I.
  Credits to Treyarch") con CC puesta por el uploader.
- Una CC del uploader no transfiere derechos de Activision/Treyarch que no tiene.
  **Todo el tag fuera** (regla Angelo: loop tipo CoD Zombies, arte/nombres originales).

## Shortlist Sketchfab libre (CC BY) — requiere login de Angelo, NO descargado

Sketchfab exige cuenta autenticada para descargar modelos libres
(https://help.sketchfab.com/en/articles/16152217-downloading-3d-models).
Sin login de Angelo no se baja nada. Si él descarga, que sea GLB/glTF (entra directo
en Godot 4) y se integra con crédito CC BY: título, autor, URL, licencia, cambios.

Orden por encaje Minimarket (verificado 2026-12-19):
1. **Zombie Hazmat — LxNazarov** — CC BY, 15.5k tris, animaciones Mixamo.
   https://sketchfab.com/3d-models/zombie-hazmat-49b3b4307f6a4d2386fdb02354158d04
2. **Lowpoly_zombie — churliaevyaroslav** — CC BY, 11.9k tris, rigged+animado Mixamo.
   https://sketchfab.com/3d-models/lowpoly-zombie-e550de538cf042fdb15bc71e78800863
3. **Cartoonish Low Poly Zombie — chaofrankj** — CC BY, 5.1k tris, rigged/animado.
   https://sketchfab.com/3d-models/none-69fbd58c6c9d45a397d1da6c8ce9a69e
4. **Super Low-poly Stylized Zombies (animated) — Jungle Jim** — CC BY, 13 zombies
   ~800 tris c/u. Ideal horda 60fps; estilo muy low-poly.
   https://sketchfab.com/3d-models/super-low-poly-stylized-zombies-animated-6c112bed707b4444864b606299f8b85a
5. **Low poly zombie 1 [Apocalypse | Rigged] — micaelsampaio** — CC BY, 1.2k tris, rigged.
   https://sketchfab.com/3d-models/low-poly-zombie-1-apocalypse-rigged-ba0232355d5c4f86aab3edc3cd5d7331

Descartados de la búsqueda con motivo: Oscar Creativo (141.5k tris + "All rights
reserved" contradice la CC), BConnolly (CC BY-NC: fuera si el juego se vende),
rips EDSR/CoD/DOOM (IP ajena), Zombie girl MATICS (2M tris, no game-ready).

Alternativa sin login ya integrada: Polyy CC0 (arriba). Vinish.dev zombies CC BY 4.0
sin login pero 60k–91k tris c/u: demasiado pesado para horda móvil, solo jefe si acaso.
https://vinish.dev/free-3d-models/zombies

## Props ambiente minimarket (bloque 4 Arte, PRUEBA)

### Poly Haven — modelos CC0
- Fuente: https://polyhaven.com (licencia: https://polyhaven.com/license —
  "every asset is CC0. Use it for anything, commercial included, with no
  attribution required"). Descargados 2026-12-19 EST vía API pública
  (https://api.polyhaven.com, md5 verificado por archivo contra la API).
- Formato: glTF 1k (diffuse 1024px; normal/ARM reducidos a 512px localmente
  para peso móvil — único cambio). Total en repo: 7.29 MB, 7 modelos.
- Integrados en `assets/props/`, colocados por `levels/cc0_props.gd`
  (8 interior + 9 exterior noche):

| Carpeta | Página | SHA256 (.gltf) |
|---|---|---|
| cardboard_box_01 | https://polyhaven.com/a/cardboard_box_01 | 6038bcc5bba5a08a5f6643a265977e37e3d14553e62981e144c33a89f10b78e1 |
| plastic_crate_01 | https://polyhaven.com/a/plastic_crate_01 | 42556fc8e39e5834ebf474dff79d4c0524fd3074be6c86c0c6704a10be8b3756 |
| wooden_crate_01 | https://polyhaven.com/a/wooden_crate_01 | fd9c6073acfc671e12b64666053f2805ae33aff5d3dbbcfe5c97c08c06644927 |
| metal_trash_can | https://polyhaven.com/a/metal_trash_can | ccdc55ecfe43db2174c9257891e92551882a874564bb9a7908cafc5268b46c0c |
| Barrel_01 | https://polyhaven.com/a/Barrel_01 | e084945dedd6a3379c6f3e97842cac89df7169797707e123a5e5b42c135d6888 |
| trashbag | https://polyhaven.com/a/trashbag | 22202e1ec48d924577584dce6751d5ab198fd7c0aee44602e9a7317b5b60a4a7 |
| korean_fire_extinguisher_01 | https://polyhaven.com/a/korean_fire_extinguisher_01 | 565f9e41909165c2bead24b722746e29ba55e8eb5e541f61fe0d1ef7e66d2ecf |

- Crédito opcional (no obligatorio por CC0): "Props by Poly Haven (polyhaven.com), CC0."

## Audio (referencia, ya documentado en su carpeta)
Créditos y licencias de audio viven en `audio/THIRD_PARTY_AUDIO.txt`,
`audio/RECORDED_AUDIO_CREDITS.txt`, `audio/LICENSE_kenney_rpg-audio.txt` y
`audio/voices/SOURCES.txt`. No todo el audio es CC0; retener esos archivos.
