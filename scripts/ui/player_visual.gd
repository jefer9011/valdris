class_name PlayerVisual
extends Control

signal targeted
signal untargeted
signal status_tooltip_requested(type: String, value: int, pos: Vector2)
signal passive_tooltip_requested(title: String, desc: String, pos: Vector2)
signal tooltip_dismissed

@onready var detection_area: Area2D = $DetectionArea
@onready var panel: Panel = $VBox/Panel
@onready var status_container: HBoxContainer = %StatusContainer
@onready var health_bar_ui: HealthBarUI = $VBox/HealthBarUI
@onready var sanity_bar_ui: SanityBarUI = $VBox/SanityBarUI
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var passive_icon: Panel = %PassiveIcon
@onready var passive_label: Label = %PassiveIcon/PassiveLabel

const STATUS_ICON_SCENE = preload("res://scenes/ui/components/status_icon.tscn")
const POPUP_SCENE = preload("res://scenes/ui/components/damage_popup.tscn")

var current_passive_title: String = ""
var current_passive_desc: String = ""

func setup(max_hp: int, current_hp: int, max_sanity: int, current_sanity: int) -> void:
	health_bar_ui.setup(current_hp, max_hp, 0)
	sanity_bar_ui.setup(current_sanity, max_sanity)

func _ready() -> void:
	play_idle()
	passive_icon.mouse_entered.connect(_on_passive_hovered)
	passive_icon.mouse_exited.connect(_on_passive_unhovered)

func update_passive_icon(threshold: int) -> void:
	match threshold:
		0: # DORADO
			passive_label.text = "◈"
			current_passive_title = "CONVICCIÓN"
			current_passive_desc = "La fe de Clea es inquebrantable. Las cartas Sagradas otorgan +2 de bloqueo adicional."
			passive_label.modulate = Color(0.92, 0.76, 0.35)
		1: # MURMULLOS
			passive_label.text = "◇"
			current_passive_title = "DUDA"
			current_passive_desc = "Los susurros nublan la mente. Convicción tiene un 40% de probabilidad de no activarse."
			passive_label.modulate = Color.YELLOW
		2: # RABIA
			passive_label.text = "ᚠ"
			current_passive_title = "FURIA"
			current_passive_desc = "La rabia consume la precaución. Ganas +1 de FUERZA, pero Convicción se desvanece."
			passive_label.modulate = Color.ORANGE_RED
		3: # LOCURA
			passive_label.text = "👁"
			current_passive_title = "LOCURA"
			current_passive_desc = "Impulso Ciego: Juegas una carta gratis al azar por turno.\nMente Fracturada: Una carta de tu mano se bloquea."
			passive_label.modulate = Color(0.6, 0.4, 0.8)

func _on_passive_hovered() -> void:
	var pos = passive_icon.global_position + Vector2(passive_icon.size.x / 2, -10)
	passive_tooltip_requested.emit(current_passive_title, current_passive_desc, pos)

func _on_passive_unhovered() -> void:
	tooltip_dismissed.emit()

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
	# Posicionar sobre el personaje
	popup.position = Vector2(size.x / 2 - 50, -40)
	popup.display(amount, type, is_crit)

func update_health(new_hp: int) -> void:
	health_bar_ui.update_health(new_hp)

func update_sanity(new_sanity: int) -> void:
	sanity_bar_ui.update_sanity(new_sanity)

func update_block(new_block: int) -> void:
	health_bar_ui.update_block(new_block)

func _highlight(enabled: bool) -> void:
	var tween = create_tween()
	if enabled:
		tween.tween_property(panel, "modulate", Color(1.5, 1.5, 1.5), 0.1)
		tween.parallel().tween_property(panel, "scale", Vector2(1.05, 1.05), 0.1)
	else:
		tween.tween_property(panel, "modulate", Color.WHITE, 0.1)
		tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.1)

func update_sanity_color(color: Color) -> void:
	var tween = create_tween()
	# Cambiamos el color del panel para reflejar el estado de cordura
	tween.tween_property(panel, "self_modulate", color, 0.5)

func update_statuses(strength: int, vulnerable: int, weak: int = 0) -> void:
	if not status_container: return

	# Limpiar iconos actuales
	for child in status_container.get_children():
		child.queue_free()

	if strength > 0:
		_add_status_icon("strength", "💪", strength, Color(1.0, 0.4, 0.4))

	if vulnerable > 0:
		_add_status_icon("vulnerable", "💀", vulnerable, Color(0.9, 0.3, 0.3))

	if weak > 0:
		_add_status_icon("weak", "📉", weak, Color(0.6, 0.6, 0.6))

func _add_status_icon(type: String, icon: String, value: int, color: Color) -> void:
	var status_inst = STATUS_ICON_SCENE.instantiate()
	status_container.add_child(status_inst)
	status_inst.setup(type, icon, value, color)
	status_inst.tooltip_requested.connect(func(t, v, p): status_tooltip_requested.emit(t, v, p))
	status_inst.tooltip_dismissed.connect(func(): tooltip_dismissed.emit())
