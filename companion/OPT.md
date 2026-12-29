# Companion — Optimización 60 fps (PRUEBA)

Estado: **no probado en Galaxy.** Todo número de abajo es estimado.
Sin medir en el teléfono de Angelo, no hay PASS de 60 fps.

## Presupuesto

Frame a 60 fps = 16.67 ms para todo el juego.
Meta del companion: **≤ 0.30 ms promedio por frame** en CPU de lógica.
El modelo, la animación y el dibujo van aparte y pueden costar más.

## Costo estimado (1 companion, 24–64 zombies)

| Pieza | Frecuencia | Estimado |
|---|---|---|
| Brain (estados) | 10 Hz | < 0.05 ms por tick |
| Scan de zombies | 4 Hz, trozos de 24 | 0.01–0.05 ms por tick |
| Panel | solo en cambio | ~0 si nada cambió |
| Pedir path | máx 2/s | < 0.05 ms; el solve es de navegación |
| Movimiento + animación | cada frame | 0.1–0.5 ms, depende del modelo |
| Dibujo (GPU) | cada frame | depende de malla, materiales, sombra |

La lógica throttled es barata. Lo caro probable es el personaje:
huesos, materiales, draw calls y sombra. Eso no lo arregla el throttle.

## Riesgos

- **Scan:** `get_nodes_in_group()` por tick alloca un Array nuevo y
  recorre el árbol. Cachear la lista; refrescar al cambiar la ronda.
  Ordenar candidatos o usar `sqrt` por zombie también suma sin necesidad:
  un solo pase con distancia al cuadrado basta.
- **Línea de vista:** un raycast por candidato en cada scan puede costar
  más que todo el brain. Raycast solo al objetivo elegido, en el brain.
- **Pathing:** repath cada frame o `NavigationAgent3D` con avoidance
  contra muchos zombies = picos. Tope 2 repaths/s, solo si el destino
  se movió ≥ 1.5 m. Avoidance apagado salvo prueba que lo justifique.
- **Panel:** formatear texto y tocar layout cada frame ensucia el Canvas.
  Solo en cambio real, vida en pasos gruesos (buckets), no float crudo.
- **Allocations:** strings, Dictionary, lambdas y Arrays nuevos en el
  loop caliente = GC y tirones. `advance()` devuelve un entero (bits).
- **Co-op:** si hay un companion por jugador, todo esto se multiplica
  por 2–4 y se suma replicación de red. Medir con el máximo de jugadores.
- **Térmica:** 60 fps los primeros 2 minutos no prueban nada.
  El Galaxy baja relojes con calor; la prueba tiene que ser larga.

## Qué medir en el teléfono

1. Anotar: modelo de Galaxy, build/hash, ronda y zombies vivos, mapa.
2. Misma ronda, A/B: companion apagado vs encendido.
3. FPS promedio y tiempo de frame p95/p99, no solo el promedio.
   Meta: p95 ≤ 16.7 ms sostenido, sin tirones visibles.
4. Profiler de Godot: CPU por función, física, navegación,
   draw calls y primitivas, con y sin companion.
5. Ticks del companion con `begin_tick()`/`end_tick()` de
   `companion_perf.gd`: brain y scan contra su presupuesto
   (0.35 ms y 0.25 ms). Guardar el peor tick, no el promedio.
6. Sesión de 10+ minutos en ronda alta: temperatura y si el FPS cae.
7. Caso feo: companion atascado repatheando, horda completa en rango,
   panel cambiando seguido (daño constante).

## Regla de cierre

PASS solo con números del Galaxy de Angelo en ronda real.
En VM o en PC no cuenta: ahí todo se ve rápido.
