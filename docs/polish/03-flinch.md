# Ronda 03/30 — Reacción direccional al golpe
**Estado: QA nativo aprobado. GIF y Galaxy pendientes.**

- El torso reacciona desde la cintura, con un gesto del hombro y la cabeza en sentido contrario al impacto, y regresa a la pose que tenía. No se empuja al jugador ni se cambia la cámara.
- Desde el menú real, un zombi dio un golpe durante la recarga: 100→88 HP una vez. Pecho y hombro reaccionaron; la mano siguió la recarga, el clic durante la recarga no disparó y el cargador volvió a 12.
- Movimiento, colisiones y dash probados sin regresión. Un ángulo de impacto validado en partida solo; no se modificó el co-op. Evidencia `proof/round03_flinch_live_final.log`.
- Rama local `dot/polish-30`, base `e9cef56c999eebf65d6e2010aacd4dc7dc9fff05`. Sin APK, publicación ni merge. Validación sin imagen; falta GIF real y Galaxy.
