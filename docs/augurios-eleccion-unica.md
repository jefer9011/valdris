# Augurios: una resolución por evento

La elección se reserva de forma síncrona antes de mostrar el resumen o esperar animaciones. Las opciones, el rechazo y los resultados del minijuego comparten ese bloqueo; ningún segundo callback puede entregar otra recompensa ni aplicar otro castigo. Todos los botones se desactivan desde el primer clic.

Continuar tiene un bloqueo independiente: solo está disponible después de resolver y solo puede emitir una salida. El botón de derrota tampoco puede consolidar la run varias veces. Cada nuevo evento restablece estos estados.

El selector compartido de cartas también reserva aceptar o saltar antes de guardar o iniciar su fundido. Las notificaciones de cartas y reliquias desactivan Aceptar al pulsarlo.

`tests/event_choice_regression.tscn` simula ráfagas de 25 clics en la misma opción y otras opciones, rechazo, resultados de minijuego, continuar, aceptar cartas y saltar. Comprueba los cambios reales en vida, fuerza, mazo y señales de salida. Incluida en `tests/run_regressions.py` con datos aislados.
