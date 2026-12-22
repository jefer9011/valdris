class_name CardData
extends Resource

# Tipos de carta — define cómo se comporta la carta en combate
enum CardType {
	ATTACK,  # Hace daño al enemigo
	SKILL,   # Habilidades defensivas o de utilidad (bloqueo, etc.)
	POWER,   # Efectos pasivos que duran varios turnos
	SANITY   # Cartas que afectan la cordura de Clea
}

# Modos de selección — define a quién apunta la carta
enum TargetingMode {
	SELF,           # Apunta automáticamente al jugador (ej: Escudos)
	SINGLE_ENEMY,   # Requiere seleccionar un enemigo específico con la flecha
	ALL_ENEMIES,    # Afecta a todos los enemigos presentes
	AREA_OR_NONE    # No requiere objetivo, se juega al soltarla en el campo
}

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
	LEGENDARY
}

# --- Identificación y presentación ---
@export var id: String = ""
@export var is_initially_locked: bool = false
## Dibuja la carta con el folio del Anillo Verde aunque no sea una carta bv_.
@export var folio_face: bool = false
@export var card_name: String = ""
@export var card_type: CardType = CardType.ATTACK
@export var rarity: Rarity = Rarity.COMMON
@export var targeting_mode: TargetingMode = TargetingMode.SINGLE_ENEMY
@export var energy_cost: int = 1
@export var description: String = ""
# Texto de flavor: frase narrativa de una línea, se muestra en cursiva antes del footer
@export var flavor_text: String = ""

# Tags: "sagrado" activa sinergias de Clea, "exhaust" elimina la carta al usarla
@export var tags: Array[String] = []

# Arte de la carta (placeholder por ahora — se asignará en el editor)
@export var art_texture: Texture2D
@export var video_path: String = "" # Ruta al video .ogv para cartas animadas

# Nivel de transformación de ESTA versión: 0=base, 1=murmullos, 2=rabia, 3=locura
# Las versiones transformadas muestran runas acumulativas según este valor
@export var sanity_tier: int = 0

# --- Daño (cartas de tipo ATTACK) ---
@export var damage: int = 0
# Daño extra que se aplica solo si esta carta es la primera jugada en el turno
@export var bonus_damage_first_card: int = 0

# --- Bloqueo (cartas de tipo SKILL) ---
@export var block: int = 0
# Bloqueo extra que se aplica solo si la cordura de Clea es mayor a 75
@export var bonus_block_high_sanity: int = 0
# Bloqueo extra que se aplica solo si la cordura de Clea es menor a 50
@export var bonus_block_low_sanity: int = 0

# --- Efectos de cordura y vida ---
@export var sanity_restore: int = 0
@export var sanity_loss: int = 0
@export var self_damage: int = 0

# --- Robar cartas ---
@export var draw_count: int = 0
@export var energy_gain: int = 0
@export var strength_gain: int = 0
@export var vulnerable_apply: int = 0

# --- Flags de efecto ---
@export var is_aoe: bool = false

# --- Poderes (cartas de tipo POWER) ---
@export var duration: int = 0          # Cuántos turnos dura el poder activo
@export var upkeep_cost: int = 0       # Energía que consume al inicio de cada turno
# Bloqueo por carta sagrada en mano al inicio de turno (Doctrina Pálida)
@export var block_per_sacred_card: int = 0
@export var sanity_regen_per_turn: int = 0
@export var strength_on_sanity_loss: int = 0
@export var draw_per_turn: int = 0


@export_group("Efectos adicionales")
@export var bonus_damage_low_sanity: int = 0
@export var bonus_damage_vulnerable: int = 0
@export var bonus_block_first_card: int = 0
@export var block_on_first_card: int = 0
@export var sanity_restore_on_kill: int = 0
@export var strength_on_kill: int = 0
@export var delayed_energy: int = 0
@export var delayed_block: int = 0
@export var strength_per_turn: int = 0
@export var block_per_turn: int = 0
@export var block_at_turn_end: int = 0
@export var block_per_sacred_play: int = 0
@export var free_sanity_cards: bool = false
@export var exhaust_random_sanity: bool = false
@export var stun_turns: int = 0
@export var next_attack_discount: int = 0
@export var next_attack_multiplier: int = 1
@export var next_attack_ignores_block: bool = false
@export var temporary_strength: bool = false
@export var block_per_sacrifice: int = 0

# --- Versiones por Cordura (Transformaciones) ---
@export_group("Transformaciones")
@export var version_murmullos: CardData
@export var version_rabia: CardData
@export var version_locura: CardData


# --- Métodos de utilidad ---

# Devuelve la versión adecuada de la carta según el umbral de cordura
func get_version_for_sanity(threshold_index: int) -> CardData:
	# En el Anillo Verde las cartas no cambian de versión: cambian sus condiciones.
	if RunState.letania: return self
	match threshold_index:
		1: # MURMULLOS (50-74%)
			return version_murmullos if version_murmullos else self
		2: # RABIA (25-49%)
			return version_rabia if version_rabia else (version_murmullos if version_murmullos else self)
		3: # LOCURA (0-24%)
			return version_locura if version_locura else (version_rabia if version_rabia else (version_murmullos if version_murmullos else self))
		_: # DORADO (75-100%)
			return self

# Devuelve true si la carta usa el diseño de folio (cartas bv_ y rescatadas por logros)
func uses_folio() -> bool:
	return folio_face or id.begins_with("bv_") or RunState.letania

# Devuelve true si la carta tiene el tag indicado
func has_tag(tag: String) -> bool:
	return tags.has(tag)

# Devuelve true si la carta tiene el tag "exhaust" (se elimina al usarse)
func is_exhaust() -> bool:
	return has_tag("exhaust")

# Devuelve true si la carta tiene el tag "sagrado"
func is_sacred() -> bool:
	return has_tag("sagrado")
