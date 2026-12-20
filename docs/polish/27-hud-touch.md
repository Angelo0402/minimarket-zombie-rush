# Zombie Rush | Pulido 27: barras e interacción táctil

- Rama local `dot/polish-30`, base `0c76a21caef5c7e8dc2fe1b5cfbea0c6b64e13d3`. Muse y main intactas.
- Borde azul más claro y marcas más discretas en la barra roja. Sin corazones, cambio de cámara, destellos o controles nuevos. No se cambiaron la posición ni el tamaño de las barras ni la recepción de entrada.
- Godot sin render a 1280×720, 1560×720 y 1600×720: entradas táctiles simuladas desde el menú movieron, apuntaron y dispararon simultáneamente. Soltar un toque dejó activos los demás; recarga y granada funcionaron sin otro disparo.
- Prueba separada del menú a ronda 6 con compra legítima: armadura 40→32→24→16, vida 34 intacta; el siguiente golpe agotó la armadura y dejó 27 de vida. Ambas barras siguieron los valores reales.
- No se verificaron tacto físico, recorte del Galaxy, legibilidad renderizada ni 60 FPS. Reversión: restaurar `mobile_combat_hud.gd` de la base o usar el ZIP de ronda 26. Siguiente: co-op local y transiciones.
