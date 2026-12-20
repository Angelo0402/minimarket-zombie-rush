# Ronda 06/30 — Siluetas de zombis
**Estado: QA nativo aprobado. GIF y Galaxy pendientes.**

- Cambié el corte de los abrigos y hombros de los zombis originales: caminante, civil, corredor y grandote. Son piezas unidas a su esqueleto, no bloques sueltos. Se mantienen los modelos CC0 ya importados; donde uno está activo, las prendas del modelo alternativo no se ven superpuestas.
- Desde el menú hasta ronda 3: caminantes y grandotes originales usan las prendas nuevas y conservan el movimiento de sus huesos. El corredor conservó su modelo CC0 y velocidad. Probé una persecución real, un golpe de 8 HP y una sola baja con $10; también se conserva la cobertura de fachada.
- Vida inicial de los tres tipos, límite de enemigos, golpes, colisión, pagos y mapa sin cambios; no se modificaron perros, jefe ni crawlers.
- Cambio en `levels/reference_character_art.gd`, rama local `dot/polish-30`, base `5273c81c09465220120dcc2d64b2c9b2dcab161f`. Evidencia `proof/round06_zombie_shapes_live.log` + `round06_runner_contact_live.log`. Sin APK, publicación ni merge.
