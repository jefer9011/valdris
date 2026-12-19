# Refugio de expedición

El refugio es una zona de descanso compartida, sin retrato, texto, pasiva ni dependencia de Clea. La implementación actual utiliza los recursos de vida y cordura que ya posee RunState. Si un futuro personaje sustituye la cordura por otro recurso, la regla de recuperación puede adaptarse en RestRules sin reescribir la escena.

## Una acción por visita

- Restañar: cura el 25 % de la vida máxima, redondeado hacia arriba y limitado a lo que falte. Ejemplo: 50 de vida máxima permite recuperar 13.
- Recobrar el aliento: recupera hasta 15 de cordura sin superar el máximo.
- Abandonar una carga: elimina una sola copia de una carta normal del mazo de esta run, previa confirmación. Excluye maldiciones y estados; conserva un mínimo de 5 cartas.

La interfaz informa los valores efectivos y desactiva acciones sin beneficio o sin cartas elegibles. Abrir, inspeccionar y cancelar la selección de carta no consume el descanso. Continuar sin descansar sí finaliza la visita. Guardar y salir permite retomarla sin gastar la acción.

## Guardado

`pending_rest_node_idx` se guarda tanto en RunState como en RunData; su valor predeterminado -1 hace compatibles los guardados antiguos. Al entrar al nodo se marca visitado y pendiente, sin curación automática. Al resolver una acción se aplica su efecto y se limpia el pendiente en el mismo guardado. Si falla, se restauran los datos en memoria y se permite reintentar.

El controlador rechaza visitas ajenas al mapa, repetidas o durante un combate. La UI bloquea inmediatamente sus botones al resolver. Reanudar una run con descanso pendiente vuelve a abrir el refugio; las visitas antiguas ya completadas no vuelven a otorgar beneficios.

## Ambiente y sonido

Brasero, brasas, arco y sombras se dibujan en Godot. Los textos y el ojo sugerido entre el humo cambian con la cordura. Los controles permanecen estables. Se respeta la opción de movimiento ambiental del mapa.

`audio/sfx/refuge_fire.wav` es una pista original sintetizada fuera del juego: 24 segundos, estéreo, PCM de 16 bits a 24 kHz. Combina ruido filtrado, pequeños estallidos amortiguados de leña y brasas y un solapamiento de un segundo para formar un bucle continuo. No contiene muestras externas ni el sonido de pergamino de las cartas.

Un AudioStreamPlayer local al refugio reproduce el fuego por SFX a -17 dB con entrada y salida suaves. La canción del mapa conserva su reproductor y su posición durante toda la visita. No se sustituye por la pista de descanso. El reproductor se detiene al salir o destruirse la UI; la música del mapa continúa. Al salir normalmente o guardar/salir, se reproduce una única ráfaga de viento con siseo de brasas de 0,56 segundos, mientras se desvanece el fuego. El bucle no se añade al registro global de loops.

## Verificación

La regresión específica cubre curación parcial, máximos, exclusión de maldiciones, duplicados, mínimo de mazo, cancelación, 25 intentos repetidos, guardado/reanudación, contexto musical, bucle de fuego y destrucción forzada. Vida y mapa actualizan sus pruebas para la elección explícita y el nuevo porcentaje. Se conserva la batería general.
