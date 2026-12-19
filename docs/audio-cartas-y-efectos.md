# Audio de cartas y efectos

La paleta sustituye los pitidos de una sola onda por WAV originales a 44,1 kHz: papel filtrado y granulado para manipular cartas, transitorios graves para golpes, parciales metálicos para escudos y resonancias inestables para poderes y cordura. No utiliza muestras de terceros.

Hay 19 efectos con tres variantes cada uno. AudioManager elige sin repetir consecutivamente y aplica una variación pequeña de tono. Usa un generador aleatorio independiente: escuchar efectos no cambia el mazo, el mapa ni los resultados de combate.

La familia de la carta determina el sonido de lanzamiento. El impacto se reproduce al resolver daño real; si el escudo absorbe parte del golpe y se pierde vida, se oyen ambas capas. Se mantienen música, susurros y ambientes existentes. Los efectos conservan el control de volumen SFX y se detienen al cambiar de contexto.

Los WAV están en `audio/sfx/designed`. `tools/build_sfx.py` permite regenerarlos de forma determinista y produce una muestra de escucha. Los picos individuales están limitados, con fundidos para evitar cortes bruscos. El pool reutiliza hasta 12 reproductores y prioriza los libres. Los sonidos de manipulación repetidos muy rápidamente tienen un intervalo mínimo.

Validación: `tests/audio_regression.tscn`, incluida en `tests/run_regressions.py`, comprueba los 57 archivos, variantes, ausencia de bucles, independencia del azar de la partida, límite de repetición y limpieza al salir.

## Separación de familias

El papel queda reservado a robar, descartar y manipular. El cierre de turno usa dos golpes mecánicos secos antes del descarte; cada carta suena al iniciar su salida y una mano vacía no genera ruido de cartas. El lanzamiento de ataque es breve y discreto; el impacto grave se reserva al daño real. El escudo usa parciales metálicos agudos sin roce; la cordura usa batimientos graves sin ruido, y el poder una resonancia ritual.
