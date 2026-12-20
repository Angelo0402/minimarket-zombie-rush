# Ronda 04/30 — Animación de recarga
**Estado: QA nativo aprobado. GIF y Galaxy pendientes.**

- La mano de apoyo hace un gesto más corto y la pistola baja, encaja y vuelve al agarre. El retroceso anterior se apaga durante la recarga y no reaparece después.
- Desde el menú real: recarga de 0.867 s medida, un solo llenado a 12. El clic durante la recarga no disparó; el siguiente disparo conservó mira y punto de salida. Ambas manos regresaron a su pose. Se conservan caminata, dash, colisiones y flinch durante un golpe real.
- Cambio solo visual de pistola en modo solo. Sin cambios de tiempo de juego, ammo, rifle ni co-op. Evidencia `proof/round04_reload_live_final.log`.
- Rama local `dot/polish-30`, base `ce53a45979eb6b7764c0ec374ad27899d26b3acd`. Sin APK, publicación ni merge. Validación sin imagen.
