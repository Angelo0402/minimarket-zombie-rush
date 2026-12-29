# Feedback in-game — nota Lauren 1 (asiento Sesión/Red)

Captura de notas de Angelo dentro del juego, ruteadas al worker que toca.
**Estado: PRUEBA, sin activar.** No se tocó `main.gd`, HUD, lane de Dot ni
`project.godot`.

## Archivos

| Archivo | Qué hace |
|---|---|
| `feedback_capture.gd` | Autoload-ready. F2 abre la nota, guarda JSON+PNG en `user://feedback/` |
| `feedback_router.py` | Lee una carpeta de reportes y los agrupa por worker en Markdown |
| `check_feedback.py` | Check ejecutable: 6 notas fixture → worker correcto, JSON válido |

## Cómo activarlo (espera ok de Angelo/Dot)

Activar toca el arranque del juego, por eso **no está registrado todavía**.
Con el ok, es 1 línea en `project.godot`, bajo `[autoload]`:

```ini
FeedbackCapture="*res://tools/lauren7/feedback/feedback_capture.gd"
```

Nada más: no requiere cambios en `main.gd` ni en el HUD. Para desactivarlo,
se quita esa línea.

## Uso en el juego

1. **F2** — toma el screenshot del viewport (antes de mostrar el panel, foto
   limpia) y abre la nota. El juego se pausa mientras escribes.
2. Escribes qué viste y **Guardar**. Esc o F2 cancela.
3. Guarda en `user://feedback/` un par por nota:
   `feedback_AAAAMMDD_HHMMSS_mmm.json` + `.png` con la misma base.

El JSON lleva: `note`, `worker`, `timestamp`, `screenshot`,
`player_position` (grupo `player`, o la var `player` del nodo principal, o
hijo `Player`; sin jugador = `null`), `state` (`wave`/`round`/`money`/
`health` leídos por `get()` defensivo del nodo principal; propiedad ausente
= `null`, nunca error) y `scene`.

## Rutas por keyword

Primera ruta con keyword presente gana, en este orden:

| Worker | Keywords |
|---|---|
| Arte/Mundo | arte, modelo, textura, malla, mesh, visual, gráfico |
| Optimización | fps, lag, rendimiento, tirón, stutter, frame, optimización |
| Feel/Sonido | sonido, audio, música, volumen, sfx |
| Sesión/Red | red, coop, multijugador, conexión, servidor, ping, lobby, sesión, online, desconect… |
| Gameplay | gameplay, jugabilidad, puerta, arma, zombie, ronda, perk, ventana, tabla, munición, recarga, daño |
| Chief/QA | todo lo demás |

La tabla vive duplicada en `feedback_capture.gd` y `feedback_router.py`;
`check_feedback.py` verifica que coincidan.

## Router

```sh
python3 feedback_router.py <carpeta_con_reportes> --out feedback_por_worker.md
```

Reclasifica cada nota desde el texto (no confía en el `worker` guardado) y
agrupa por los 6 workers con timestamp, estado, posición y foto. JSON
inválido o sin `note` va a una sección de errores, no tumba el resto.
Sin `--out` imprime por stdout.

La carpeta de reportes es el `user://feedback/` del dispositivo donde se
jugó (en PC, la carpeta de datos de Godot del proyecto; en Android, el
almacenamiento de la app) — se copia de ahí y se corre el router.

## Check

```sh
python3 check_feedback.py
```

Crea 6 notas fixture (una por worker), corre el router como subproceso y
verifica clasificación, agrupado en el Markdown, JSON válido, paridad de la
tabla `.gd`/`.py` y que el autoload sigue sin registrar. Exit 0 = PASS.
