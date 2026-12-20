# Zombie Rush | Pulido 14: piso y paredes del minimarket

- Trabajo solo en la rama local `dot/polish-30`, base `c65715a2d8dee90a37a83de52d0395d2cba461e6`. Muse y main intactas.
- Baldosas beige y gris gastadas, juntas más suaves y marcas de tránsito; se conservan los reflejos simulados de los refrigeradores. Las caras interiores de las dos paredes laterales reciben azulejo bajo y yeso desgastado; las caras hacia la calle retienen el acabado previo. Solo materiales originales, sin dependencias ni recursos ajenos.
- Se reusaron el piso y las dos paredes que ya estaban. No se añadieron mallas, luces, reflejos en pantalla ni colisiones. Se preservan la fachada, ventana de reparación y entradas.
- Pendiente: captura renderizada del juego y medición en Galaxy. No se generó APK para esta ronda.
- Reversión: restaurar `levels/reference_market_art.gd` y `lighting/reference_market_floor.gdshader` desde la base y retirar únicamente `lighting/reference_market_wall.gdshader`; alternativa: ZIP sellado de Ronda 13. Siguiente: estanterías, bebidas y refrigeradores.
- QA independiente, Godot 4.8 sin pantalla, exit 0: menú real → entrada central → pasillo de los refrigeradores → recoge munición, dispara y sale. Colisiones fijas 370→370 idénticas, los objetos rompibles conservan su comportamiento, personaje sigue a la misma altura y la cámara al hombro no cambia. Tras salir, sigue la misma escena de noche. Los datos de material quedaron comprobados; la imagen no.
