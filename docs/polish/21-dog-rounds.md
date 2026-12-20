# Zombie Rush | Pulido 21: Firehounds

- Rama local `dot/polish-30`, base `2e90c7ca2a735f102290c63801623319ba88403a`. Muse y main intactas.
- Las cinco brasas existentes suben ligeramente mientras el perro se prepara y vuelven a su tamaño normal antes del contacto. No se tocaron tiempos de ataque, zancada, audio, caída, daño ni reglas de recompensa. Sin mallas o luces nuevas.
- Godot 4.8 sin render, control y candidato exit 0: menú real → mapa → oleadas seleccionadas y golpes de prueba. Rondas 5/10/15: 8/12/16 perros, una activación de alarma por ronda, niebla regresa a su base y una sola caja dorada al caer el último. Ronda 16 mezcla dos perros y ocho zombis, sin caja garantizada ni alarma especial. Mordida y explosión de prueba quitaron 8 + 2 HP. Se midieron 22 estados de las brasas en el actor, no su imagen.
- Las pruebas de 10/15/16 no fueron una partida seguida. La partida local seguida anterior solo validó hasta la 5. El GIF real, el audio de captura y el Galaxy siguen pendientes. Siguiente: ventanas y tablas.
- Reversión: restaurar únicamente `dog_round_visual.gd` de la base o el ZIP de la ronda 20.
