# VALDRIS — Contexto de Proyecto para Claude Code

## Qué es este proyecto

Valdris es un deckbuilder roguelike 2D desarrollado en Godot 4, inspirado en Slay the Spire, ambientado en el universo de El Rey Amarillo de Robert W. Chambers. El jugador explora las ruinas de Valdris, un reino mesopotámico destruido cuando Hastur fue atraído (no invocado) por una obra de teatro ritual.

El desarrollador es principiante en Godot. Explica siempre qué hace el código que escribes, en términos simples, después de escribirlo. No asumas conocimiento previo de GDScript ni de la arquitectura de Godot.

---

## Estado actual del desarrollo

**Fase activa: Fase 1 — Mes 1 — La carta funciona**

Objetivo del mes: una carta en pantalla que se puede jugar y tiene efecto sobre un enemigo con barra de vida.

No implementar nada fuera de la fase activa sin confirmación explícita del desarrollador.

---

## Estructura de carpetas del proyecto

```
valdris/
├── scenes/
│   ├── combat/          # Escena principal de combate
│   ├── cards/           # Escenas individuales de cartas
│   ├── enemies/         # Escenas de enemigos
│   ├── ui/              # Interfaz de usuario
│   └── map/             # Mapa de navegación (Fase 3)
├── scripts/
│   ├── combat/          # Lógica de combate y turnos
│   ├── cards/           # Sistema de cartas y mazo
│   ├── enemies/         # IA y comportamiento de enemigos
│   ├── sanity/          # Sistema de cordura
│   └── data/            # Recursos de datos (cartas, reliquias)
├── resources/
│   ├── cards/           # CardData resources
│   ├── enemies/         # EnemyData resources
│   └── relics/          # RelicData resources
├── art/
│   ├── cards/           # Arte de cartas
│   ├── enemies/         # Sprites de enemigos
│   └── ui/              # Elementos de interfaz
└── audio/
    ├── music/           # Música ambiental
    └── sfx/             # Efectos de sonido
```

---

## Sistema de energía

- 3 puntos de energía por turno
- No acumula entre turnos
- Cada carta tiene un coste en energía
- Al inicio del turno la energía se restaura a 3

---

## Especificaciones visuales

### Resolución del juego
- Resolución base: 1920x1080
- Modo: 2D, pantalla completa con letterboxing
- Viewport stretch mode: canvas_items

### Dimensiones de carta — proporción Magic 63:88
- Vista en mano: 180x252 px
- Vista seleccionada (hover): 207x290 px (+15%)
- Vista detalle (mantener presionada): 300x420 px
- Vista mazo (miniatura): 90x126 px
- Arte de trabajo: 630x880 px
- Border radius: 10px en vista mano, 16px en vista detalle

### Zonas de la carta (vista en mano 180x252)
- Header: 36px — nombre y coste de energía
- Badge: 18px — categoría y subtipo
- Arte: 88px — ilustración placeholder
- Divider: 1px
- Efecto: variable — texto mecánico principal
- Flavor comprimido: 1 línea con ellipsis, tooltip al hover
- Transformaciones: 1 línea comprimida, tooltip al hover
- Footer: 17px — rareza y personaje

### Colores por personaje
- Clea: #C8A84B (dorado fe) — fondo #1A1408
- Darys: #85B7EB (azul pálido Varek) — fondo #060E18
- Aradav: #5A7A48 (verde musgo) — fondo #0A1208
- Varen: #534AB7 (púrpura oscuro) con acento dorado #C8A84B en el coste — fondo #0E0C22
- Cartas comunes: #B4B2A9 (pergamino crema) — fondo #F5F0E8

### Categorías de carta — colores de badge
- Ataque: color del personaje
- Habilidad: color del personaje
- Poder: color del personaje más oscuro
- Cordura: azul profundo #3C3489

### Configurar en Project Settings de Godot
- Display > Window > Size > Viewport Width: 1920
- Display > Window > Size > Viewport Height: 1080
- Display > Window > Stretch > Mode: canvas_items
- Display > Window > Stretch > Aspect: expand

