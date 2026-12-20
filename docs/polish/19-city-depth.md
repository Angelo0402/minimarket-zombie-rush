# Zombie Rush | Pulido 19: fondo de Mercer Norte

- Rama local `dot/polish-30`, base `572f9cae8b430f6ec19ebfd97f9f6fb1563d853e`. Muse y main intactas.
- Azotea baja con remates y tres respiraderos detrás de la pared del mapa. Trece piezas originales, todas más allá de z89.05, fuera del área jugable. Reutilizan el grupo de edificios del fondo; no se añadieron grupos, luces, colisiones, entradas ni señales.
- QA independiente, control/candidato exit 0 en Godot 4.8 sin render. Desde el menú se ganaron $40, se compró Mercer, se llegó al norte y se volvió por el mismo portón. Mismas 370 colisiones fijas, límites, noche, cámara y ventana. Los cuatro grupos del fondo conservan sus límites. No se comprobó la imagen, ni lo que cede o recorta el render.
- Pendiente: GIF de la partida real, revisión visual y rendimiento en Galaxy. No hay APK en esta ronda.
- Reversión: restaurar únicamente `levels/mercer_north_skyline.gd` desde la base o usar el ZIP sellado de ronda 18. Siguiente: corte 20 y QA de mundo/exportación.
