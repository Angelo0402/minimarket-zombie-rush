# Ronda 11/30 — Iluminación nocturna
**Estado: configuración probada desde el menú real. GIF y Galaxy pendientes.**

- Reajusté los focos que ya estaban: zonas cálidas y una base azul más fría, con intensidad moderada. No añadí luces, sombras, texturas ni ray tracing.
- Recorrí calle, minimarket y reja pagada de Mercer hasta el extremo norte. Se conservó el mismo mapa, cámara, ambiente y noche; la antigua transición a día no se activó.
- Godot confirmó tres luces puntuales y dos focos sin sombras nuevas. La prueba enfocada de ronda de perros mantuvo una alarma y restauró la niebla nocturna original. La partida de recorrido no disparó perros.
- Rama local `dot/polish-30`, base `7249bdc`. Cambio solo en `lighting/street_wet_look.gd`. Evidencia `proof/round11_lighting_live_report.log`. Falta ver el contraste con imagen y medir en el Galaxy. Sin APK, publicación ni merge.
