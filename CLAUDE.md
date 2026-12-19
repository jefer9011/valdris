# VALDRIS — Contexto de Proyecto para Claude Code

## Qué es este proyecto

Valdris es un deckbuilder roguelike 2D desarrollado en Godot 4, inspirado en Slay the Spire, ambientado en el universo de El Rey Amarillo de Robert W. Chambers. El jugador explora las ruinas de Valdris, un reino mesopotámico destruido cuando Hastur fue atraído (no invocado) por una obra de teatro ritual.

El desarrollador es principiante en Godot. Explica siempre qué hace el código que escribes, en términos simples, después de escribirlo. No asumas conocimiento previo de GDScript ni de la arquitectura de Godot.

---

## Correcciones de estabilidad — 17 de noviembre de 2026

Ver `docs/estabilidad-y-pruebas.md` para el contrato actualizado de combate,
guardado v2, migraciones, acceso a cartas y métricas. Las transformaciones
conservan nombre y arte base, pero ahora aplican el coste y los efectos de la
versión correspondiente al umbral. Las listas históricas de abajo deben
contrastarse con los recursos y el catálogo ACHIEVEMENT_CARDS.

## Estado actual del desarrollo

**Fase activa: Post Fase 3 — Reliquias, eventos y audio integrados**

Lo que ya está implementado y funcionando:
- Combate completo con máquina de estados (FSM), multi-enemigo/minions y fase 2 de boss
- Guardado por slots (`SaveManager`) incluyendo estado de combate a mitad de partida
- Sistema de cartas con transformaciones por umbral de cordura aplicadas en vivo
- Sistema de cordura con 4 umbrales, señales y efectos visuales/shader activos
- Mapa procedural con 15 niveles (Convergent Paths / Walker) conectado a combate/eventos/descanso vía RunState
- Nodos ELITE y nodos gated por cordura en el mapa
- 11 enemigos con intenciones cíclicas: 6 normales, 2 élites exclusivos (ELITE_POOL) y boss con invocación de minions
- 95 recursos de cartas en `resources/cards/` (55 recursos bloqueados por logros)
- Sistema de reliquias: 4 reliquias, hooks en combate (eventos y consultas de daño), UI de selección y recompensa
- Sala de Augurios: 20 eventos `.tres` con minijuegos (dados, parejas, ruleta, puertas)
- Audio dinámico: AudioManager con música por contexto, SFX y sonidos procedurales (latido, susurros)
- Efectos visuales de cordura: shader (aberración cromática, viñeta, distorsión), murmullos flotantes, ojo de locura
- Meta-progresión con logros y cartas desbloqueables, persistida por slots
- Run state persistente entre escenas, targeting completo, pool dinámico de cartas
- UI: deck viewer, codex, debug menu, combat results, damage popups, reward modal, columna de reliquias (RelicBar, VBox vertical en esquina superior izquierda), event UI

