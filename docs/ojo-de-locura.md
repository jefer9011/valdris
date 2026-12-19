# Ojo de Locura: presencia amenazante

Se sustituyó el óvalo claro y la esfera de fondo por una cuenca oscura con abertura almendrada, párpados orgánicos, vasos ramificados, iris dorado fibroso y pupila vertical. El ojo sigue al cursor con suavizado y pequeñas sacadas; respira y parpadea de forma espaciada, cerrando rápido y abriendo lentamente. No hay destellos de pantalla.

La intensidad de la mirada responde al valor de cordura dentro de Locura, sin cambiar los umbrales mecánicos ni las reglas de combate. Se mantiene detrás de enemigos, cartas y números de daño. Las grietas de la API anterior ahora producen una contracción leve de pupila.

El efecto usa dibujo nativo de Godot. La geometría se crea con un generador aleatorio privado y permanece estable entre fotogramas, sin consumir el azar usado por cartas o mapas. El centro y la escala responden al viewport; al ocultarse se detiene el procesamiento. El final de combate limpia también el objetivo de animación.

Controles del inspector: intensity regula la presencia, animation_enabled permite congelar el movimiento orgánico y follow_cursor controla por separado el seguimiento de la mirada.

La prueba eye_regression comprueba aislamiento del RNG, aparición/ocultación, posición, límites de mirada, geometría estable, animación desactivable, transiciones reales de cordura, fin de combate y ausencia de cambios de vida o energía. Se revisó el resultado en capturas reales de Godot dentro del combate. La suite se incluye en tests/run_regressions.py junto con las pruebas anteriores.

## Umbral visual actualizado

El ojo comienza a manifestarse en Rabia, con cordura inferior a 50, por lo que ya es visible a 30. Aumenta su presencia al acercarse a cero y desaparece al recuperar 50. Locura sigue comenzando por debajo de 25 para las reglas de cartas y pasivas. La visibilidad también se sincroniza al restaurar un combate.

## El ojo y la mano

- Menos de 50: el ojo observa, sin penalización adicional en la mano.
- Menos de 25: reclama una carta real de la mano. Un vínculo rojo la une al ojo y el reverso indica «Sellada por el ojo». Intentar usarla dirige la mirada hacia ella.
- Impulso Ciego mantiene una jugada gratis impuesta al inicio del turno. El ojo marca primero la carta durante 0,55 segundos; durante ese aviso no se pueden intercalar acciones.
- A cero: estado «Dominio del ojo», sin parpadeo, iris rojizo, pupila dilatada, mayor apertura y garras. Conserva el límite de una carta sellada y una jugada impuesta por turno, sin daño oculto adicional.
- Recuperar 25 de cordura rompe el sello inmediatamente. Volver a caer en el mismo turno no permite acumular sellos.
- El guardado conserva el sello y si el impulso ya se resolvió, evitando repetirlo al continuar.

Corregido el sorteo del sello para mazos cortos: se elige entre cartas realmente disponibles, no entre robos solicitados que podrían no ocurrir. La prueba `eye_hand_regression` cubre mazos cortos, señales visuales, recuperación, exclusión de acciones y persistencia.
