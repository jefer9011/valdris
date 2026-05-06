# VALDRIS — Contexto de Proyecto para Claude Code

## Qué es este proyecto

Valdris es un deckbuilder roguelike 2D desarrollado en Godot 4, inspirado en Slay the Spire, ambientado en el universo de El Rey Amarillo de Robert W. Chambers. El jugador explora las ruinas de Valdris, un reino mesopotámico destruido cuando Hastur fue atraído (no invocado) por una obra de teatro ritual.

El desarrollador es principiante en Godot. Explica siempre qué hace el código que escribes, en términos simples, después de escribirlo. No asumas conocimiento previo de GDScript ni de la arquitectura de Godot.

---

## Estado actual del desarrollo

**Fase activa: Transición Fase 1→2 — Sistema base completado**

Lo que ya está implementado y funcionando:
- Combate completo con máquina de estados (FSM)
- Sistema de cartas con transformaciones por umbral de cordura
- Sistema de cordura con 4 umbrales y señales
- Mapa procedural con 15 niveles (algoritmo Convergent Paths / Walker)
- 3 enemigos con intenciones cíclicas
- 78 recursos de cartas en `resources/cards/`
- Meta-progresión con logros y cartas desbloqueables
- Run state persistente entre escenas
- Sistema de targeting (SELF, SINGLE_ENEMY, ALL_ENEMIES, AREA_OR_NONE)
- Pool de cartas dinámico con desbloqueables
- UI: deck viewer, codex, debug menu, combat results, damage popups

No implementar nada fuera de lo acordado sin confirmación explícita del desarrollador.

---

## Estructura de carpetas del proyecto

```
valdris/
├── scenes/
│   ├── combat/          # combat_prototype.tscn — escena principal de combate
│   ├── cards/           # card_visual.tscn, test_golpe_consagrado.tscn
│   ├── enemies/         # enemy_visual.tscn
│   ├── map/             # map.tscn, map_node_visual.tscn
│   └── ui/              # main_menu, combat_results, deck_viewer, codex, debug_menu, etc.
│       └── components/  # damage_popup, sanity_bar, status_icon
├── scripts/
│   ├── combat/          # combat_prototype.gd, combat_state_machine.gd, deck_manager.gd
│   │                    # hand_manager.gd, card_effect_handler.gd
│   ├── cards/           # card_visual.gd
│   ├── enemies/         # enemy_visual.gd
│   ├── sanity/          # sanity_manager.gd
│   ├── map/             # map_generator.gd, map_data.gd, map_node_data.gd
│   │                    # map_node_visual.gd, map_ui.gd
│   ├── data/            # card_data.gd, card_pool_manager.gd, enemy_data.gd
│   │                    # run_state.gd, progression_manager.gd
│   └── ui/              # combat_ui.gd, health_bar.gd, tooltip.gd, deck_viewer.gd
│                        # codex_ui.gd, debug_menu.gd, targeting_line.gd, player_visual.gd
│                        # achievement_notifier.gd, combat_results_ui.gd, rescue_summary_ui.gd
│       └── components/  # damage_popup.gd, sanity_bar.gd, status_icon.gd
├── resources/
│   ├── cards/           # 78 CardData .tres — pool completo
│   ├── enemies/         # el_cosechador.tres, heraldo_menor.tres, susurro_del_rey.tres
│   └── relics/          # (vacío — Fase 3)
├── bibles/              # Biblias narrativas v1-v6 (.docx) y CLAUDE_1.md
├── bible/               # cartas.md, personajes.md, mundo.md (lore markdown)
├── art/
│   ├── cards/
│   ├── enemies/
│   └── ui/
└── audio/
    ├── music/
    └── sfx/
```

---

## Autoloads / Singletons activos

- **RunState** (`scripts/data/run_state.gd`) — datos persistentes de la run actual (salud, cordura, mazo, mapa, enemigo actual)
- **ProgressionManager** (`scripts/data/progression_manager.gd`) — meta-progresión, estadísticas y logros entre runs
- **CardPoolManager** (`scripts/data/card_pool_manager.gd`) — carga y filtra el pool global de cartas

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
- Clea: `#C8A84B` (dorado fe) — fondo `#1A1408`
- Darys: `#85B7EB` (azul pálido Varek) — fondo `#060E18`
- Aradav: `#5A7A48` (verde musgo) — fondo `#0A1208`
- Varen: `#534AB7` (púrpura oscuro) con acento dorado `#C8A84B` en el coste — fondo `#0E0C22`
- Cartas comunes: `#B4B2A9` (pergamino crema) — fondo `#F5F0E8`

