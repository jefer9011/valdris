class_name CombatUI
extends Node
## Gestor de la interfaz de usuario de combate.
##
## Centraliza las referencias y actualizaciones de los elementos visuales del combate.

# === Nodos de UI ===
@onready var hand_container: Control = $"../UILayer/PlayerUI/Hand"
@onready var energy_container: Panel = $"../DistortedUILayer/DistortedUI/EnergyContainer"
@onready var energy_label: Label = $"../DistortedUILayer/DistortedUI/EnergyContainer/EnergyLabel"
@onready var turn_button: Button = $"../DistortedUILayer/DistortedUI/EndTurnButton"
@onready var status_label: Label = $"../DistortedUILayer/DistortedUI/StatusLabel"
@onready var tooltip_layer: Control = $"../UILayer/PlayerUI/TooltipLayer"
@onready var draw_pile_container: Panel = $"../DistortedUILayer/DistortedUI/DrawPileContainer"
@onready var discard_pile_container: Panel = $"../DistortedUILayer/DistortedUI/DiscardPileContainer"
@onready var draw_count_label: Label = $"../DistortedUILayer/DistortedUI/DrawPileContainer/DrawCountLabel"
@onready var discard_count_label: Label = $"../DistortedUILayer/DistortedUI/DiscardPileContainer/DiscardCountLabel"

@onready var deck_viewer_button: Button = %DeckViewerButton
@onready var codex_button: Button = %CodexButton
@onready var toggle_log_btn: Button = %ToggleLogBtn
@onready var log_panel: Panel = %LogPanel
@onready var clear_log_btn: Button = %ClearLogBtn
@onready var detail_overlay: ColorRect = %DetailOverlay
@onready var detail_prev_btn: Button = %DetailOverlay/PrevButton
@onready var detail_next_btn: Button = %DetailOverlay/NextButton
@onready var combat_log: VBoxContainer = %CombatLog

var ritual_layout: BattleRitualLayout
var _status_tween: Tween
func _ready() -> void:
	ritual_layout = BattleRitualLayout.new()
	add_child(ritual_layout)
	ritual_layout.setup(get_parent(),self)

# === Métodos de Actualización ===

func update_energy(current: int, max_val: int) -> void:
	if not is_instance_valid(energy_label): return
	energy_container.set_meta("current",current)
	energy_container.set_meta("capacity",max_val)
	energy_label.text = ("%d / %d" if RunState.letania else "Energía: %d / %d") % [current,max_val]

func update_pile_counts(draw_size: int, discard_size: int) -> void:
	if not is_instance_valid(draw_count_label) or not is_instance_valid(discard_count_label): return
	if RunState.letania:
		draw_count_label.text="%d"%draw_size
		discard_count_label.text="%d"%discard_size
		if ritual_layout and ritual_layout.spent:
			ritual_layout.spent.text="%d"%get_parent().deck_manager.exhaust_pile.size()
		return
	draw_count_label.text = "Mazo: " + str(draw_size)
	discard_count_label.text = "Descarte: " + str(discard_size)

func set_status_text(msg: String) -> void:
	if _status_tween and _status_tween.is_valid(): _status_tween.kill()
	if not is_instance_valid(status_label): return
	if RunState.letania:
		ritual_layout.enemy_round=msg!="TU TURNO"
		ritual_layout.refresh_turn()
		status_label.hide()
		return
	status_label.text = msg

func set_turn_button_enabled(enabled: bool) -> void:
	turn_button.disabled = !enabled

func set_turn_button_text(text: String) -> void:
	turn_button.text = text

func add_tooltip(tooltip: Node) -> void:
	tooltip_layer.add_child(tooltip)

func log_event(text: String, type: String = "INFO") -> void:
	var label = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var color = "#E6DFCC" # INFO
	match type:
		"PLAY": color = "#C8A84B" # Dorado
		"DAMAGE": color = "#D39182" # Rojo
		"SANITY": color = "#C8AC69" # Verde/Sanity
		"MADNESS": color = "#C4ABC9" # Púrpura
		"ENEMY": color = "#CFAC84" # Naranja

	label.text = "[color=%s][font_size=16]• %s[/font_size][/color]" % [color, text]
	combat_log.add_child(label)
	
	# Esperar la composición del registro una sola vez por fotograma.
	if is_inside_tree() and not get_tree().process_frame.is_connected(_scroll_log):
		get_tree().process_frame.connect(_scroll_log, CONNECT_ONE_SHOT)

func _scroll_log() -> void:
	var scroll := combat_log.get_parent() as ScrollContainer
	if scroll:
		scroll.scroll_vertical = int(combat_log.size.y)

func _exit_tree() -> void:
	if get_tree().process_frame.is_connected(_scroll_log):
		get_tree().process_frame.disconnect(_scroll_log)

func clear_log() -> void:
	for child in combat_log.get_children():
		child.queue_free()

func toggle_log() -> void:
	log_panel.visible = !log_panel.visible

func flash_status(msg: String, is_player_turn: bool) -> void:
	if _status_tween and _status_tween.is_valid(): _status_tween.kill()
	if not is_instance_valid(status_label): return
	if RunState.letania:
		status_label.text="✦   "+(msg.capitalize() if msg==msg.to_upper() else msg)+"   ✦"
		status_label.show()
		status_label.modulate.a=0
		_status_tween=create_tween()
		_status_tween.tween_property(status_label,"modulate:a",1.,.11)
		_status_tween.tween_interval(1.1)
		_status_tween.tween_property(status_label,"modulate:a",0.,.24)
		_status_tween.tween_callback(status_label.hide)
		return
	status_label.text = msg
	var tween = create_tween()
	_status_tween = tween
	tween.tween_interval(1.5)
	tween.tween_callback(func():
		if is_player_turn and is_instance_valid(status_label):
			status_label.text = "TU TURNO"
	)
