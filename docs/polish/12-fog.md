# Ronda 12/30 — Niebla de perros
**Estado: QA nativo aprobado. GIF y Galaxy pendientes.**

- Suavicé el arranque y el final de la niebla sin cambiar color máximo, densidad ni duración. Se conserva una sola alarma por ronda de perros.
- Dos instancias desde menú: completaron las cuatro primeras rondas y los ocho perros. En ambos, la niebla llegó al máximo en ~0.8 s y regresó al ambiente original ~5 s después del último perro. Una caja de Max Ammo recargó a los dos una vez. No cambió la escena ni el color base.
- Solo cambió `levels/d1_dog_round.gd` para separar tiempo y suavizado visual. Sin cambios de aparición, alcance, daño ni recompensas. La partida solo llegó a ronda 5, sin confirmar salida de niebla en ese modo.
- Rama local `dot/polish-30`, base `b63ddc5`. Evidencia `proof/round12_fog_native_pair_report.log`. La apariencia y el audio necesitan captura; sin APK, publicación ni merge.
