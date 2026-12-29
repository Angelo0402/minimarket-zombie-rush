# Companion Minimarket — QA (PRUEBA)

Asiento: Chief/QA. Rama: `muse/companion-prueba` desde `8063b35`. Sin push.
No tocado: `main.gd`, `project.godot`, HUD/lighting/MysteryBox/shop/balance (lane Dot).

## Contrato v1 (Angelo, 2026-12-29)

- Órdenes: `FOLLOW` / `HOLD` / `REVIVE` / `ATTACK`. Otra orden = rechazada.
- Revive: sostenido 4s. Interrumpir, soltar o cambiar orden resetea a 0. Nunca instantáneo.
- Follow: avanza si distancia > 2.2m, para a 2.2m.
- Hold: no se mueve.
- Attack: target = zombie vivo más cercano a ≤18m. Muerto o >18m = inválido, sin target.
- Dinero propio del companion, separado del jugador. Gastar/ganar no toca al jugador.
- Intactos, no tocar: tabla $10, perros rondas 5/10/15, boss ronda 11.

## Check

```bash
python3 companion/check_companion.py
```

Espejo lógico ejecutable rojo/verde de las reglas de arriba (30 casos, bordes incluidos:
3.999s/4.0s, 2.2m exacto, 18.0m/18.01m, muerto más cercano saltado, reset tras interrupción).
Más asserts estáticos sobre `companion/*.gd` si existen: órdenes, revive 4, 2.2, 18,
dinero propio. Si aún no existen (paralelismo): `WARN`, no FAIL.
Exit 1 si cualquier FAIL.

## Resultado 2026-12-29

```text
RESUMEN: 38 PASS, 0 FAIL, 0 WARN
RESULTADO: PASS
```

Espejo lógico 30/30 PASS + estáticos 8/8 PASS sobre `companion/*.gd`
(órdenes, revive 4, 2.2, 18, dinero propio). Durante el swarm el check marcó
rojo correcto (35 PASS, 3 FAIL) hasta que aterrizó la lógica; verde al completar.
No es prueba en juego: falta prueba real en gameplay antes de APK.
