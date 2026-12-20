# Zombie Rush | Pulido 15: bebidas y neveras

- Rama local `dot/polish-30`, base `bbf5c16eff3a6f2e13fb72681d978f6da044f738`. Muse y main intactas.
- Se reemplazaron 189 paquetes rectangulares por 84 botellas con tapa y 105 latas con formas redondeadas que conservan sus huecos en las neveras y estantes. Dos tandas de instancias opacas, sin sombras nuevas; las 24 vetas de reflejo existentes se acortaron y retocaron, sin añadir otro cristal. Arte original, sin dependencias nuevas.
- El recuento y los límites se verificaron en CPU, no en imagen. No se añadieron luces, detectores, colisiones ni sondas de reflejo. No se afirma mejora de FPS.
- Pendiente: GIF de la partida real y verificación de imagen en el Galaxy. No hay APK para esta ronda.
- Para revertir, restaurar `levels/reference_market_art.gd` y `levels/minimarket_aisle_detail.gd` desde la base o usar el ZIP de Ronda 14. Siguiente: mostrador, cajas y rótulos físicos.
- QA independiente exit 0, Godot 4.8 sin render, contra el control: menú real → Market → giro entre estantes → recoge rifle, dispara una vez y sale. Mismas 370 colisiones fijas y rayos de cobertura; altura Y0, cámara al hombro FOV69, noche intacta. Las 126 sustituciones en neveras y 63 del estante quedaron dentro del mueble, y se mantuvieron 41 luces, una sonda y 24 vetas de cristal. No se inspeccionaron los píxeles.
