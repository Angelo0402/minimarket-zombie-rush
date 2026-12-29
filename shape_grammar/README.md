# Shape grammar PRUEBA — edificios Minimarket

Seed 42: 24 edificios, 138 meshes, 656 ventanas, 245 encendidas (37%), 16 tiendas, digest 5c83b89f52329c92.
Checks 12/12 PASS (`check_shape_grammar.py`), negativo overlap detectado.
Preview: `shape-grammar-preview-PRUEBA.png` — render etiquetado, NO gameplay.

6 asientos: Chief/QA checks seed/overlap; Sesión/Red seed determinista co-op solo-host;
Gameplay colisión AABB + tiendas planta baja; Arte/Mundo fachadas 6, ventanas noche, letrero pequeño sin letras flotantes;
Feel/Sonido noche luna/estrellas, vitrinas encendidas; Optimización 138 meshes <=200, ventanas MultiMesh 1 draw, LOD0/1.

Copiado a worktree `shape-wt` rama `muse/shape-grammar-prueba` desde 8063b35 con ok explícito Angelo 2026-12-29, commit local PRUEBA, sin integración a main.gd.
Godot 4.8 parse sin probar VM; primera prueba real PC/teléfono Angelo.
Dot lane/main intactos, sin push.
