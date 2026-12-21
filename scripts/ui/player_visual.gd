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
@onready var passive_hover_area: Control = %PassiveHoverArea

const STATUS_ICON_SCENE = preload("res://scenes/ui/components/status_icon.tscn")
const SANITY_TINTS := {"SERENA": Color("e9c46a"), "FIRME": Color("99dedb"), "RABIA": Color("ff916f"), "EL OJO": Color("c9a2ff")}
const POPUP_SCENE = preload("res://scenes/ui/components/damage_popup.tscn")

var _passive_is_hovered: bool = false
var _passive_name: Label
var current_passive_title: String = ""
var current_passive_desc: String = ""

func setup(max_hp: int, current_hp: int, max_sanity: int, current_sanity: int) -> void:
	health_bar_ui.setup(current_hp, max_hp, 0)
	sanity_bar_ui.setup(current_sanity, max_sanity)

var clea := preload("res://scripts/ui/clea_v162.gd").new()

func _ready() -> void:
	clea.name = "CleaV162"
	panel.add_child(clea)
	clea.position = Vector2(140,204)
	clea.scale = Vector2.ONE*0.94
	_passive_name = RitualDesign.label("",11,RitualDesign.GOLD)
	$VBox/StatusRow.add_child(_passive_name)
	$VBox/StatusRow.move_child(_passive_name,1)
	play_idle()
	passive_hover_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	passive_hover_area.offset_right = 108
	passive_hover_area.focus_mode = Control.FOCUS_ALL
	passive_hover_area.mouse_default_cursor_shape = Control.CURSOR_HELP
	passive_hover_area.focus_entered.connect(_on_passive_hovered)
	passive_hover_area.focus_exited.connect(_on_passive_unhovered)
	var focus_style := RitualDesign.get_theme().get_stylebox("focus","RitualChoice")
	passive_hover_area.draw.connect(func():
		if _passive_is_hovered or passive_hover_area.has_focus():
			passive_hover_area.draw_style_box(focus_style,Rect2(Vector2.ZERO,passive_hover_area.size))
	)
	passive_hover_area.mouse_entered.connect(_on_passive_hovered)
	passive_hover_area.mouse_exited.connect(_on_passive_unhovered)

func update_passive_icon(threshold: int) -> void:
	if RunState.letania:
		passive_label.text = "◇"
		current_passive_title = "LETANÍA"
		current_passive_desc = "Plegaria Menor prepara Convicción al terminar con 50+ de cordura. F también prepara o cancela el descuento de 1. Al finalizar la respuesta enemiga pierdes 3 de cordura, o 7 si pierdes vida. Por debajo de 50 ganas fuerza. Por debajo de 25 el Ojo juega una carta pagando su coste."
		if _passive_name: _passive_name.text = current_passive_title
		return
	match threshold:
		0: # DORADO
			passive_label.text = "◈"
			current_passive_title = "CONVICCIÓN"
			current_passive_desc = "La primera carta que juegas cada turno cuesta 1 de energía menos."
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

	if _passive_name: _passive_name.text = current_passive_title

func pulse_passive_icon() -> void:
	if not is_instance_valid(passive_icon):
		return
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	passive_icon.scale = Vector2(1.18, 1.18)
	passive_icon.self_modulate = Color(1.35, 1.25, 0.75)
	tween.parallel().tween_property(passive_icon, "scale", Vector2.ONE, 0.35)
	tween.parallel().tween_property(passive_icon, "self_modulate", Color.WHITE, 0.35)

func _on_passive_hovered() -> void:
	_passive_is_hovered = true
	passive_hover_area.queue_redraw()
	var pos = passive_hover_area.global_position + Vector2(passive_hover_area.size.x / 2, -10)
	passive_tooltip_requested.emit(current_passive_title, current_passive_desc, pos)

func _on_passive_unhovered() -> void:
	_passive_is_hovered = Rect2(Vector2.ZERO,passive_hover_area.size).has_point(passive_hover_area.get_local_mouse_position())
	passive_hover_area.queue_redraw()
	if not _passive_is_hovered and not passive_hover_area.has_focus(): tooltip_dismissed.emit()

func play_idle() -> void:
	clea.queue_redraw()

func play_attack() -> void:
	clea.start("light")

func play_hurt() -> void:
	clea.reaction(0,5)

func play_buff() -> void:
	clea.effect("fx6")

## Spawns a floating popup. Type matches DamagePopup.Type enum.
signal impact_received(lost:int, absorbed:int)
func show_hit_feedback(blocked: int, health_lost: int) -> void:
	impact_received.emit(health_lost,blocked)
	clea.reaction(blocked,health_lost)
	HitFeedback.spawn(self, blocked, health_lost)

func spawn_popup(amount: int, type: int, is_crit: bool = false) -> void:
	var popup = POPUP_SCENE.instantiate()
	add_child(popup)
	# Posicionar sobre el personaje
	popup.position = Vector2(size.x / 2 - 50, -40)
	popup.display(amount, type, is_crit)

func update_health(new_hp: int) -> void:
	health_bar_ui.update_health(new_hp)
	if new_hp <= 0: clea.start("death")

func update_sanity(new_sanity: int) -> void:
	sanity_bar_ui.update_sanity(new_sanity)

func update_block(new_block: int) -> void:
	health_bar_ui.update_block(new_block)
	clea.protected = new_block > 0

func _highlight(enabled: bool) -> void:
	var tween = create_tween()
	if enabled:
		tween.tween_property(panel, "modulate", Color(1.04, 1.0, 0.91), 0.1)
		tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.1)
	else:
		tween.tween_property(panel, "modulate", Color.WHITE, 0.1)
		tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.1)

func _highlight_invalid(enabled: bool) -> void:
	var tween = create_tween()
	if enabled:
		tween.tween_property(panel, "modulate", Color(1.0, 0.69, 0.62), 0.1)
		tween.parallel().tween_property(panel, "scale", Vector2(0.97, 0.97), 0.1)
	else:
		tween.tween_property(panel, "modulate", Color.WHITE, 0.1)
		tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.1)

func update_sanity_color(_color: Color) -> void:
	# La cordura cambia su medidor, sin teñir ni dificultar la lectura del retrato.
	panel.self_modulate = Color.WHITE

func update_statuses(strength: int, vulnerable: int, weak: int = 0, bound: int = 0, sanity: int = -1) -> void:
	if not status_container: return

	# Limpiar iconos actuales
	for child in status_container.get_children():
		child.queue_free()

	if sanity >= 0:
		_add_status_icon("sanity", "", sanity, SANITY_TINTS.get(Glosario.sanity_level(sanity), Color.WHITE))

	if strength > 0:
		_add_status_icon("strength", "💪", strength, Color(1.0, 0.4, 0.4))

	if vulnerable > 0:
		_add_status_icon("vulnerable", "💀", vulnerable, Color(0.9, 0.3, 0.3))

	if weak > 0:
		_add_status_icon("weak", "📉", weak, Color(0.6, 0.6, 0.6))

	if bound > 0:
		_add_status_icon("bound", "⛓", bound, Color("d39a55"))

func _add_status_icon(type: String, icon: String, value: int, color: Color) -> void:
	var status_inst = STATUS_ICON_SCENE.instantiate()
	status_container.add_child(status_inst)
	status_inst.setup(type, icon, value, color)
	status_inst.tooltip_requested.connect(func(t, v, p): status_tooltip_requested.emit(t, v, p))
	status_inst.tooltip_dismissed.connect(func(): tooltip_dismissed.emit())
