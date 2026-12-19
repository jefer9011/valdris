# Estabilidad y validación de Valdris

Cambios del 17 de noviembre de 2026.

## Resolución de combate

Una carta válida se resuelve por completo antes de aceptar otra carta, terminar el turno o guardar. La condición de primera carta se captura antes de incrementar el contador. Los intentos sin objetivo o energía no conceden estadísticas ni consumen recursos. Los ataques enemigos también terminan antes de avanzar sus estados. La derrota y victoria son estados terminales.

La identidad base de una carta siempre vuelve al descarte/exhaust. Al cambiar la cordura, su coste y sus efectos provienen de get_version_for_sanity; nombre y arte siguen siendo los de la carta poseída. Una versión se captura al comenzar la jugada: los cambios de cordura de esa jugada no la sustituyen a mitad de su resolución. Los poderes ya activados conservan los efectos de la versión que se jugó.

Rabia concede fuerza en Rabia y Locura, como especifica el diseño; no en Dorado ni Murmullos. El robo inicial se inicia después de conectar las señales para entregar las cinco cartas.

## Guardado

El snapshot de combate v2 guarda todas las pilas, la identidad base y el bloqueo por Locura de cada carta en mano, enemigos y esbirros con estados e intención, Convicción, efectos retrasados, poderes y modificadores de la siguiente carta. Restaurar no repite efectos de reliquias ni cuenta una nueva caída a Locura.

Los archivos anteriores siguen cargando con valores por defecto. No es posible reconstruir esbirros o efectos que un archivo antiguo nunca guardó. El guardado escribe primero un recurso temporal y luego reemplaza el archivo final; si falla, guardar y salir mantiene abierta la partida y muestra un mensaje.

La progresión persiste cartas pendientes y resumen de logros. Un catálogo compartido permite recuperar las cartas de logros antiguos que quedaron sin conceder. Cargar otro slot reemplaza también las listas pendientes.

## Rutas

Cada nodo con salidas conserva al menos un destino sin requisito de cordura. Se aplica al generar mapas y al mostrar mapas existentes. Las rutas especiales siguen existiendo como alternativas.

## Auditoría de contenido

El inventario sigue en 95 recursos de cartas: 63 con nivel cero y 32 versiones superiores. No se añadieron cartas nuevas.

Se conectaron los efectos descritos de: Cosecha Roja, Hoz de la Sacerdotisa, Inquisición de Oro, Mazo de Karuun, Relicario de Ur, Golpe Ciego, Cosecha del Atardecer, Ofrenda del Luciente, Tablilla de la Verdad Blanca, Ungüento del Olvido, Máscara Fracturada, Silencio de los Pálidos, Pilares de la Cordura, Cera de los Pálidos, Ecos de Giramecia, Carga de Rabia, Aliento de Hali, Tablilla del Destino Ciego, Eclipse de Valdris, Sello de Karuun y Guardia de Zigurats.

Los poderes con regeneración negativa ahora pierden cordura. Fragmento de Carcosa reacciona a una pérdida real, no a un valor absoluto negativo imposible. El bloqueo condicional funciona aunque el bloqueo base sea cero. Trascendencia Amarilla restaura los 50 puntos que promete su texto. Doctrina Pálida y Doctrina de las Sombras conservan mantenimiento cero, pues su texto no anuncia un coste por turno.

Las nueve cartas bloqueadas sin logro asociado se añadieron a grupos existentes:

- Mártir: Cenizas de Giramecia, Cera de los Pálidos, Despertar de la Cosecha.
- Bastión: Pilares de la Cordura.
- Verdugo: Voz de la Cripta.
- Descenso: Susurros de Casilda, Tablilla del Destino Ciego.
- Devoto: Ofrenda del Luciente, Cáliz de los Pálidos.

Estos grupos son una decisión de implementación revisable; no cambian los requisitos de los cinco logros. Los logros ya obtenidos recuperan sus nuevos pendientes al cargar.

## Métricas para partidas completas

Al finalizar una expedición se escribe un JSON local en `user://metrics/`. En macOS, con el proyecto original, corresponde a `~/Library/Application Support/Godot/app_userdata/Valdris/metrics/`.

Los datos incluyen segundos activos en la expedición (excluyendo menú principal y pausa), resultados, nivel de mapa, combates, turnos con cordura y vida, cartas base/efectivas jugadas y coste pagado, recompensas ofrecidas, elegidas y omitidas. La derrota en evento también cierra las métricas. Las métricas viajan en el guardado al interrumpir una partida. No se envían a servicios externos.

Las tasas de victoria, cartas dominantes y curvas de dificultad deben evaluarse con expediciones humanas completas. No se afirma que el balance esté validado. No se añadieron cartas ni se ajustó globalmente la dificultad con datos sintéticos: primero deben medirse las reglas corregidas.

## Pruebas repetibles

Ejecutar desde la raíz del proyecto:

```sh
python3 tests/run_regressions.py --godot /Applications/Godot.app/Contents/MacOS/Godot
```

El ejecutor crea una copia temporal, importa sus recursos y usa un directorio de guardados exclusivo llamado ValdrisValidation. No modifica project.godot ni las partidas originales. La escena de pruebas se niega a ejecutarse si detecta un directorio de usuario ajeno a la validación.

La suite cubre 300 semillas de mapa y ocho valores límite de cordura, combate con escenas reales, primeras cartas, jugadas inválidas y simultáneas, transformaciones reversibles, efectos condicionales, poderes, sacrificios, guardado con minions y compatibilidad con progresión antigua. Un segundo proceso comprueba que el guardado sobrevive al cierre real de la primera instancia.

Estas pruebas no sustituyen revisar la interfaz, audio, sensación de control y balance jugando.
