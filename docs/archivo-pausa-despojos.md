# Continuidad del diseño ritual

El tema de Augurios se extiende al códice, visor de mazo, pausa y selector de reliquias (incluido «Despojos de la carnicería»).

- El códice separa estadísticas, logros y colección rescatada, explica el estado vacío, adapta las columnas y mantiene un cierre visible. Las cartas conservan su detalle; Escape vuelve primero del detalle al archivo.
- El mazo conserva pilas, contadores, filtro e inspección de efectos y transformaciones. La inspección tiene desplazamiento propio. El estado sin resultados es explícito. Las cartas admiten foco de teclado y la selección solo se emite una vez.
- La pausa se centra mediante contenedores y distingue continuar, guardar y salir sin guardar. Mantiene las acciones existentes y muestra turno, vida y cordura. Una salida iniciada bloquea acciones repetidas y Escape no la cancela a mitad del fundido.
- Las reliquias se presentan como ofrendas con nombres serif, efecto y rareza legibles. No se agitan los textos con cordura baja. Elegir o rechazar es una sola decisión y los controles quedan bloqueados desde la primera activación.

Se conserva el arte y el comportamiento de las cartas. El tema compartido incorpora el campo de búsqueda. No se modifican el balance, el catálogo ni los datos de progreso.

`archive_ui_regression` comprueba pilas, filtro, estados vacíos, inspección, selección única, cierre, códice y detalle, pausa y exclusión entre recoger/rechazar reliquias. Su modo `--capture` permite revisar el render; validado a 1920×1080 y 1280×720 con guardados aislados.
