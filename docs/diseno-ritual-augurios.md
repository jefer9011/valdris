# Teatro ritual: piloto de Augurios

El piloto usa piedra verde casi negra, bronce envejecido, texto marfil y oro apagado. El rojo se reserva al peligro y al grabado del ojo con cordura muy baja. Los títulos usan una familia serif del sistema (Georgia, Liberation Serif o DejaVu Serif, con fallback de Godot); el cuerpo mantiene la fuente legible del motor. No se necesitan descargas ni texturas nuevas.

## Componentes reutilizables

- `RitualDesign`: paleta y Theme compartido; variantes Choice, Primary, Secondary y Danger; foco visible separado del fondo.
- `RitualChoiceButton`: elección con número, título y precio siempre visible; cursor y teclado muestran el mismo detalle; altura según el contenido.
- `RitualOrnament`: grabado vectorial del ojo, eclipse y escalones de ziguratt. Sustituye la ilustración vacía y cambia de acento según cordura. No captura entrada.

Augurios separa cabecera de sala, ilustración, relato, consecuencias y opciones. Relato y opciones tienen desplazamiento independiente para contenido largo. Los minijuegos reciben el ancho de la sala. La cordura no deforma el texto ni desplaza controles.

Las recompensas muestran imagen, nombre, coste y descripción legibles. La notificación indica que la carta ya se añadió al mazo; Aceptar solo cierra el aviso. El selector conserva elegir o saltar una sola vez. Se mantienen los bloqueos de resolución única de Augurios.

El tema se aplica al piloto de eventos, minijuegos y al componente compartido de recompensas. Está preparado para extenderlo después a menú, pausa y resultados, sin cambiar aquí sus flujos.

## Verificación

`ritual_ui_regression` revisa opciones con precio, foco, altura de filas, texto largo, cordura cero, cuatro familias de minijuego y selector de recompensas. Modo `--capture` genera capturas. Se ha revisado el render a 1920×1080 y 1280×720, además de ejecutar las regresiones de combate, guardado, audio y resolución única.
