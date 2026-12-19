# Dirección musical de la expedición

Mapa, combates normales y resultados comparten `map_ambient_song`. Cambiar entre esos contextos conserva el mismo AudioStreamPlayer: la canción mantiene su posición. La limpieza de SFX, latidos y susurros sigue ocurriendo al abandonar el combate.

Los élites usan la antigua música de combate normal (`combat_normal_song`) como acento de encuentro especial. La Congregación comienza con la canción de introducción/título y cambia a `combat_boss_song` al entrar en fase II. La clasificación usa los recursos reales de los pools, sin añadir condiciones a las partidas guardadas.

Los eventos pueden declarar MusicMood.INHERIT, QUIET o TENSE. INHERIT conserva la música de la escena; QUIET usa la pista de descanso/piano (`resting_song`) a -20 dB; TENSE usa la antigua música de combate. Los cambios de pista se funden durante 0,9 segundos. Los contextos de menú y resultados limpian los ambientes salientes de inmediato. La música de fase se restaura según el estado guardado del jefe.

Músico Ciego y Biblioteca Inversa usan QUIET. Pequeña Congregación usa TENSE. Los demás eventos conservan la música anterior. Al cerrar o destruir un evento que cambió la música, vuelve al contexto anterior, siempre que otra escena no haya tomado ya el control del audio.

El refugio conserva explícitamente la canción del mapa y su fogata. No se le asigna el piano.

Las pruebas de audio verifican continuidad del reproductor entre mapa/combate/resultados, selección de pista por enemigo, piano y volumen tras el fundido, cierre e interrupción de eventos y limpieza de ambientes de cordura. Se comprueban además finales, opciones de evento, refugio, mapa e interfaz de batalla.
