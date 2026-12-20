# Zombie Rush | Pulido 23: arrastre del crawler

- Rama local `dot/polish-30`, base `5fc3ab926a2f5b584f071800a2d9b0a554ec29ce`. Muse y main intactas.
- Brazos con codos flexionados y manos que se apoyan de forma alternada; se usa la distancia de arrastre real y la fase se queda quieta al parar. No se alteraron daño, rastro, velocidad, recompensas ni colisiones.
- Control y candidato exit 0: Godot desde el menú real, rondas 1 a 7 sin saltos. Una granada de la ronda 6 convirtió al mismo zombi en crawler con 2 HP y no pagó. Siendo el último, la oleada esperó; al rematarlo dio $10 una vez y entró al descanso, seguido de la ronda 7 en el mismo mapa.
- El motor confirmó el movimiento de ambas palmas y codos, torso bajo y piernas ocultas. La primera pose del esqueleto aún debe verse en video para descartar un salto al convertirse. No hay prueba de crawlers enemigos en co-op ni en Galaxy.
- Reversión: restaurar `crawler_visual.gd` desde la base o usar el ZIP de ronda 22. Siguiente: jefe de ronda 11.
