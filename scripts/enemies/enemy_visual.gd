class_name EnemyVisual
extends Control

# --- Señales ---
signal health_changed(new_health: int, max_health: int)
signal death
signal intent_tooltip_requested(text: String)
signal tooltip_dismissed
signal targeted
signal untargeted
signal status_tooltip_requested(type: String, value: int, pos: Vector2)

# --- Referencias a nodos ---
@onready var intent_container: HBoxContainer = $IntentContainer
@onready var sprite: TextureRect = $VisualVBox/SpriteContainer/Sprite
@onready var intent_icon: Label = $IntentContainer/IntentIcon
@onready var intent_value: Label = $IntentContainer/IntentValue
@onready var murmur_label: Label = $MurmurLabel
@onready var detection_area: Area2D = $DetectionArea
@onready var status_container: HBoxContainer = %StatusContainer
@onready var health_bar_ui: HealthBarUI = $VisualVBox/HealthBarUI
@onready var anim_player: AnimationPlayer = $AnimationPlayer

const STATUS_ICON_SCENE = preload("res://scenes/ui/components/status_icon.tscn")
const POPUP_SCENE = preload("res://scenes/ui/components/damage_popup.tscn")

# --- Datos y Estado ---
@export var enemy_data: EnemyData:
	set(value):
		enemy_data = value
		if is_node_ready():
			_setup_enemy()

var current_health: int
var current_intention_index: int = 0
var is_targeted: bool = false
var vulnerable_turns: int = 0
var weak_turns: int = 0
var strength: int = 0
var block: int = 0

# --- Métodos de Ciclo de Vida ---

func _ready() -> void:
	if enemy_data:
		_setup_enemy()
	murmur_label.modulate.a = 0 # Oculto por defecto
	_setup_intent_hover()
	play_idle()

# --- Métodos de Animación y Feedback ---

func play_idle() -> void:
	anim_player.play("idle")

func play_attack() -> void:
	anim_player.play("attack")

func play_hurt() -> void:
	anim_player.play("hurt")

func play_buff() -> void:
	anim_player.play("buff")

## Spawns a floating popup. Type matches DamagePopup.Type enum.
func spawn_popup(amount: int, type: int, is_crit: bool = false) -> void:
	var popup = POPUP_SCENE.instantiate()
	add_child(popup)
	# Posicionar sobre el enemigo
	popup.position = Vector2(size.x / 2 - 50, -60)
	popup.display(amount, type, is_crit)

func _highlight(enabled: bool) -> void:
	var tween = create_tween()
	if enabled:
		targeted.emit()
		tween.tween_property(sprite, "modulate", Color(1.5, 1.5, 1.5), 0.1)
		tween.parallel().tween_property(sprite, "scale", Vector2(1.05, 1.05), 0.1)
	else:
		untargeted.emit()
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
		tween.parallel().tween_property(sprite, "scale", Vector2.ONE, 0.1)

# --- Métodos de Interacción ---

func _setup_intent_hover() -> void:
	intent_container.mouse_entered.connect(_on_intent_mouse_entered)
	intent_container.mouse_exited.connect(_on_intent_mouse_exited)

func _on_intent_mouse_entered() -> void:
	var intent = enemy_data.get_intention(current_intention_index)
	if not intent.is_empty():
		var text = intent.name + ": " + intent.description
		if vulnerable_turns > 0:
			text += " [VULNERABLE: " + str(vulnerable_turns) + " turnos]"
		if weak_turns > 0:
			text += " [DÉBIL: " + str(weak_turns) + " turnos]"
		intent_tooltip_requested.emit(text)

func _on_intent_mouse_exited() -> void:
	tooltip_dismissed.emit()

# --- Lógica de Combate ---

func _setup_enemy() -> void:
	current_health = enemy_data.max_health
	health_bar_ui.setup(current_health, enemy_data.max_health, 0)
	_update_intention_ui()
	_update_status_ui()
	if enemy_data.art_texture:
		sprite.texture = enemy_data.art_texture
	else:
		sprite.texture = null
		sprite.self_modulate = Color(0.4, 0.2, 0.2)

