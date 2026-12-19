# Batalla: continuidad del diseño ritual

La presentación se organiza con una cabecera común, dossier de Clea a la izquierda, objetivos en el centro y una franja inferior para mano y acciones. `BattleRitualLayout` aplica el tema al finalizar la construcción de la escena y recalcula posiciones al cambiar la ventana. Conserva los nodos y señales que usa el combate.

- Cabecera: turno separado de la acción, acceso a códice, registro, mazo y pausa.
- Clea: emblema vectorial, vida, escudo, cordura actual/máxima, pasiva con nombre y estados abreviados con ayuda.
- Objetivos: nombre estable, intención textual con valor calculado, imagen o sustituto visible, escudo azul translúcido superpuesto a la vida y valor añadido al texto de vida. Se conserva el símbolo de los ataques que ignoran bloqueo.
- Mano: abanico dentro del espacio entre las acciones laterales; las cartas conservan su arte, reglas, transformaciones y gestos.
- Paneles: registro con texto mayor y cierre; ayudas recolocadas como grupo; inspección, navegación, resultados y herramientas con el mismo tema. Las reliquias y herramientas disponen de desplazamiento para listas largas.
- Cordura: el ojo y los sellos permanecen ligados a sus mecánicas; el dossier no se tiñe por completo y la ayuda de arrastre se oculta cuando aparece el aviso del ojo.

La barra de vida tiene un modo ritual optativo. El mapa conserva su tamaño y los textos numéricos actuales. El escudo se superpone a la sangre con relleno translúcido y borde azul. La cifra «ESC 12» aparece sobre el propio tramo azul, mientras «50 / 50» ocupa el espacio restante. No hay recuadro azul adicional ni etiqueta VIDA. Los escudos pequeños disponen de un ancho mínimo para que se lea el valor. Si llega a cero, desaparecen el relleno y el texto de escudo; no queda una fila reservada. El relleno se limita al ancho de la barra, pero el número conserva el valor completo aunque supere la vida máxima. Los popups de golpes conservan sus dos filas y carriles, con posiciones ajustadas para la nueva composición.

El fondo y el emblema de Clea son trazados nativos, sin imágenes descargadas ni dependencia de servicios externos. Las ilustraciones existentes de cartas y enemigos se conservan.

`battle_ui_regression` comprueba superposición, proporción, cifras en una misma línea y ocultación de escudo cero, datos, ayudas sin solapamiento, inspección, mano amplia, cordura cero y separación de tres objetivos. El render se revisa a 1920×1080 y 1280×720; las reglas de daño, energía, guardado, recompensas y victoria se verifican con el resto de regresiones.
