# Zombie Rush | Corte 30 de 30

**Se completaron las 30 rondas de trabajo. El corte de entrega Android sigue pendiente: este paquete contiene el proyecto Godot, no un APK.**

## Cambios
- Personajes con esqueleto, ropa y movimiento; marcha, recarga y reacción al golpe. Zombis con caras y siluetas diferenciadas, crawler con apoyo alternado y Firehound con brasas antes de atacar. Foreman distinto en la ronda 11.
- Noche, niebla, calle mojada y toldos/entrada de Mercer, fondo que no amplía el área jugable, y minimarket con desgaste, botellas, latas y caja registradora. Tablas y Mystery Box conservan sus interacciones.
- HUD rojo para vida, azul para armadura real, sin corazones ni botón de cámara. Las pruebas de toques fueron simuladas en tres tamaños de ventana.
- No se entregaron veinte modelos independientes de zombi ni un paquete de texturas HD; el pulido usa variantes y arte propios con los dos modelos CC0 acreditados.
- Identidad del código ejecutable: `e9574227f62358a72f0c1124579e216bd7f5a7b1`. Respecto del código de la ronda 28 solo se agregaron documentos. Rama local `dot/polish-30`; no se publicó ni se hicieron cambios en Muse o main. No hay merge sin QA y aprobación explícita de Angelo.

## Pruebas y observaciones
- En el corte exacto, el recorrido en solitario desde el menú pasó por puerta, pasillo, refrigeradores, rifle y acera; misma escena y cámara al hombro. Prueba separada de teclado y toque: caminar, correr y dash. Se comprobó el movimiento de las piernas mediante datos del motor, no una toma.
- Los 22 chequeos de ataque pasaron después de corregir solo el guion que probaba al zombi antes de terminar de salir. La comprobación estricta de encuadre inferior del arma no está aprobada: el modo sin pantalla no la verificó. El guion antiguo de hordas sigue fallando sus expectativas del flujo viejo; en la prueba de partida no se rebasó el tope de cinco enemigos. Godot registró advertencias de objetos pendientes al cerrar; eso no demuestra que el juego esté libre de fugas.
- En el pase final, los dos procesos volvieron a completar rondas 1–5 (34 enemigos, ocho perros) y una sola caja dorada recargó a ambos sin cambiar vida ni dinero. El anfitrión volvió al menú y ambos quedaron sin sesión.
- El co-op local de la ronda 28 prueba carga, una preparación de 60 s, puerta compartida que paga solo quien abre, rondas 1–5, una caja que recarga a ambos y regreso al menú al cancelar. Son dos procesos en una computadora, no dos teléfonos. La búsqueda pública está deshabilitada. No se afirma que todo el modo online, revive, ni los crawlers enemigos co-op estén listos.

## Qué falta para entregar
1. El exportador de Godot Android devolvió 1: faltan plantillas 4.8, JDK completo, SDK platform-tools y firma de prueba configurada. No se generó APK; por tanto no hay tamaño, MD5, integridad de ZIP ni firma de APK que reportar. Los cortes 10 y 20 tampoco generaron APK.
2. En una PC habilitada con render, grabar el mismo corte desde el menú: minimarket → calle/Mercer → gameplay en ronda 5 con perros y niebla. No usar escena aislada en lugar del GIF. Revisar encuadre de la pistola y primer fotograma del crawler.
3. Exportar y verificar el APK exacto, incluyendo firma, MB, MD5 e integridad ZIP. Si el signer no coincide con una instalación existente, no desinstalar ni borrar datos sin autorización. Medir la cadencia real en Galaxy con el protocolo de la ronda 29; no inferir 60 FPS de Godot sin pantalla. Probar la conexión directa de teléfonos por separado antes de afirmarla.
4. Mantener Muse y main intactas. Después de que se verifiquen los pasos pendientes, esperar aprobación de Angelo para fusionar.

Levantamiento rápido: extraer el ZIP, abrir `project/project.godot` con Godot 4.8 y ejecutar el proyecto. No publicar código ni compartir el ZIP fuera de este chat sin permiso. La reversión más reciente es el ZIP de ronda 29 (misma fuente ejecutable).
