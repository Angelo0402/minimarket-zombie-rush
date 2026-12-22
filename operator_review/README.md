# Night District · Revisión del operador

**Prueba aislada.** El personaje y las pistolas aún no forman parte del juego. La carpeta usa `.gdignore` para excluir los recursos del proyecto. El respaldo se hizo a petición de Angelo antes de la aprobación visual.

![Cinco looks](looks.png)

## Modelo

[Blender](Operator.blend) · [GLB animado](Operator_motion.glb) · [Métricas](metrics.json) · [Contactos y raíz](sweep.csv)

Los GLB numerados son las cinco mallas en reposo. Comparten la estructura de 42 huesos del GLB animado. Altura de referencia 1,63 m, suelo 0, escala 1. Cuatro looks tienen 9.620 triángulos y 20.432 vértices exportados. Street Tactical tiene 9.440 y 19.924. Máximo de dos pesos efectivos. Un material, una primitiva, color por vértice y 0 MB de texturas del cuerpo. El GLB animado ocupa 2.778.512 bytes, con 585.188 bytes de datos de animación en sus accesores. Falta medir memoria de ejecución, draw calls y rendimiento en el S26 Ultra.

## Movimiento

Blender 5.3.1 generó 60 acciones. Los GIF usan el mismo generador de poses y la geometría de origen con armas de ensayo. La vuelta de cámara se suma a las 60 acciones. Los clips secundarios comparten movimientos y requieren refinamiento. Las marcas a 50 fps están en [events.json](events.json) y en Blender. La recarga de pistola usa 0,32 s de pose y se muestra a 1/8 de velocidad. La munición del juego local se repone inmediatamente. Se usaron 2 s para el rifle y 3 s para reanimar como tiempos provisionales. La ventana conserva cuatro golpes en 1,24 s.

La prueba aislada [OperatorTree.tres](OperatorTree.tres) separa cuerpo y torso. Se verificó carrera con disparo en Godot. La revisión automática de 2.054 fotogramas mide el suelo, la raíz y los objetivos de agarre fuera de la recarga. La inspección visual por secuencias y ampliaciones aún no certifica cada dedo, contactos durante la recarga, transiciones, deslizamiento ni todas las variantes.

## Mystery Box

![Apertura y cuatro resultados](box_proof/reveal.jpg)

Se extrajeron M9, G18, Desert Eagle y M1917 del paquete de Angelo. Cada modelo tiene su textura de 512 × 512. [showcase.gd](box_proof/showcase.gd) usa el arte de la caja del proyecto, un ciclo de 4,5 s y un resultado fijo por prueba para verificar los cuatro modelos. El control de visibilidad pasó en 672 fotogramas de Godot. No se conectaron los resultados al inventario. Antes de distribuir el juego hay que comprobar la licencia del paquete.

## Verificación

[Godot](godot.log) · [Capas](layers.log) · [Pruebas base](baseline.json) · [Otros scripts](extra.json)

La base local en 1b78b14 tiene fallos en cámara, vestuario, esqueleto y recarga. Estos resultados no validan la revisión remota más reciente. Falta aprobación y validación de la integración en Android y cooperativo.
