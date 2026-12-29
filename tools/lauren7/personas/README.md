# Personas (bots) — simulación headless determinista

Asiento Optimización 60fps, nota Lauren 7. Replay seed (§26): misma seed,
mismo resultado. No toca `main.gd` ni el lane de Dot: es un modelo de
balance offline, costo cero de frame.

## Uso

```bash
cd tools/lauren7/personas
python3 bot_personas.py              # tabla seed 42, rondas 1-15
python3 bot_personas.py --seed 7 --detail   # fila por ronda + compras
python3 bot_personas.py --seed 7 --json     # para scripts/CI
python3 check_personas.py            # check ejecutable (exit 0/1)
```

## Personas

Las tres juegan las mismas rondas 1-15 con la misma seed: la amenaza por
ronda (jitter HP/daño) y la secuencia de la Mystery Box se derivan de la
seed por ronda/índice, no del orden de decisiones.

| persona | aim | greed | riesgo | kite | reserva | tablas/ronda | caja desde |
|---|---|---|---|---|---|---|---|
| casual  | 0.45 | 0.25 | 0.30 | 0.25 | $400 | 10 | r9 |
| greedy  | 0.60 | 0.95 | 0.65 | 0.50 | $0   | 2  | r2 |
| skilled | 0.85 | 0.55 | 0.45 | 0.80 | $250 | 6  | r6 |

- **aim**: fracción del DPS que conecta; también sube el pago por kill.
- **greed**: orden de compras. Greedy: caja y puertas primero, jug cuando
  alcanza, re-tira si el arma es floja y sigue tirando si le sobra dinero;
  se queda con lo que salga de la caja. Skilled: pared → jug → caja con
  reserva. Casual: ahorra, pared tarde, caja una vez.
- **riesgo/kite**: exposición vs mitigación por movimiento en el daño
  recibido.

## Modelo (simple, a calibrar)

- Zombies/ronda: `6 + 3.2(r-1) + 0.18(r-1)²`; HP `150·1.14^(r-1)`;
  daño y velocidad suben por ronda. Perros en 5/10/15 (rápidos, pegan
  seguido), boss en 11 con adds al 60%.
- Dinero propio: kill `55 + 32·aim`, tabla **$10** (regla de Angelo).
  Precios: puerta $750, pared $1000, caja $950, jug $2500, speed $3000.
- Daño recibido: presión concurrente (máx 12 vivos) × exposición ×
  tiempo de limpieza (HP total / DPS efectivo), con regeneración entre
  oleadas. HP se regenera completo entre rondas.
- Salida: supervivencia, ronda de muerte, muertes, dinero final/gastado,
  kills, HP mínimo %.

## Flags de curva rota

- Casual muere antes de la ronda **8** → inicio demasiado duro.
- Skilled termina las 15 con HP mínimo **> 60%** → final sin reto.

Estado con el modelo actual (50 seeds): casual sobrevive ~12.4 rondas,
greedy ~10.0 gastando más que nadie ($13,090 prom.), skilled 15/15
siempre con HP mínimo prom. 58% — el flag "sin reto" dispara en 22/50
seeds. Lectura: el final no aprieta al skilled; y el dinero tardío se
acumula sin sink (skilled termina con ~$30k): falta gasto tardío en el
modelo (ammo recurrente / mejora de arma) o sobra ingreso por kill.
Son hallazgos del modelo, no del juego: se confirman contra el harness.

## Conectar al harness real (después)

1. **Seed compartida**: el harness fija la misma seed en el juego
   (`RandomNumberGenerator.seed` en Godot) y la pasa a
   `bot_personas.py --seed N`. Misma seed = misma partida comparable.
2. **Parámetros → controlador bot**: `aim` = error angular/tiempo de
   reacción del bot, `greed` = política de compras (umbrales de arriba),
   `riesgo/kite` = distancia de train y uso de puertas abiertas. La
   tabla de personas es el contrato; el bot del harness la implementa.
3. **Telemetría por ronda** (mismo esquema que `RoundRow`): ronda, tipo,
   enemigos, kills, HP al final, dinero, gasto, muerte. El harness la
   emite en JSON; se compara fila a fila contra la simulación.
4. **Calibración**: reemplazar las constantes de `round_threat()` y los
   precios por las tablas reales del juego exportadas a JSON (spawn por
   ronda, HP, precios) — lectura de datos, sin editar sistemas de otro
   lane. Ajustar exposición/regeneración hasta que casual/greedy/skilled
   del modelo caigan cerca de los bots reales en las mismas seeds.
5. **Gate**: `check_personas.py` corre en cada cambio de balance; si un
   cambio de curva rompe un check (greedy deja de gastar más, skilled
   cae bajo casual, flag nuevo), se revisa antes de entregar. Los bots
   del harness corren headless aparte: nada de esto entra al frame del
   juego ni afecta los 60fps.
