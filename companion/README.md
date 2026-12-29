# Companion bot Minimarket — PRUEBA

Angelo aprobó 2026-12-29. Inspiración Lumina (panel orden/log/kills).
Rama `muse/companion-prueba` desde `8063b35`. Sin push. Main y lane Dot intactos. `main.gd` sin tocar; activación = 1 línea autoload `CompanionMain` en `project.godot`.

## Órdenes
- FOLLOW / HOLD / REVIVE / ATTACK
- Teclas 1-4 (F1-F4 dev; ojo F2/F3 chocan con Lauren7 si se unen ramas)
- Gamepad D-pad: arriba FOLLOW, abajo HOLD, izquierda REVIVE, derecha ATTACK
- Revive sostenido 4s, interrumpir resetea, nunca instantáneo
- Follow para a 2.2 m. Attack zombie vivo más cercano ≤18 m.
- Dinero propio companion, kills propios. Tabla $10, perros 5/10/15, boss 11 intactos.
- Visual: Operator aprobado 1.63 m vía spawn oficial; placeholder visible etiquetado si falla.
- Panel pequeño orden/log/kills/dinero, sin letras grandes.

## Swarm 6 asientos
Chief/QA check 38 PASS · Sesión/Red órdenes+guard host · Gameplay brain+bot · Arte/Mundo Operator · Feel/Sonido panel · Optimización throttling 10/4Hz.

## Honesto
Sin GIF gameplay real: Godot no disponible en VM para parse/run 4.8. Primera prueba real en PC/teléfono Angelo = gate final. Co-op sync apagado por defecto (ver SESION-RED.md).