### Categorías de carta — colores de badge
- Ataque: color del personaje
- Habilidad: color del personaje
- Poder: color del personaje más oscuro
- Cordura: azul profundo `#3C3489`

---

## CardData — campos implementados

```gdscript
# Identificación
id: String
is_initially_locked: bool      # Si true, requiere logro para desbloquear
card_name: String
card_type: CardType            # ATTACK, SKILL, POWER, SANITY
rarity: Rarity                 # COMMON, UNCOMMON, RARE, LEGENDARY
targeting_mode: TargetingMode  # SELF, SINGLE_ENEMY, ALL_ENEMIES, AREA_OR_NONE
energy_cost: int
description: String
flavor_text: String
tags: Array[String]            # "sagrado", "exhaust"
art_texture: Texture2D
video_path: String             # Para cartas con animación .ogv

# Daño (ATTACK)
damage: int
bonus_damage_first_card: int   # Extra si es la primera carta jugada en el turno

# Bloqueo (SKILL)
block: int
bonus_block_high_sanity: int   # Extra si cordura > 75
bonus_block_low_sanity: int    # Extra si cordura < 50

# Cordura y vida
sanity_restore: int
sanity_loss: int
self_damage: int

# Efectos secundarios
draw_count: int
energy_gain: int
strength_gain: int
vulnerable_apply: int
is_aoe: bool

# Poderes (POWER)
duration: int                  # Turnos que dura el poder
upkeep_cost: int               # Energía consumida al inicio de cada turno
block_per_sacred_card: int     # Bloqueo por carta sagrada en mano (Doctrina Pálida)
sanity_regen_per_turn: int
strength_on_sanity_loss: int
draw_per_turn: int

# Transformaciones por cordura
version_murmullos: CardData    # Versión al cruzar umbral 50%
version_rabia: CardData        # Versión al cruzar umbral 25%
version_locura: CardData       # Versión al cruzar umbral 0-24%
```

---

## El personaje activo — CLEA

**Color:** Dorado fe — `#C8A84B`. En alta cordura dorado brillante. En baja cordura rojo sangre.

**Vida:** 50 HP

**Pasiva — Convicción:**
- Cordura 75%+: primera carta de cada turno cuesta 1 energía menos
- Cordura 50-74%: Convicción falla el 40% de los turnos aleatoriamente
- Cordura 25-49%: Convicción desaparece. Aparece Rabia: gana 1 de fuerza permanente por turno
- Cordura 0-24%: Rabia activa + primera carta del turno se juega obligatoriamente al azar (coste 0)

**Mazo inicial — 7 cartas (implementado):**
1. Golpe Consagrado ×2
2. Escudo de la Fe ×2
3. Plegaria Menor ×1
4. Avanzar ×1
5. Cenizas de Ur ×1

**Tags de cartas:**
- `sagrado`: activa sinergias de fe en alta cordura
- `exhaust`: la carta se elimina del mazo al usarse en ese combate

**Arquetipo narrativo:** La Devota Caída — sacerdotisa de culto solar. Su fe es su armadura y su mayor vulnerabilidad.

---

## Diseño de los otros personajes — BIBLIA V5

### DARYS
**Color:** Azul pálido Varek `#85B7EB` — se blanquea en baja cordura.
**Mecánica central:** Percepción como motor — ve más cartas a menor cordura. Estado exclusivo: **Marca de Ioth** (acumulable sobre enemigos, ejecuta al final del turno si supera la vida actual).
**Pool:** 80 cartas — Ataque x25, Habilidad x25, Poder x15, Cordura x15.

### ARADAV
**Color:** Verde musgo `#5A7A48` — se dora al recordar en baja cordura.
**Mecánica central (Juramento — inversa):** Alta cordura = máquina de guerra (gana 1 fuerza al inicio de turno). Baja cordura = Memoria y Ecos activos.
- 75%+: Gana 1 fuerza al inicio de cada turno
- 50-74%: Sin fuerza; 30% de revelar lore al matar enemigos
- 25-49%: Cartas de ataque fallan 20%; cartas de Memoria con efectos duplicados
- 0-24%: Cartas de ataque fallan 35%; cartas de Memoria cuestan 0 automáticamente

**Estado exclusivo:** **Fractura** — acumulable sobre enemigos. Al inicio de cada turno enemigo recibe daño = pilas acumuladas. Ignora bloqueo. No decae sola.

