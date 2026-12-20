# Minimarket — Licencias de assets (Arte/Mundo, bloque 2)

Fecha de verificación: 2026-12-19 (EST) / re-verificado 2026-12-20 UTC.
Regla: nada de pago, nada con login sin Angelo. Solo original o licencia libre verificada.
Sin GIF: este bloque es documentación, no integración nueva (regla: solo gameplay real).

## Integrado en el juego (PRUEBA, commit a374e8c)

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
- Integrados (3 de 16), en `assets/zombies/`:

| Archivo | Modelo en la fuente | Tris (fuente) | SHA256 |
|---|---|---|---|
| zombie_grocer.glb | Zombie Grocer | 15.3k | 5242e8bcea18ea65e6bdffacff0aef3128aab9e308a03074beea4e46904eee71 |
| zombie_red_dress.glb | Zombie Red Dress | 9.7k | ae770dce27b4e0607a65d41c6aaa242e3515de5201fdb07c9fcd964d58950caa |
| zombie_cop.glb | Zombie Cop | 11.4k | 69cae47bd168b6d9e76bbe209de5bca2287e39b45df973a2e5beb85dd053440a |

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

## Audio (referencia, ya documentado en su carpeta)
Créditos y licencias de audio viven en `audio/THIRD_PARTY_AUDIO.txt`,
`audio/RECORDED_AUDIO_CREDITS.txt`, `audio/LICENSE_kenney_rpg-audio.txt` y
`audio/voices/SOURCES.txt`. No todo el audio es CC0; retener esos archivos.
