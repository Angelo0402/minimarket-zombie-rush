# Arte/Mundo — Companion PRUEBA

- Operator aprobado existe: `characters/operator/operator_sand.glb` (+ black/gray/olive/street).
- Spawn oficial: `characters/angelo/angelo_characters.gd` `spawn(id)`, `TARGET_HEIGHT := 1.63`, mismo GLB lobby/juego, default `operator_sand`.
- `companion_visual.gd` usa ese spawn. Si devuelve null: placeholder visible cápsula 1.63 m + Label3D "COMPANION PRUEBA" + push_warning. Nunca silencioso, nunca blocky sin etiqueta.
- Honesto: animación locomoción del companion sin probar en juego; primera prueba real en PC/teléfono Angelo.