Deudas conocidas del contenido actual:
- 10 cartas tienen cadenas completas de transformación (mazo inicial + maldiciones iniciales + Doctrina Pálida); otras 53 cartas base del pool siguen sin versiones
- Los diseños de transformación de la biblia v3 (Juicio Sagrado, Cruzada, etc.) apuntan a cartas que NO existen como .tres — el pool actual usa otros nombres; no confundir al portar
- `upkeep_cost` reservado, sin uso. Los poderes actuales no cobran mantenimiento; sus recursos usan 0 para coincidir con el texto.
- Sin economía ni nodo SHOP (no hay oro en RunState; existe evento "mercader_susurros")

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
│   └── ui/              # main_menu, combat_results, deck_viewer, codex, debug_menu,
│       │                # event_ui, reward_modal, relic_selection_ui, madness_eye, etc.
│       └── components/  # damage_popup, sanity_bar, status_icon, relic_bar
├── scripts/
│   ├── combat/          # combat_prototype.gd, combat_state_machine.gd, deck_manager.gd
│   │                    # hand_manager.gd, card_effect_handler.gd
│   ├── cards/           # card_visual.gd
│   ├── enemies/         # enemy_visual.gd
│   ├── sanity/          # sanity_manager.gd
│   ├── relics/          # relic_data.gd, relic_effect.gd, relic_manager.gd,
│   │                    # relic_pool_manager.gd, efectos por reliquia
│   ├── events/          # event_data.gd, event_option_data.gd, mini_game_controller.gd
│   ├── audio/           # audio_manager.gd (música contextual, SFX, sonidos procedurales)
│   ├── map/             # map_generator.gd, map_data.gd, map_node_data.gd
│   │                    # map_node_visual.gd, map_ui.gd
│   ├── data/            # card_data.gd, card_pool_manager.gd, enemy_data.gd
│   │                    # run_state.gd, progression_manager.gd, save_manager.gd
│   └── ui/              # combat_ui.gd, health_bar.gd, tooltip.gd, deck_viewer.gd
│                        # codex_ui.gd, debug_menu.gd, targeting_line.gd, player_visual.gd
│                        # achievement_notifier.gd, combat_results_ui.gd, rescue_summary_ui.gd
│                        # event_ui.gd, reward_modal.gd, relic_selection_ui.gd, ui_glitch_helper.gd
│       └── components/  # damage_popup.gd, sanity_bar.gd, status_icon.gd, relic_bar.gd
├── shaders/
│                         # sanity_effects.gdshader, background_eye.gdshader
│                         # dashed_line.gdshader, ui_blur.gdshader
├── resources/
│   ├── cards/           # 95 CardData .tres — pool completo
│   ├── enemies/         # 11 EnemyData .tres (ver "Enemigos implementados")
│   ├── relics/          # 4 RelicData .tres: candelabro_de_hastur, moneda_de_ur, sigilo_maldito, idolo_sangrante
│   └── events/          # 20 EventData .tres — Sala de Augurios
├── bibles/              # Biblias narrativas v1-v6 (.docx) y CLAUDE_1.md
├── bible/               # cartas.md, personajes.md, mundo.md (lore markdown)
├── art/
│   ├── cards/
│   ├── enemies/
│   └── ui/
└── audio/
    ├── music/           # 6 pistas mp3: combate normal/boss, mapa, descanso, título, susurros
    └── sfx/             # 5 SFX mp3 + sonidos procedurales generados por código
