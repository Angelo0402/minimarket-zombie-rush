# Ronda 01/30 — Silueta del personaje
**Estado: implementación y QA nativo aprobados. GIF y Galaxy pendientes.**

- Redondeé y uní mejor cara, hombros, mangas y chaqueta del personaje original. Conserva el estilo pixelado, 15 huesos, 14 piezas animables y 20 combinaciones de personaje/vestuario.
- Desde el menú real: caminar a 3.75 m/s, correr a 5.25 m/s, girar la cámara sin mover al personaje, dash con reja cerrada, fogonazo/retroceso, recarga y flinch de golpe real. No cambiaron velocidades ni daño. Vestuario persiste en el minimarket y Mercer.
- Sólo cambió un archivo de arte, `levels/hero_original_visual.gd`. Este bloque no cambió la marcha; eso sigue en ronda 02. La prueba antigua que busca vestuarios de mapas de día ya falla en la base y no se cuenta como pase.
- Rama local `dot/polish-30`. Base `8f0773d6fd7885366b6b9381b4d316fd96976ee8`, de Firehound + Max Ammo. Sin publicación, merge ni edición de la rama de Muse. Sin APK en esta ronda.
- Evidencia: Godot nativo sin imagen. Falta el GIF de la partida real y medir 60 FPS en Galaxy; no los sustituye una captura de estudio.