**Mecánica única:** **Ecos de la Canción** — cartas de coste 0 generadas por cartas de Memoria y Luto. Se desvanecen al final del turno.
- Eco Guardián: gana bloqueo igual al próximo ataque enemigo antes de que ocurra
- Eco Guerrero: haz 8 de daño. Se desvanece al usarse
- Eco Centinela: al inicio del próximo turno enemigo interrumpe la primera intención (daño → 0)

**Arquetipos:** Fortaleza, Formaciones, Reconocimiento, Luto, Juramento Eterno.
**Pool:** 80 cartas — Ataque x25, Habilidad x25, Poder x15, Cordura x15.

**Mazo inicial Aradav — 5 cartas:**
1. Guardia de Puerta — Habilidad, 1 — Gana 8 bloqueo. Sin daño recibido este turno: +5. (→50%: Guardia Oxidada; →25%: Guardia Recordada + Eco Guardián)
2. Golpe de Formación — Ataque, 1 — Haz 7 daño. Última carta fue Habilidad: aplica 2 Fractura. (→50%: Golpe Torpe; →25%: Golpe Recordado aplica Fractura siempre)
3. Resistir — Habilidad, 0, Exhaust — Gana 5 bloqueo. Exhaust. (→25%: no hace Exhaust)
4. Grieta en la Armadura — Ataque, 1, Fractura — Haz 5 daño + 1 Fractura.
5. Jurar — Cordura, 1 — Restaura 8 cordura. Gana 4 bloqueo.

### VAREN
**Color:** Púrpura oscuro `#534AB7` con acento dorado `#C8A84B` en el coste.
**Vida:** 1 punto fijo permanente. Intocable mientras el Sello esté activo.
**Desbloqueo:** Solo disponible después de liberar a Varen en la Torre Invertida.

**Sistema de dos barras:**
- **El Sello** (0-100): barra principal, reemplaza la vida convencional
- **Presencia de Hastur** (0-100): barra secundaria que sube con eventos de cordura globales

**Estados según Presencia:**
- 0-33%: Sello estable. Cartas con efectos base
- 34-66%: Sello se erosiona 1 por turno. Cartas de Sello más poderosas
- 67-99%: Sello se erosiona 3 por turno. Cartas más poderosas desbloqueadas
- 100%: Crisis — 2 turnos para reducir Presencia o el Sello colapsa

**Pasiva — Equilibrio:**
- Sello > Presencia: primera carta del turno cuesta 0
- Sello = Presencia: todas las cartas cuestan 1 menos ese turno (estado más eficiente)
- Presencia > Sello: cartas de Canción ganan efectos adicionales (más peligroso y poderoso)

**Cartas de Custodio generadas (coste 0, se desvanecen al final del turno):**
- Carta de Ur-Sabet: interrumpe la primera intención enemiga este turno
- Carta de Lugal-Esh: reduce la Presencia en 5
- Carta de Dumu: haz daño = Sello perdido en este combate
- Carta de Kahir: refuerza el Sello en 8

**Arquetipos:** Sello Reforzado, Filo del Abismo, Voz del Padre, Custodios.
**Pool:** 60 cartas — Sello x18, Canción x18, Presencia x12, Custodios x12.

**Mazo inicial Varen — 4 cartas:**
1. Primera Estrofa — Sello, 0 — Refuerza el Sello en 8. Si Presencia >50%: refuerza 16.
2. Voz de Ishia — Canción, 1 — Haz 6 daño. Reduce Presencia en 5. (escala con Presencia)
3. Eco del Juramento — Custodios, 1 — Genera Carta de Kahir. Refuerza Sello en 4.
4. Tensión del Sello — Presencia, 0 — Si Presencia > Sello: haz 12 daño. Si Sello > Presencia: refuerza Sello en 6.

---

## Sistema de cordura

La cordura va de 0 a 100. Empieza en 100 cada run.

**Umbrales implementados (SanityManager):**
- `DORADO` — 75-100%: mundo normal, mecánicas base activas
- `MURMULLOS` — 50-74%: primeros murmullos, Convicción falla aleatoriamente
- `RABIA` — 25-49%: salas ocultas visibles, lore oculto, Rabia activa
- `LOCURA` — 0-24%: lore prohibido, verdad sin filtros, máximo poder y máximo riesgo

**Señales del SanityManager:**
- `sanity_changed(new_value: int)` — se emite en cada cambio
- `threshold_changed(new_threshold: Threshold)` — se emite al cruzar umbral

**Transformación de cartas:** `get_version_for_sanity(threshold_index)` devuelve la versión correcta de la carta. Las cartas tienen campos `version_murmullos`, `version_rabia`, `version_locura`.

