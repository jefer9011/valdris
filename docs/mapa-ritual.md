# Carta de expedición

El mapa comparte la paleta de piedra, bronce, marfil y oro y el tema RitualDesign del combate y los archivos. Sus iconos son SVG propios: no dependen de emojis ni de caracteres que pueden faltar en una fuente.

## Presentación

- Cabecera con Mazo, Códice, Símbolos y Menú.
- Panel lateral con vida real de la run, cordura, tramo, reliquias y ficha del destino o la reliquia enfocada. Admite desplazamiento si el texto es largo.
- Atlas con curvas, flechas de avance, niveles y medallones. Distingue destinos disponibles, visitados, posición actual y destinos futuros.
- Ficha del refugio: muestra las acciones disponibles y la curación efectiva antes de entrar, 25 % de la vida máxima, redondeado hacia arriba y limitado a la vida faltante.
- Leyenda de los cinco tipos de nodo y menú con continuar, movimiento ambiental y guardar/salir.

## Movimiento y entrada

El mapa aparece con fundido y entrada suave de símbolos. Las rutas disponibles tienen pequeños puntos de avance; el hover anima el glifo sin mover el área de clic. Viajar muestra el nombre del destino durante el fundido. Mi posición devuelve la vista al avance actual. La opción de movimiento ambiental se conserva durante la sesión.

Tab enfoca destinos disponibles y controles; el foco muestra la ficha. Intro activa el control enfocado. Los menús mantienen el ciclo de Tab dentro de la ventana; Esc cierra la ventana o abre el menú. Mazo, Códice y Augurios mantienen sus controles existentes.

## Integridad de la run

La proyección de coordenadas solo ocurre al dibujar: no modifica posiciones ni conexiones guardadas. Se conserva el scroll vertical. No se cambia el generador ni el reparto de encuentros. El dibujo no consume azar global.

El controlador valida disponibilidad, cordura, pertenencia al mapa y estado visitado antes de viajar. Bloquea entrada durante la transición y con ventanas abiertas. Un refugio no puede curar repetidamente por una ráfaga de clics. La selección de combate conserva la entrega del enemigo, el guardado y el cambio de escena originales.

## Verificación

`tests/map_ui_regression.tscn` cubre foco, iconos, HUD, leyenda, menú, ciclo de teclado, reliquias, rechazo de destinos inalcanzables, 25 clics sobre un refugio, curación, posición actual, azar y visibilidad por cordura. Se incluye en el ejecutor general. La prueba de vida espera a que termine la transición antes de simular una nueva selección.

Se revisan capturas a 1920×1080 y 1280×720, incluyendo entrada, leyenda, menú, reliquias y umbral final. El proyecto de validación usa guardados separados en ValdrisValidation.
