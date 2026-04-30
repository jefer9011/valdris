class_name EnemyVisual
extends Control

# --- Señales ---
signal health_changed(new_health: int, max_health: int)
signal death
signal intent_tooltip_requested(text: String)
signal tooltip_dismissed
signal targeted
signal untargeted

# --- Referencias a nodos ---
@onready var intent_container: HBoxContainer = $IntentContainer
@onready var sprite: TextureRect = $VisualVBox/SpriteContainer/Sprite
@onready var health_bar: ProgressBar = $VisualVBox/HealthBar
@onready var health_label: Label = $VisualVBox/HealthBar/HealthLabel
@onready var intent_icon: Label = $IntentContainer/IntentIcon
@onready var intent_value: Label = $IntentContainer/IntentValue
@onready var murmur_label: Label = $MurmurLabel
@onready var detection_area: Area2D = $DetectionArea

@export var enemy_data: EnemyData:
	set(value):
		enemy_data = value
		if is_node_ready():
			_setup_enemy()

var current_health: int
var current_intention_index: int = 0
var is_targeted: bool = false

func _ready() -> void:
	if enemy_data:
		_setup_enemy()
	murmur_label.modulate.a = 0 # Oculto por defecto
	_setup_intent_hover()

func _highlight(enabled: bool) -> void:
	var tween = create_tween()
	if enabled:
		tween.tween_property(sprite, "modulate", Color(1.5, 1.5, 1.5), 0.1)
		tween.parallel().tween_property(sprite, "scale", Vector2(1.05, 1.05), 0.1)
	else:
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
		tween.parallel().tween_property(sprite, "scale", Vector2.ONE, 0.1)

func _setup_intent_hover() -> void:
	intent_container.mouse_entered.connect(_on_intent_mouse_entered)
	intent_container.mouse_exited.connect(_on_intent_mouse_exited)

func _on_intent_mouse_entered() -> void:
	var intent = enemy_data.get_intention(current_intention_index)
	if not intent.is_empty():
		var text = intent.name + ": " + intent.description
		intent_tooltip_requested.emit(text)

func _on_intent_mouse_exited() -> void:
	tooltip_dismissed.emit()

func _setup_enemy() -> void:
	current_health = enemy_data.max_health
	_update_health_ui()
	_update_intention_ui()
	if enemy_data.art_texture:
		sprite.texture = enemy_data.art_texture
	else:
		# Placeholder visual
		sprite.texture = null
		sprite.self_modulate = Color(0.4, 0.2, 0.2) # Un rojo oscuro

func take_damage(amount: int) -> void:
	current_health = max(0, current_health - amount)
	_update_health_ui()
	
	# Efecto visual simple de sacudida
	var tween = create_tween()
	tween.tween_property(sprite, "position", sprite.position + Vector2(10, 0), 0.05)
	tween.tween_property(sprite, "position", sprite.position - Vector2(10, 0), 0.05)
	tween.tween_property(sprite, "position", Vector2.ZERO, 0.05)
	
	if current_health <= 0:
		death.emit()
		queue_free()

func _update_health_ui() -> void:
	health_bar.max_value = enemy_data.max_health
	health_bar.value = current_health
	health_label.text = str(current_health) + " / " + str(enemy_data.max_health)
	health_changed.emit(current_health, enemy_data.max_health)

func _update_intention_ui() -> void:
	var intent = enemy_data.get_intention(current_intention_index)
	if intent.is_empty(): return
	
	# Mapeo simple de iconos de intención
	match intent.type:
		"ATTACK": intent_icon.text = "⚔️"
		"DEBUFF": intent_icon.text = "💀"
		"BUFF":   intent_icon.text = "💪"
		"BLOCK":  intent_icon.text = "🛡️"
	
	intent_value.text = str(intent.value) if intent.value > 0 else ""
	
	# Mostrar murmullo brevemente
	if not intent.murmur.is_empty():
		_show_murmur(intent.murmur)

func _show_murmur(text: String) -> void:
	murmur_label.text = text
	var tween = create_tween()
	tween.tween_property(murmur_label, "modulate:a", 1.0, 0.5)
	tween.tween_interval(2.0)
	tween.tween_property(murmur_label, "modulate:a", 0.0, 1.0)

func advance_turn() -> void:
	current_intention_index += 1
	_update_intention_ui()