**Efectos visuales de cordura (pendiente de implementar):**
- 75%+: pantalla normal
- 50-74%: aberración cromática sutil en bordes
- 25-49%: viñeta oscura, texto de murmullos flotantes
- 0-24%: efectos visuales intensos, pantalla con distorsión

---

## Enemigos implementados

### EL COSECHADOR (`el_cosechador.tres`)
**Vida:** 45 — **Sin bloqueo base**

Patrón de intenciones — ciclo fijo de 4:
1. **Segar** — Ataque, 8 de daño
2. **Atar** — Debilitar, aplica 2 de Vulnerable al jugador
3. **Cosechar** — Ataque, 14 de daño. Con Vulnerable activo: 20 de daño
4. **Preparar el Campo** — Acumular, gana 3 de fuerza este turno

Murmullos: Segar → `"...la cosecha estaba lista..."` / Cosechar → `"...buena cosecha este año..."`

### HERALDO MENOR (`heraldo_menor.tres`)
Enemigo de rango medio, aparece en nodos de combate del mapa procedural.

### SUSURRO DEL REY (`susurro_del_rey.tres`)
Enemigo de rango medio-alto, aparece en nodos de combate del mapa procedural.

### LA CONGREGACIÓN (`la_congregacion.tres`)
**Boss del Anillo Verde** (Nivel 14). Exclusivo del nodo BOSS.
**Vida:** 125 HP — **Fase 2 al <50% HP (Desesperación)**

Mecánica de invocación:
- Puede invocar 2 minions: **El Que Golpea** (25 HP, ataque 8/turno) y **El Que Llora** (25 HP, -8 cordura/turno).
- Si los minions ya existen, gana 8 de Bloqueo en su lugar.
- **Fase 2 (<65 HP):** Daño y cordura aumentan +50%. Minions más agresivos (+30%).

Ciclo de 5 intenciones:
1. **Rogar** — SANITY_ATTACK 12
2. **Aplastar** — ATTACK 14
3. **Congregarse** — SUMMON_AND_BLOCK (Invoca minions + 8 Bloqueo)
4. **Gritar al Cielo** — SANITY_ATTACK 10 + aplica 2 DÉBIL
5. **Sepultar** — ATTACK_IGNORE_BLOCK 18 (Ignora bloqueo completamente)

**Minions:**
- `minion_golpeador.tres`: 25 HP. "Golpear" (Attack 8).
- `minion_susurrador.tres`: 25 HP. "Llorar" (Sanity Attack 8).

**Soporte multi-enemigo:**
- `combat_prototype.gd` ahora maneja un array `active_minions` y ejecuta turnos para todos los enemigos.
- La victoria se otorga solo cuando el boss Y todos los minions están muertos.

---

## Estados de combate

**Vulnerable:** recibe 50% más de daño de ataques. Dura X turnos.

**Débil:** hace 25% menos de daño con ataques. Dura X turnos.

**Exhaust:** la carta se elimina del mazo al usarse. No vuelve en ese combate.

**Fuerza:** cada pila añade 1 de daño a cada ataque. Permanente en el combate.

**Bloqueo:** absorbe daño este turno. Se pierde al inicio del siguiente turno del que lo tiene.

**Fractura** (Aradav — no implementada aún): acumulable sobre enemigos. Daño al inicio de cada turno = pilas. Ignora bloqueo. No decae sola.

**Marca de Ioth** (Darys — no implementada aún): acumulable. Ejecuta enemigo al final del turno si supera su vida actual.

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

**Estados de la FSM (CombatStateMachine):**
`PRE_COMBAT → PLAYER_START → PLAYER_TURN → ENEMY_START → ENEMY_TURN → VICTORY / DEFEAT`

---

## Sistema de mapa procedural

**Algoritmo:** Convergent Paths (Walker) — Bottom-to-Top

- **15 niveles** verticales
- **5 nodos máximo** por nivel, 3-5 caminos activos
- **Tipos de nodo:** COMBAT (60%), EVENT (25%), REST (15%), BOSS (nivel 14)
- **Boss** converge al centro en el nivel 14
- Nivel 13 siempre es REST (antesala del boss)
- No puede haber dos REST consecutivos
- "Carcosa Noise": jitter aleatorio en posición de nodos para aspecto orgánico

**Símbolo visual por tipo:**
- COMBAT: `⚔` / EVENT: `兆` / REST: `⛺` / BOSS: `👑`

---

## Meta-progresión y logros

Sistema implementado en `ProgressionManager` (Autoload).

**Estadísticas rastreadas:** enemies_killed, total_damage_dealt, total_block_gained, sanity_lost_total, sanity_restored_total, sacred_cards_played, self_damage_taken, energy_gained_total, times_insane, runs_failed, runs_completed

