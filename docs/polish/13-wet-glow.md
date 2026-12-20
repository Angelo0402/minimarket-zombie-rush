# Zombie Rush | Pulido 13: reflejos de la calle

- Rama local `dot/polish-30`; base exacta `d1113f6482c7be5203c63b57fd19f6d8ee0618fa`. Muse y main intactas.
- Se modificó solo `lighting/wet_lane.gdshader`: reflejo sugerido mediante charcos irregulares ligados al mundo, con grano menor, bordes suaves y opacidad limitada al 55%. Conserva el soporte de calle existente, sin luces, sombras ni colisiones nuevas. Sin reflejo en tiempo real de la escena.
- Prueba real del proyecto en Godot sin pantalla: desde el menú al minimarket y vuelta a la calle. Las 371 colisiones estáticas coinciden; Mercer bloqueó antes de pagar, abrió con E y la ruta siguió de noche hasta z65 sin cambiar de escena. Se verificaron datos, no píxeles. Godot reportó objetos pendientes al cerrar.
- Pendiente: toma real con render, lectura visual y rendimiento en el Galaxy. No hay GIF ni APK nuevo.
- Reversión del código: restaurar únicamente el shader de la base indicada o usar el paquete sellado de la ronda 12. Siguiente: desgaste en baldosas y paredes del minimarket.
