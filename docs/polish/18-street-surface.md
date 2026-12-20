# Zombie Rush | Pulido 18: asfalto y acera

- Rama local `dot/polish-30`, base `f825dfcd1d1479189f78ae11474139f09445805d`. Muse y main intactas.
- En tres superficies existentes: grano del asfalto, grietas suaves, juntas de la acera y humedad en el borde. El material opaco conserva paleta base. La capa de charcos de ronda 13 sigue independiente y sin cambio. Sin luces, nuevos objetos, colisiones ni técnicas de reflejo de pantalla.
- QA independiente control/candidato exit 0 en Godot 4.8 sin render: menú real → calle y acera → minimarket, recoge rifle y dispara → bordea carro → Mercer cerrado. Misma altura Y0, cámara al hombro, noche y 370 colisiones fijas. Mantiene los mismos rayos abiertos y bloqueados por carro y pared, 41 luces y una sonda.
- Pendiente: imagen/GIF real, contraste y rendimiento del Galaxy. No hay APK para esta ronda.
- Reversión: restaurar `lighting/street_wet_look.gd` y retirar el nuevo `lighting/d1_street_surface.gdshader` o usar la ronda 17 sellada. Siguiente: rellenar bordes vacíos con fondo y adornos, sin cambiar el mapa jugable.