**Logros implementados:**
| ID | Nombre | Condición | Cartas desbloqueadas |
|---|---|---|---|
| AC_MARTIR | Senda del Sufrimiento | 1 run fallida | martirio_de_bronce, ofrenda_sangre_dorada, cuneiforme_de_sangre |
| AC_BASTION | Bastión del Ziguratt | 100 de bloqueo total | egida_del_rey, muro_de_negacion, guardia_de_zigurats |
| AC_VERDUGO | Cosecha Impía | 15 enemigos derrotados | cosecha_de_giramecia, cosecha_roja, cosecha_del_atardecer |
| AC_DESCENSO | Abismo Dorado | 5 veces en Locura | signo_amarillo, fragmento_de_carcosa, trascendencia_amarilla |
| AC_DEVOTO | Fe Inquebrantable | 50 cartas sagradas jugadas | doctrina_palida, mantra_del_sol, viento_sagrado |

Las cartas bloqueadas (`is_initially_locked: true`) no aparecen en recompensas de combate hasta ser desbloqueadas.

---

## Convenciones de código

- Todos los scripts en GDScript 4
- Nombres de archivos en snake_case: `combat_manager.gd`, `card_data.gd`
- Nombres de clases en PascalCase: `CombatManager`, `CardData`
- Señales para comunicación entre nodos, no llamadas directas entre escenas distantes
- Los datos de cartas, enemigos y reliquias son Resources de Godot, no diccionarios hardcodeados
- Comentarios en español para narrativa y diseño, en inglés para lógica técnica
- Usar `%NombreNodo` (Unique Name System) para referencias críticas de UI

---

## Lo que NO implementar todavía

- **Sistema de reliquias** (Fase 3)
- **Múltiples personajes jugables** — solo Clea activa en combate; Darys, Aradav y Varen son diseño documentado
- **Efectos visuales de cordura** (aberración cromática, viñeta, distorsión) — diseñados, no implementados
- **Sala de Augurios** (eventos narrativos en nodos EVENT) — estructura existe, contenido pendiente
- **Arte final** — usar placeholders de color con texto
- **Varen** — requiere sistema Sello/Presencia de Hastur; no implementar hasta que Clea esté pulida
- **Fractura y Marca de Ioth** — estados exclusivos de personajes no activos

---

## Referencias de diseño

- **Referencia mecánica principal:** Slay the Spire
- **Referencia narrativa:** Darkest Dungeon (tono), El Rey Amarillo de R.W. Chambers (universo)
- **Referencia visual:** ilustración digital oscura con paleta restringida, influencias mesopotámicas

---

## Glosario de Valdris

- **Sello:** barra principal de Varen (reemplaza la vida convencional), no implementar aún
- **Presencia de Hastur:** segunda barra de Varen, sube con eventos de cordura globales, no implementar aún
- **Marca de Ioth:** estado exclusivo de Darys — acumulable, ejecuta enemigo cuando supera su vida
- **Fractura:** estado exclusivo de Aradav — daño acumulativo por turno que ignora bloqueo
- **Ecos de la Canción:** cartas de coste 0 generadas por cartas de Memoria de Aradav; se desvanecen al final del turno
- **Cartas de Custodio:** cartas de coste 0 generadas por Varen (Ur-Sabet, Lugal-Esh, Dumu, Kahir)
- **Exhaust:** la carta desaparece del mazo al usarse en ese combate
- **Sagrado:** tag de carta que activa sinergias de Clea en alta cordura
- **Murmullos:** texto flotante narrativo que aparece durante intenciones de enemigos
- **Carcosa:** ciudad/dimensión que se superpone sobre Valdris tras la obra
- **La Sigila Amarilla:** símbolo de Hastur que aparece en cartas poderosas y paredes

---

## Notas de desarrollo

Este es un proyecto de un desarrollador principiante. Cuando escribas código:

1. Escríbelo completo y funcional, no pseudocódigo
2. Explica qué hace cada sección después de escribirla
3. Si hay múltiples formas de hacer algo, elige la más simple para principiantes
4. Cuando algo pueda romperse fácilmente, avisa de antemano
5. Sugiere cómo probar que lo que acabas de implementar funciona correctamente
6. Si el desarrollador pide algo fuera de la fase actual, recuérdalo amablemente y pregunta si quiere cambiar de fase

La biblia narrativa completa está en `bibles/` (v2-v6 .docx) y en `bible/` (cartas.md, personajes.md, mundo.md). Este archivo cubre solo lo necesario para el desarrollo actual.