```

---

## Autoloads / Singletons activos

- **SaveManager** (`scripts/data/save_manager.gd`) — guardado por slots: progresión, runs y estado de combate a mitad de partida
- **RunState** (`scripts/data/run_state.gd`) — datos persistentes de la run actual (salud, cordura, mazo, mapa, enemigo actual)
- **ProgressionManager** (`scripts/data/progression_manager.gd`) — meta-progresión, estadísticas y logros entre runs
- **CardPoolManager** (`scripts/data/card_pool_manager.gd`) — carga y filtra el pool global de cartas
- **RelicManager** (`scripts/data/relics/relic_manager.gd` en `scripts/relics/`) — reliquias activas de la run, hooks de eventos de combate/cordura
- **RelicPoolManager** — pool de reliquias disponibles para selección/recompensa
- **EventPoolManager** — pool de eventos de la Sala de Augurios
- **AudioManager** (`scripts/audio/audio_manager.gd`) — música contextual por escena, SFX y sonidos procedurales (latido, susurros)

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
sanity_tier: int               # Nivel de transformación de ESTA versión:
                               # 0=base, 1=murmullos, 2=rabia, 3=locura.
                               # Dibuja runas acumulativas en card_visual.gd
                               # (doradas tiers 1-2, blancas tier 3)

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

**Transformación de cartas:** `get_version_for_sanity(threshold_index)` devuelve la versión correcta de la carta (con cascada de fallback si falta alguna versión). Aplicada en vivo por `card_visual.gd` (`update_sanity_values()`) SIEMPRE que exista versión — las transformaciones nunca se bloquean por logros (el `is_initially_locked` de las versiones solo las excluye del pool de recompensas). **La carta conserva siempre su identidad base** (nombre y rareza del .tres original, con corrupción temática de texto); lo que cambia al transformarse son las runas acumulativas según `sanity_tier` (doradas tiers 1-2, blancas tier 3) —dibujadas justo debajo del badge de tipo, hijas de `visual_root`, NO de `art_texture_node` porque ese TextureRect cubre toda la carta y las dejaba ocultas tras el badge de energía— más los efectos/stats de la versión. ~10 cadenas completas (mazo inicial + maldiciones iniciales + Doctrina Pálida).

**Efectos visuales de cordura (implementados):**
- Shader `sanity_effects.gdshader`: aberración cromática, viñeta y distorsión escalan con el umbral
- Murmullos flotantes de texto en RABIA/LOCURA
- Latido dinámico procedural con cordura < 40%
- Ojo de locura (`background_eye.gdshader` + escena madness_eye) en LOCURA
- Twitch/glitch de cartas en mano (`ui_glitch_helper.gd`)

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

### LOS ACÓLITOS DIVIDIDOS (`los_acolitos_divididos.tres`)
Enemigo con ciclo de 5 intenciones, aparece en combate normal.

### EL ESCRIBA SIN OJOS (`el_escriba_sin_ojos.tres`)
**Vida:** 55 — combate normal temprano-medio. Ciclo de 3:
1. **Trazar** — SANITY_ATTACK 6
2. **Estilete de Caña** — ATTACK 9
3. **Tablilla Defensiva** — BLOCK 12

### LA VIUDA DEL LADRILLO (`la_viuda_del_ladrillo.tres`)
**Vida:** 68 — combate normal medio-tardío. Ciclo de 4 (usa campos data-driven `weak`/`vulnerable`):
1. **Gemido Tras el Muro** — SANITY_ATTACK 8 + 2 DÉBIL
2. **Mano Fría** — ATTACK_DEBUFF 9 + 2 Vulnerable
3. **Velo de Polvo** — BLOCK 14
4. **Abrazo Póstumo** — ATTACK 15

### EL GUARDIÁN DEL UMBRAL (`el_guardian_del_umbral.tres`)
**Élite** (ELITE_POOL). **Vida:** 110. Ciclo de 4:
1. **Pisotón** — ATTACK 14
2. **Marca del Umbral** — DEBUFF 2 Vulnerable
3. **Muro Vivo** — BLOCK 22
4. **Embestida** — ATTACK 20

### VARETH, VOZ DEL SIGNO (`vareth_voz_del_signo.tres`)
**Élite** (ELITE_POOL). Sacerdote del Signo (ya mencionado en el lore del Heraldo Menor). **Vida:** 95. Ciclo de 4:
1. **Verbo Amarillo** — SANITY_ATTACK 12
2. **Sentencia** — ATTACK_DEBUFF 13 + 1 DÉBIL
3. **Liturgia del Ojo** — BUFF +3 Fuerza
4. **Éxtasis del Signo** — ATTACK_IGNORE_BLOCK 11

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

**Tipos de intención soportados por `_execute_enemy_action()`:**
`ATTACK`, `ATTACK_DEBUFF`, `ATTACK_IGNORE_BLOCK`, `SANITY_ATTACK` / `SANITY_DAMAGE`, `DEBUFF`, `DEBUFF_WEAK`, `BUFF`, `BLOCK`, `SUMMON_AND_BLOCK`. Las intenciones son Dictionaries arbitrarios con ciclo modular definidos en cada EnemyData .tres.

**Campos opcionales data-driven en intenciones** (aplicables a ATTACK, ATTACK_DEBUFF y SANITY_ATTACK):
- `"vulnerable": X` — aplica X turnos de Vulnerable tras el golpe
- `"weak": X` — aplica X turnos de Débil tras el golpe
No hay efectos hardcodeados por nombre desde la generalización ("Atar" del Cosechador funciona por ser un DEBUFF con value=2).

**Pools de enemigos (`map_generator.gd`):**
- `ENEMY_POOL` (6) — nodos COMBAT
- `ELITE_POOL` (2: Guardián del Umbral, Vareth) — nodos ELITE exclusivos
- `BOSS_POOL` (1: La Congregación) — nodo BOSS
El fallback de `combat_prototype.gd._ready()` usa solo el pool normal (los élites nunca salen en combate aleatorio).

---

## Sistema de reliquias

- **RelicData / RelicEffect** (`scripts/relics/`) — Resources con hooks de eventos (inicio de combate, cambio de cordura, etc.)
- **RelicManager** — aplica los hooks de las reliquias activas de la run; escucha `threshold_changed` del SanityManager
- **RelicPoolManager** — pool de reliquias para selección/recompensa
- **3 reliquias:** `candelabro_de_hastur`, `moneda_de_ur`, `sigilo_maldito`, `idolo_sangrante` (+2 daño a cartas Sagradas)
- Hooks disponibles en RelicEffect: eventos (`on_combat_start`, `on_card_played`, etc.) y consultas (`get_attack_damage_bonus(card)` — daño extra por carta, sumado al cálculo normal vía `RelicManager.get_total_attack_damage_bonus()`)
- UI: `relic_selection_ui.gd` (elección) y `relic_bar.gd` + `relic_option_panel` (visualización)
- Los nodos ELITE y el boss disparan modal de recompensa de reliquia al volver al mapa
- Persistidas en el guardado de la run

---

## Sala de Augurios (eventos)

- **EventData / EventOptionData** (`scripts/events/`) — eventos narrativos como Resources
- **EventPoolManager** — pool de eventos; 20 eventos `.tres` en `resources/events/`
- **event_ui.gd** aplica efectos: hp, sanity, max_sanity, add_card, add_relic, estados
- **mini_game_controller.gd** — minijuegos: dados, parejas, ruleta, puertas
- Se accede desde nodos EVENT del mapa

---

## Audio

**AudioManager** (`scripts/audio/audio_manager.gd`, Autoload):
- Música contextual por escena: combate normal, boss, mapa, descanso, título, susurros ambientales (6 mp3)
- SFX: intro de boss, exhalar del ojo, glitch, latido, susurro femenino (5 mp3)
- Sonidos procedurales generados por código: latido dinámico (cordura < 40%) y loops de susurros según umbral

---

## Guardado (SaveManager)

- Guardado por slots: `user://progression_slot_%d.tres`
- Guarda: meta-progresión, estado de la run completa y **estado de combate a mitad de partida** (`save_combat_state` / `_inject_combat_state`)
- El mapa guarda la run antes de cada transición de nodo; la FSM tiene `resume_combat()` para restaurar combates
- `ProgressionManager.finalize_run()` consolida logros/desbloqueos de la sesión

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
- **Tipos de nodo:** COMBAT (50%), EVENT (25%), REST (15%), ELITE (10%), BOSS (nivel final)
- **Boss** converge al centro en el último nivel; el nivel previo siempre es REST (antesala)
- No puede haber dos REST ni dos ELITE consecutivos
- **Nodos gated por cordura (~12%):** visibles solo con cordura ≤ 25 (`𒈙`) o ≥ 75 (`☀️`)
- "Carcosa Noise": jitter aleatorio en posición de nodos para aspecto orgánico

**Símbolo visual por tipo:**
- COMBAT: `⚔` / EVENT: `兆` / REST: `⛺` / BOSS: `👑` / ELITE: `✦`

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

- **Múltiples personajes jugables** — solo Clea activa en combate; Darys, Aradav y Varen son diseño documentado
- **Arte final** — la mayoría sigue siendo placeholder de color con texto
- **Varen** — requiere sistema Sello/Presencia de Hastur; no implementar hasta que Clea esté pulida
- **Fractura y Marca de Ioth** — estados exclusivos de personajes no activos
- **Economía / nodo SHOP** — decidido pero no diseñado; no añadir oro sin acordarlo antes
- **Contenido de transformaciones masivo** — priorizar según se acuerde; la mecánica ya funciona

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
