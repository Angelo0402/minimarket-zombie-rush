# Ronda 10/30 — Primer corte de QA
**QA de gameplay en Godot pasó en co-op local. APK PRUEBA, GIF y 60 FPS en Galaxy siguen pendientes.**

- En la segunda partida nativa desde título, dos procesos completaron las rondas 1–5. Cayeron los ocho perros y salió una sola caja. Uno la recogió y ambos cargadores volvieron a 12 una vez, sin cambio de dinero, vida ni mapa. Ambos volvieron al título. El primer intento llegó a la caja, pero el anfitrión había caído.
- En solo, recarga/regreso de manos, movimiento, vista de hombro y Mystery Box pasaron sus pruebas. Una comprobación adicional de pose del flinch durante recarga no se confirmó; el golpe real de 12 HP y la recarga ocurrieron sin duplicarse.
- Intenté exportar Android: Godot devolvió error 1 porque faltan las plantillas 4.8, el SDK de Android, el JDK válido y la clave de firma de prueba. La descarga de plantillas del sitio oficial no respondió dentro del intento. No se creó APK: no hay MB, MD5 ni ZIP de APK que reportar. Instrucciones oficiales: https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html
- No hay Windows conectado ni Galaxy medido; la prueba sin imagen no sirve como GIF ni como FPS del teléfono. Fuente exacta de gameplay: commit local `77fedc73a062d2aa0a9696549554a9fb36e9f8d7`; este corte agrega solo notas, sin cambiar el juego. Rama de Muse y main intactas; sin publicación ni merge.
