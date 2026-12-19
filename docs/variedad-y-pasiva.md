# Identidad de encuentros y pasiva

La pasiva de Clea recibe hover en toda la fila de icono y nombre (160 × 52), muestra contorno de foco y admite teclado. La ayuda se coloca al lado. Clea se desplaza 64 píxeles hacia la derecha.

Siete retratos nuevos distinguen Escriba, Heraldo, Susurro, Acólitos, Viuda, Guardián y Vareth. Ilustraciones generadas mediante la herramienta integrada image_gen; el archivo de entrega de artes incluye los prompts completos.

Los Acólitos anuncian ráfagas: cada golpe calcula fuerza, debilidad, vulnerabilidad y bloqueo por separado. La Viuda drena: solo cura el daño que llega a la vida, hasta el límite anunciado y sin superar su vida máxima. Escriba, Heraldo y Susurro tienen ciclos diferenciados y pistas tácticas en sus intenciones. La vida máxima existente se conserva por compatibilidad con combates guardados.

La distribución del mapa evita repetir las dos últimas identidades de la ruta cuando hay alternativas, prioriza enemigos menos usados y reserva una selección inicial para las tres primeras columnas. Usa un generador independiente y determinista. Los mapas guardados antiguos migran únicamente encuentros pendientes; conservan nodos visitados y el combate activo. La versión de distribución se guarda para evitar nuevos sorteos.

Validación: tests/encounter_variety_regression.tscn cubre distribución, migración, foco, hover nativo, posicionamiento, ráfagas y drenaje. Está incluido en tests/run_regressions.py.

Orientación: cada recurso declara si el retrato original mira hacia la derecha; EnemyVisual lo refleja horizontalmente para enfrentar a Clea. La inversión afecta solo la ilustración, sin alterar nombres, cifras ni intenciones. El Cosechador conserva su orientación original.
