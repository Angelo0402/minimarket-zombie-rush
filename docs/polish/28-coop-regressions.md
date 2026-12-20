# Zombie Rush | Pulido 28: co-op local y transiciones

- Rama local `dot/polish-30`, código exacto `6b0ba00b240cc7097a0d5119b4a2ec31d5e55869`. Este corte solo agrega notas. Muse y main intactas.
- Positivo: dos procesos de Godot en la misma máquina, desde los dos menús del juego, eligieron personajes y variantes distintos. Ambos marcaron Ready, cargaron el mapa real y completaron una única preparación de 60 s. Mercer cobró solo $40 al anfitrión que lo compró; el invitado conservó $10. Ambos cruzaron al mismo mapa. Se limpiaron 34 enemigos en rondas 1–5; una sola caja dorada recargó a ambos.
- Negativos: si sale el invitado durante la preparación, ambos vuelven al menú y se liberan el mapa y la sesión. Si el anfitrión cancela durante la partida, ambos vuelven al menú y el invitado se queda sin sesión abierta. Sin modo de desarrollo, el lobby local no ofrece matchmaking público; se puede volver y jugar solo.
- Ambos pares terminaron con salida 0. Hubo advertencias al cerrar Godot, posteriores a las comprobaciones. No se probó co-op entre teléfonos, distintos Wi-Fi ni Internet; tampoco revive o caídas de conexión a mitad de otras oleadas.
- Pendientes: GIF de gameplay real, APK y Galaxy. Rollback al ZIP de ronda 27 (este corte no modifica el juego). Siguiente: preparar y comprobar la carga de la prueba de rendimiento.
