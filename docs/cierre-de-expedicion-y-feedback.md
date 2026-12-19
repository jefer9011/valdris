# Final de expedición, enemigos, audio y avisos de golpe

## Pantallas y condición de victoria

La victoria requiere que no quede ningún enemigo vivo, incluidos esbirros. La máquina de estados rechaza entrar en VICTORY antes de cumplir esa condición. Se eliminó el código que podía eliminar esbirros vivos dentro de la presentación de victoria.

Los combates intermedios muestran «Combate superado», los enemigos derrotados, la última carta y una elección opcional de recompensa. La carta ofrecida, seleccionada e inspeccionada es la versión base; no hereda Fuerza ni transformaciones de Locura de la batalla terminada.

El jefe final muestra «Expedición completada», quiénes fueron derrotados, la última carta y si se jugó por Impulso Ciego, vida/cordura/turnos y los desbloqueos. No exige elegir cartas o reliquias para una run que ya acabó. La victoria se registra antes de mostrar la pantalla y el guardado queda marcado como completado. Cerrar ahí no reanuda la run como activa ni registra la victoria dos veces.

El menú distingue una run activa («Continuar expedición») de una ranura con progreso permanente («Nueva expedición · Con progreso»). La nueva run conserva logros y estadísticas, pero comienza con estado de run limpio. No se modificaron guardados reales del usuario al aplicar este cambio.

## Enemigos visibles

La Congregación y sus dos esbirros tienen art_texture vacío en los recursos actuales. TextureRect sin textura no dibujaba un enemigo. Ahora cada enemigo sin arte tiene una representación nativa visible con nombre y rol. Los tres objetivos se distribuyen en una fila, separados y por encima de la mano. Los nombres permanecen legibles en Locura.

Esto es una representación de respaldo: no se añadió arte final de personajes. Las texturas existentes se siguen utilizando cuando están asignadas.

## Audio y cordura

AudioManager recibe contextos explícitos: menú, mapa, combate normal, jefe y resultados. Los cambios detienen las pistas, los sonidos puntuales y las transiciones que pertenecían a la escena anterior. La música se elige por contexto. Susurros y latido solo pueden activarse dentro del combate y se sincronizan también al cargar una partida con cordura baja.

Cada reproducción usa una copia del stream con el bucle configurado explícitamente, para que un sonido puntual no herede el estado de un loop. La victoria detiene música y ambientes de jefe; los resultados no reciben distorsión, ojo ni murmullos. Se redujo la aberración cromática de Locura para evitar que nombres e intenciones se lean como varias cifras superpuestas.

## Golpes que consumen escudo y vida

HitFeedback agrupa el resultado de un golpe en dos filas: «Bloqueado N» y «Vida −N». Son etiquetas con colores distintos, no dos números en la misma posición. Golpes sucesivos usan carriles separados. Estos avisos se dibujan en una capa por encima del efecto de cordura y por debajo de los menús. Los mensajes de escudo ganado conservan el signo positivo y la etiqueta «escudo».

## Validación

La prueba finale_regression completa un jefe real mediante Impulso Ciego con una carta de área. Comprueba visibilidad y separación de tres enemigos, rechazo de victoria prematura, aviso mixto y golpes consecutivos sin solapamiento, pantalla final explicativa, guardado terminado no reanudable, una sola victoria registrada, menú y nueva expedición sin ambientes anteriores.

Se ejecuta con tests/run_regressions.py junto con las pruebas previas de mapa, combate, daño, vida y carga entre procesos. Se revisaron capturas reales de Godot a 1920×1080 y 1280×720. Los datos usados pertenecen al entorno ValdrisValidation, separado de las partidas del usuario.
