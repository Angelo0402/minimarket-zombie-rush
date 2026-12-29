# Companion — Feel/Sonido (PRUEBA, 2026-12-29)

## Panel
- `companion_panel.gd`: módulo propio aditivo. No toca HUD de Dot ni `main.gd`.
- Esquina superior derecha, oscuro, fuente chica, sin letras grandes flotantes.
- Muestra: ORDER actual (color por orden), kills, dinero propio, log últimas 4 con `[mm:ss]`.
- No bloquea touch (`mouse_filter = IGNORE` en todo).
- API: `set_order("FOLLOW"|"HOLD"|"REVIVE"|"ATTACK")`, `add_log(texto)`,
  `set_kills(n)`, `set_money(n)`. Segura antes de `_ready` (guarda estado).
- Integración (otro asiento, con ok): instanciar una vez y alimentar la API
  desde la lógica companion. Nada más.

## Sonido propuesto (sin assets nuevos)
Reusar el patrón procedural que ya existe: `levels/dry_fire_cue.gd`
genera un `AudioStreamWAV` por código (senos + envolvente). Mismo truco:

- **Beep de orden**: tono corto ~90 ms, pitch por orden
  (FOLLOW 880 Hz, HOLD 660, ATTACK 990, REVIVE doble tono 740→1100).
  Volumen bajo (-14 dB), bus de mundo existente. Confirma sin mirar el panel.
- **Revive tick**: tick suave cada 0.5 s mientras revive, sube de pitch
  con el progreso; al completar, el doble tono de REVIVE. Sin tick = no está reviviendo.
- **Kill companion**: nada nuevo. Si se quiere, `audio/coin.wav` ya existe
  pero es el sonido de dinero del jugador: no reusarlo, confunde de quién es el $.
- Regla: máximo 1 beep por cambio de orden (anti-spam si se machaca el botón),
  cooldown 0.25 s igual que `dry_trigger()`.

No implementado en el panel a propósito: el sonido lo dispara quien cambia
la orden (lógica companion), no la UI. El panel solo muestra.

## Qué falta
- Ok de Angelo al panel en pantalla real (posición vs HUD de Dot, tamaño en Galaxy).
- Quién instancia el panel y alimenta la API (asiento Sesión/Gameplay).
- Implementar beep/tick procedurales + prueba en teléfono (volumen vs disparos).
- Decidir: ¿log solo de órdenes o también eventos (down, revive, puerta pagada)?
- Si el companion tiene nombre/look final, título del panel lo lleva.
