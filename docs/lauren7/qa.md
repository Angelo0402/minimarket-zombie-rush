# Lauren 7 — Chief/QA (notas 5 y 4)

Todo vive en `tools/lauren7/qa/`. Nada toca `main.gd`, HUD, lighting,
Mystery Box, shop ni balance (lane Dot).

## Nota 5: qué cambió desde la última sesión

```sh
python3 tools/lauren7/qa/what_changed.py            # desde la ref guardada
python3 tools/lauren7/qa/what_changed.py --since 8063b35
python3 tools/lauren7/qa/what_changed.py --format txt --out /tmp/cambios.txt
python3 tools/lauren7/qa/what_changed.py --save     # al cerrar sesión: guarda HEAD
```

Lista plana por commit: hash, fecha, autor, asunto, archivos y **qué
testear** según los paths (mapa → colisiones/puertas; coop → join/revive;
HUD → legibilidad; etc.). Incluye el working tree sin commitear
(`--no-dirty` lo apaga). La ref se guarda en
`<git-dir>/lauren7-what-changed.json` (no se commitea; `--state` lo cambia).
Sin ref guardada ni `--since`: últimos 10 commits, con aviso en la salida.

## Nota 4: bot de regresión (~11s)

```sh
python3 tools/lauren7/qa/bot_regression.py            # presupuesto 11s
python3 tools/lauren7/qa/bot_regression.py --budget 20 --json-out /tmp/qa.json
python3 tools/lauren7/qa/bot_regression.py --no-godot
```

1. Corre todo `tools/lauren7/*/check_*.py` que exista, cwd = repo.
   Sin checks = FAIL (nada de verde falso). Check que pasa del presupuesto
   = SKIP y veredicto FAIL.
2. Parse GDScript con Godot headless (`--check-only --script main.gd`) si
   `~/workspace/godot/godot` existe. Hoy ese binario es **4.3** y el proyecto
   es **4.8**: si el parse falla con versiones distintas sale
   `[WARN] godot-parse ... godot 4.3 vs proyecto 4.8` — visible, no
   escondido, pero no bloquea (puede ser solo la versión). Con versiones
   iguales, parse roto = FAIL. Godot ausente = WARN skip.

Exit `0` solo sin FAIL/SKIP; `1` si algo falló.

## Check de esta carpeta

```sh
python3 tools/lauren7/qa/check_qa.py
```

Rojo/verde con fixture temporal: `what_changed` (since/save/dirty/txt),
`bot_regression` detectando un check roto, y el WARN 4.3-vs-4.8 con
binarios fake. No toca el juego real.

## Hook pre-push (ejemplo, NO instalado)

`tools/lauren7/qa/pre-push.example`. Instalar solo con ok de Angelo
(instrucciones dentro del archivo). Bloquea el push si el bot da FAIL;
escape consciente: `LAUREN7_SKIP_QA=1 git push`.