---

## El personaje activo — CLEA

**Color:** Dorado fe — `#C8A84B`. En alta cordura dorado brillante. En baja cordura rojo sangre.

**Pasiva — Convicción:**
- Cordura 75%+: primera carta de cada turno cuesta 1 energía menos
- Cordura 50-74%: Convicción falla el 40% de los turnos aleatoriamente
- Cordura 25-49%: Convicción desaparece. Aparece Rabia: gana 1 de fuerza permanente por turno
- Cordura 0-24%: Rabia activa + primera carta del turno se juega obligatoriamente al azar (coste 0)

**Mazo inicial — 5 cartas:**

1. **Golpe Consagrado** — Ataque, coste 1 — Haz 6 de daño. Si es la primera carta jugada este turno, haz 10.
2. **Escudo de la Fe** — Habilidad, coste 1 — Gana 8 de bloqueo. Si cordura >75%, gana 4 adicionales.
3. **Doctrina Pálida** — Poder, coste 2 — Al inicio de cada turno gana 2 de bloqueo por cada carta sagrada en mano. Dura 4 turnos, mantenimiento 1.
4. **Plegaria Menor** — Cordura, coste 1 — Restaura 8 de cordura. Roba 1 carta.
5. **Avanzar** — Ataque, coste 0 — Haz 3 de daño. Exhaust.

**Tags de cartas:**
- `sagrado`: activa sinergias de fe en alta cordura
- `exhaust`: la carta se elimina del mazo al usarse en ese combate

---

## Sistema de cordura

La cordura va de 0 a 100. Empieza en 100 cada run.

**Umbrales:**
- 75-100%: mundo normal, mecánicas base activas
- 50-74%: primeros murmullos, Convicción falla aleatoriamente
- 25-49%: salas ocultas visibles, lore oculto, Rabia activa
- 0-24%: lore prohibido, verdad sin filtros, máximo poder y máximo riesgo

**Transformación de cartas:** al cruzar un umbral, ciertas cartas cambian automáticamente de versión. Ejemplo: Golpe Consagrado → Golpe Fracturado al 50% → Golpe Ciego al 25%.

**Efectos visuales de cordura:**
- 75%+: pantalla normal
- 50-74%: aberración cromática sutil en bordes
- 25-49%: viñeta oscura, texto de murmullos flotantes
- 0-24%: efectos visuales intensos, pantalla con distorsión

---

## El primer enemigo — EL COSECHADOR

**Descripción narrativa:** lo que fue un agricultor de Valdris. Sus herramientas forman parte de su cuerpo ahora. Hoz, azada y cuerda son extensiones de él. Sigue cosechando.

**Stats base:**
- Vida: 45
- Sin bloqueo base

**Patrón de intenciones — ciclo fijo de 4:**

1. **Segar** — Ataque, 8 de daño
2. **Atar** — Debilitar, aplica 2 de Vulnerable al jugador
3. **Cosechar** — Ataque, 14 de daño. Si el jugador tiene Vulnerable activo, hace 20 de daño
4. **Preparar el Campo** — Acumular, gana 3 de fuerza este turno

El ciclo vuelve a Segar después de Preparar el Campo.

**Murmullos** (texto flotante que aparece durante ciertas intenciones):
- Segar: `"...la cosecha estaba lista..."`
- Cosechar: `"...buena cosecha este año..."` — en baja cordura cambia a `"...no habrá cosecha el año que viene..."`

---

## Estados de combate

**Vulnerable:** el personaje que lo tiene recibe 50% más de daño de ataques. Dura X turnos definido al aplicarse.

**Débil:** el personaje que lo tiene hace 25% menos de daño con ataques. Dura X turnos.

**Exhaust:** la carta se elimina del mazo al usarse. No vuelve en ese combate.

**Fuerza:** cada pila de fuerza añade 1 de daño a cada ataque. Permanece todo el combate.

