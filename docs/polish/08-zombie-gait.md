# Ronda 08/30 — Marcha y ataque de zombis
**Estado: QA nativo aprobado. GIF y Galaxy pendientes.**

- Los zombis nativos mueven las piernas de forma asimétrica según distancia recorrida; cuando paran, no avanza el ciclo. El gesto del brazo culmina en el contacto que ya tiene el juego.
- Desde menú, un caminante recorrió 6.887 m con su velocidad original, no avanzó el ciclo en 23 cuadros quietos y cambió la pose de brazos entre preparación y ataque. Aplicó 12 HP y un flinch, una sola vez por contacto, y dio $10 al rematarlo.
- En otra partida, el corredor CC0 persiguió y usó su animación importada; su golpe siguió quitando 8 HP y el último tiro dio $10. Perros, jefes, vida, navegación y tiempos de daño no cambiaron.
- Cambio acotado a `zombie_motion.gd`; rama local `dot/polish-30`, base `ad5dd73`. Evidencia `proof/round08_walker_live_report.log` y `round08_preserve_cc0_runner.log`. Sin APK, publicación, merge ni captura.
