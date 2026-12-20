# Ronda 02/30 — Zancada y apoyo
**Estado: QA nativo aprobado. GIF y Galaxy pendientes.**

- Las rodillas se flexionan al levantar el pie y la suela queda más plana en apoyo. El brazo libre acompaña la zancada sin tocar el agarre del arma.
- Desde el menú real: 3.75 m/s al caminar y 5.25 m/s al correr, mismos dash y colisiones. El paso se detiene al dejar de moverse o topar con la reja. Probé apoyo y recuperación en recta, tras giro de 180° y en diagonal.
- El brazo derecho y el punto de disparo no cambiaron; pasaron fogonazo, retroceso, recarga y golpe de zombi con flinch en la dirección correcta. Sin cambios en daño, inventario, cámara o mapa.
- Cambio acotado a `step_hero_gait`, en rama local `dot/polish-30`, base local `3aaadee893ddc9cabd6f5ad51a60ab4c5f98d2cf`. Evidencia `proof/round02_grounded_live_final.log`. Falta ver en imagen si las suelas patinan en casos extremos; la prueba fue sin imagen. No APK, publicación ni merge.