func take_damage(amount: int) -> void:
	var final_damage = amount
	if vulnerable_turns > 0:
		final_damage = int(final_damage * 1.5)
	
	if block >= final_damage:
		block -= final_damage
		final_damage = 0
	else:
		final_damage -= block
		block = 0
	
	_update_status_ui()
	health_bar_ui.update_block(block)
	
	current_health = max(0, current_health - final_damage)
	health_bar_ui.update_health(current_health)
	health_changed.emit(current_health, enemy_data.max_health)
	
	if current_health <= 0:
		_perform_death_sequence()

func _perform_death_sequence() -> void:
	# Bloquear interacciones y ocultar UI de intención
	intent_container.hide()
	status_container.hide()
	health_bar_ui.hide()
	
	# Animación de muerte: desvanecimiento, rotación y encogimiento
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_property(sprite, "modulate", Color.DARK_RED, 0.2)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.8)
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.8)
	tween.tween_property(sprite, "rotation", randf_range(-PI/2, PI/2), 0.8)
	
	# Efecto de sacudida final
	var shake = create_tween()
	for i in range(10):
		shake.tween_property(sprite, "position", Vector2(randf_range(-10, 10), randf_range(-10, 10)), 0.04)
	
	await tween.finished
	death.emit()
	queue_free()

func apply_vulnerable(turns: int) -> void:
	vulnerable_turns += turns
	_update_status_ui()
	_update_intention_ui()

func apply_weak(turns: int) -> void:
	weak_turns += turns
	_update_status_ui()
	_update_intention_ui()

func apply_strength(amount: int) -> void:
	strength += amount
	_update_status_ui()

func set_block(amount: int) -> void:
	block = amount
	health_bar_ui.update_block(block)
	_update_status_ui()

func _update_status_ui() -> void:
	if not status_container: return
	for child in status_container.get_children():
		child.queue_free()
	
	if strength > 0:
		_add_status_icon("strength", "💪", strength, Color(1.0, 0.4, 0.4))
	if block > 0:
		_add_status_icon("block", "🛡️", block, Color(0.3, 0.6, 1.0))
	if vulnerable_turns > 0:
		_add_status_icon("vulnerable", "💀", vulnerable_turns, Color(0.9, 0.3, 0.3))
	if weak_turns > 0:
		_add_status_icon("weak", "📉", weak_turns, Color(0.6, 0.6, 0.6))

func _add_status_icon(type: String, icon: String, value: int, color: Color) -> void:
	var status_inst = STATUS_ICON_SCENE.instantiate()
	status_container.add_child(status_inst)
	status_inst.setup(type, icon, value, color)
	status_inst.tooltip_requested.connect(func(t, v, p): status_tooltip_requested.emit(t, v, p))
	status_inst.tooltip_dismissed.connect(func(): tooltip_dismissed.emit())

func _update_intention_ui() -> void:
	var intent = enemy_data.get_intention(current_intention_index)
	if intent.is_empty(): return
	match intent.type:
		"ATTACK", "ATTACK_DEBUFF": intent_icon.text = "⚔️"
		"DEBUFF": intent_icon.text = "💀"
		"BUFF":   intent_icon.text = "💪"
		"BLOCK":  intent_icon.text = "🛡️"
		"SANITY_DAMAGE", "SANITY_ATTACK": intent_icon.text = "🧠"
	
	var final_val = intent.value
	if intent.type == "ATTACK" or intent.type == "ATTACK_DEBUFF":
		final_val += strength
		if weak_turns > 0:
			final_val = int(final_val * 0.75)
			
	intent_value.text = str(final_val) if final_val > 0 else ""
	if not intent.murmur.is_empty():
		_show_murmur(intent.murmur)

func _show_murmur(text: String) -> void:
	murmur_label.text = text
	var tween = create_tween()
	tween.tween_property(murmur_label, "modulate:a", 1.0, 0.5)
	tween.tween_interval(2.0)
	tween.tween_property(murmur_label, "modulate:a", 0.0, 1.0)

func advance_turn() -> void:
	if vulnerable_turns > 0:
		vulnerable_turns -= 1
	if weak_turns > 0:
		weak_turns -= 1
	block = 0
	_update_status_ui()
	current_intention_index += 1
	_update_intention_ui()
