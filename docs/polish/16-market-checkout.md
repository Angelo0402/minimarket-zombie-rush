# Zombie Rush | Pulido 16: caja y mostrador

- Rama local `dot/polish-30`, base `959296f108e2abe493a9f1493266f0508dfc8175`. Muse y main intactas.
- La caja registradora ahora tiene teclado, salida de recibos y piezas apoyadas detrás del borde. El rótulo CHECKOUT es más pequeño y está montado en madera; las piezas reusan grupos de mallas existentes. No hay rótulos flotantes nuevos, colisiones, luces ni opciones de interacción.
- QA nativo independiente, control y candidato exit 0: menú real → Market → recoge rifle, dispara una vez → mostrador → sale. La caja no roba la interacción; ventana de reparación intacta, mismos 370 volúmenes fijos, misma cobertura y misma cámara al hombro. Permanecen 41 luces y una sonda; se verificaron datos, no píxeles.
- Pendiente: GIF de gameplay real y evaluación visual en Galaxy. No se genera APK en esta ronda.
- Reversión: restaurar únicamente `levels/reference_market_art.gd` desde la base o usar el ZIP sellado de la ronda 15. Siguiente: fachada y señalización visual de la puerta de pago, sin texto flotante.
