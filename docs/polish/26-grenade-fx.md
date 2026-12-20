# Zombie Rush | Pulido 26: polvo y marcas del suelo

- Rama local `dot/polish-30`, base `a7b220b00fe3b2d2eabb694c17e87be983eb1213`. Muse y main intactas.
- Diez de las 30 partículas existentes tienen acabado mate de polvo. Las marcas del piso tienen un borde menos regular sin cambiar duración ni capacidad. No cambia daño, inventario, luces ni explosiones del juego.
- Godot 4.8 sin render, control/candidato exit 0 desde el menú hasta ronda 7 sin saltos. Una pulsación gastó una de dos granadas y produjo una explosión; las 30 partículas se limpiaron. La ronda siguiente repuso las dos. Las seis marcas de rastro de ese crawler y la de su caída se desvanecieron. La conversión no pagó y el remate pagó $10 una sola vez.
- No se volvió a probar agotar todo el inventario en esta pasada. Pendientes GIF real, contraste visual y Galaxy.
- Reversión: restaurar `combat_effects.gd` y `shaders/d1_floor_mark.gdshader` desde la base o usar el ZIP de ronda 25. Siguiente: HUD y controles táctiles.
