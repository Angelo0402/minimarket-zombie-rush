# Companion — Sesión/Red (PRUEBA)

Rama `muse/companion-prueba` desde `8063b35`. Sin push.
Solo dos archivos nuevos en `companion/`. No se tocó
`main.gd`, `project.godot` ni el lane de Dot
(HUD/lighting/MysteryBox/shop/balance).

## Qué hay

`companion_orders.gd`: nodo aditivo, sin UI ni letras grandes.

- Órdenes: `FOLLOW`, `HOLD`, `REVIVE`, `ATTACK`.
- Señal: `order_changed(order)`. La IA del companion la escucha.
- Teclado dev: `1/F1` FOLLOW, `2/F2` HOLD, `3/F3` REVIVE,
  `4/F4` ATTACK.
- Gamepad D-pad: arriba FOLLOW, abajo HOLD, izquierda REVIVE,
  derecha ATTACK. Input defensivo: solo `pressed`, sin echo,
  `joypad_device` fijable si hay varios mandos.
- Dinero propio: `companion_money` con `earn_money` /
  `spend_money`. Separado de la cartera del jugador; nunca
  la lee ni la toca.

## Por qué no rompe el co-op 2-4

- Aditivo y sin conectar: nadie lo instancia todavía, así que
  la sesión actual no cambia en nada.
- Guard de autoridad: con multiplayer activo, solo el
  host/servidor emite órdenes y mueve el dinero del companion.
  Un cliente que pulse D-pad/tecla es ignorado, no desincroniza.
- En solitario (sin peer) sí acepta input, para probar local.
- Red apagada por defecto: `sync_enabled = false`, cero RPC.
- No roba input: `consume_input = false` por defecto; el
  D-pad sigue llegando a quien ya lo use hasta que la
  integración decida lo contrario.
- No toca `coop/authority.gd`: las carteras y claims de
  jugadores quedan como están.

## Falta sincronizar (skip visible, no hecho en esta ronda)

1. Instanciar el nodo con el mismo NodePath en host y en
   cada cliente; solo entonces poner `sync_enabled = true`
   (ahí el RPC `authority` ya reparte la orden, reliable).
2. Estado del companion: posición, animación, vida y objetivo
   actual. Hoy solo viaja la orden, nada más.
3. Orden inicial para quien entra tarde (late join): mandarle
   `current_order` al conectar, o nace en FOLLOW por defecto.
4. REVIVE: a quién revive y claim anti-doble-revive en el host
   (dos órdenes no deben revivir dos veces ni cobrar doble).
5. Dinero del companion en red: el host lo lleva y lo reparte;
   decidir si entra en `coop/authority.gd` con clave propia
   del companion, nunca mezclado con la cartera de un jugador.
6. Quién ordena en 2-4: hoy solo el host. Si cada jugador
   tendrá su companion, hace falta un nodo por peer y que el
   host valide la petición de cada dueño. No hecho.
7. Confirmar con el lane de Dot que el D-pad no choca con
   HUD/cambio de arma antes de activar `consume_input`.