**Bloqueo:** absorbe daño este turno. Se pierde al inicio del siguiente turno del que lo tiene.

---

## Sistema de turnos — secuencia exacta

**Turno del jugador:**
1. Restaurar energía a 3
2. El bloqueo del jugador del turno anterior se elimina
3. Aplicar efectos de inicio de turno (poderes activos, estados)
4. Robar 5 cartas del mazo (o las que queden)
5. El jugador juega cartas hasta quedarse sin energía o pasar
6. Al pasar: las cartas en mano van al descarte
7. Los estados temporales del jugador se reducen en 1

**Turno del enemigo:**
1. El bloqueo del enemigo del turno anterior se elimina
2. El enemigo ejecuta su intención actual
3. El índice de intención avanza al siguiente en el patrón
4. Los estados temporales del enemigo se reducen en 1

---

## Convenciones de código

- Todos los scripts en GDScript 4
- Nombres de archivos en snake_case: `combat_manager.gd`, `card_data.gd`
- Nombres de clases en PascalCase: `CombatManager`, `CardData`
- Señales para comunicación entre nodos, no llamadas directas entre escenas distantes
- Los datos de cartas, enemigos y reliquias son Resources de Godot, no diccionarios hardcodeados
- Comentarios en español para narrativa y diseño, en inglés para lógica técnica

---

## Lo que NO implementar todavía

- Sistema de mapa y navegación entre salas (Fase 3)
- Múltiples personajes — solo Clea por ahora
- Sistema de reliquias (Fase 3)
- Múltiples enemigos — solo El Cosechador por ahora
- El sistema completo de cordura con efectos visuales (Fase 2)
- Transformaciones de cartas por umbral de cordura (Fase 2)
- Arte final — usar placeholders de color con texto

---

## Prioridad de implementación — Mes 1

En este orden exacto:

1. Estructura de carpetas del proyecto
2. CardData resource con los campos necesarios
3. Una carta funcional en pantalla (Golpe Consagrado)
4. Un enemigo con barra de vida (El Cosechador)
5. Sistema de energía básico
6. Jugar una carta tiene efecto sobre el enemigo
7. El turno del enemigo ejecuta una intención
8. El combate termina cuando alguien llega a 0

---

## Referencias de diseño

- **Referencia mecánica principal:** Slay the Spire
- **Referencia narrativa:** Darkest Dungeon (tono), El Rey Amarillo de R.W. Chambers (universo)
- **Referencia visual:** ilustración digital oscura con paleta restringida, influencias mesopotámicas

---

## Glosario de Valdris

- **Sello:** la barra de "vida" de Varen (personaje secreto), no implementar aún
- **Presencia de Hastur:** segunda barra de Varen, no implementar aún
- **Marca de Ioth:** estado exclusivo de Darys (personaje), no implementar aún
- **Fractura:** estado exclusivo de Aradav (personaje), no implementar aún
- **Ecos de la Canción:** cartas generadas de coste 0, exclusivas de Aradav, no implementar aún
- **Cartas de Custodio:** cartas generadas de coste 0, exclusivas de Varen, no implementar aún
- **Exhaust:** la carta desaparece del mazo al usarse en ese combate
- **Sagrado:** tag de carta que activa sinergias de Clea en alta cordura
- **Murmullos:** texto flotante narrativo que aparece durante intenciones de enemigos

---

## Notas de desarrollo

Este es un proyecto de un desarrollador principiante. Cuando escribas código:

1. Escríbelo completo y funcional, no pseudocódigo
2. Explica qué hace cada sección después de escribirla
3. Si hay múltiples formas de hacer algo, elige la más simple para principiantes
4. Cuando algo pueda romperse fácilmente, avisa de antemano
5. Sugiere cómo probar que lo que acabas de implementar funciona correctamente
6. Si el desarrollador pide algo fuera de la fase actual, recuérdalo amablemente y pregunta si quiere cambiar de fase

La biblia narrativa completa existe en documentos separados. Este archivo cubre solo lo necesario para el desarrollo actual.
