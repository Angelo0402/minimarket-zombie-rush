# Zombie Rush | Pulido 17: fachada del portón Mercer

- Rama local `dot/polish-30`, base `f21df45c30c87864e39c0f7b3b1a29fc70e60710`. Muse y main intactas.
- Dintel y perfiles con desgaste discreto en la entrada de Mercer; se retira el rótulo cercano MERCER SQ. Se conserva la señal física del acceso oeste SERVICE AVE. Se reutiliza el mismo grupo de mallas; no se agregaron luces, textos ni colisiones. Ninguna pieza invade la abertura.
- QA Godot 4.8 solo, sin pantalla: $0 no abre; los $40 se ganan en la partida y el portón cobra una sola vez. Bloquea paso y disparos mientras sube, luego deja atravesar el centro. Ambos costados siguen bloqueados. Mismo mapa de noche, cámara, ventana y 370 volúmenes fijos. Los dos controles de la prueba salieron con código 0. No revalida co-op ni Android.
- Pendiente: imagen/GIF del juego y rendimiento en Galaxy. Sin APK para esta ronda.
- Reversión: restaurar solo `levels/market_block_expansion.gd` desde la base o volver al ZIP sellado de la ronda 16. Siguiente: calzada, aceras y charcos.
