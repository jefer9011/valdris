class_name EventUI
extends ColorRect

## UI controller for the Sala de Augurios narrative event room.
## All layout is built programmatically in _build_ui() to keep the .tscn minimal.

signal event_finished

# Node references — assigned in _build_ui()
var illustration_rect: TextureRect
var flavor_banner: Label
var title_label: Label
var description_label: RichTextLabel
var consequence_label: RichTextLabel
var mini_game_container: Control
var options_container: VBoxContainer
var _left_col: VBoxContainer

var _current_event: EventData
var _is_typing: bool = false
var _type_tween: Tween
var _glitch_timer: Timer
var _original_description: String = ""
var _original_title: String = ""


func _ready() -> void:
	_build_ui()
	visible = false
	modulate.a = 0.0

	_glitch_timer = Timer.new()
	_glitch_timer.wait_time = 0.5
	_glitch_timer.autostart = true
	_glitch_timer.timeout.connect(_on_glitch_timeout)
	add_child(_glitch_timer)

	gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and _is_typing:
			_skip_typing()
	)


func _build_ui() -> void:
	# Root is a full-screen semi-transparent overlay
	color = Color(0, 0, 0, 0.80)
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Center container fills the viewport
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(center)

	# Main panel with dark bg + gold border
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1200, 720)
	var ps = StyleBoxFlat.new()
	ps.bg_color = Color("#0D0B08")
	ps.border_color = Color("#C8A84B")
	ps.border_width_left = 2
	ps.border_width_right = 2
	ps.border_width_top = 2
	ps.border_width_bottom = 2
	ps.corner_radius_top_left = 4
	ps.corner_radius_top_right = 4
	ps.corner_radius_bottom_left = 4
	ps.corner_radius_bottom_right = 4
	panel.add_theme_stylebox_override("panel", ps)
	center.add_child(panel)

	# Inner margin
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	# Horizontal split: left (illustration) | right (text + options)
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 32)
	margin.add_child(hbox)

	# ── LEFT COLUMN ──────────────────────────────────────────────────
	_left_col = VBoxContainer.new()
	_left_col.custom_minimum_size = Vector2(460, 0)
	_left_col.add_theme_constant_override("separation", 12)
	hbox.add_child(_left_col)

	# Illustration frame (gold border, dark inner)
	var illus_frame = PanelContainer.new()
	illus_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var fs = StyleBoxFlat.new()
	fs.bg_color = Color("#111111")
	fs.border_color = Color("#C8A84B")
	fs.border_width_left = 1
	fs.border_width_right = 1
	fs.border_width_top = 1
	fs.border_width_bottom = 1
	illus_frame.add_theme_stylebox_override("panel", fs)
	_left_col.add_child(illus_frame)

	illustration_rect = TextureRect.new()
	illustration_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	illustration_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	illus_frame.add_child(illustration_rect)

	# Flavor text banner (italic-ish, gold, small)
	flavor_banner = Label.new()
	flavor_banner.add_theme_color_override("font_color", Color("#7A6030"))
	flavor_banner.add_theme_font_size_override("font_size", 13)
	flavor_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flavor_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left_col.add_child(flavor_banner)

	# ── RIGHT COLUMN ──────────────────────────────────────────────────
	var right_vbox = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 14)
	hbox.add_child(right_vbox)

	# Header row: cuneiform | TITLE | cuneiform
	var header_row = HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vbox.add_child(header_row)

	var cune_left = Label.new()
	cune_left.text = "𒀭 𒆠 𒈨"
	cune_left.add_theme_color_override("font_color", Color("#5A4520"))
	cune_left.add_theme_font_size_override("font_size", 14)
	header_row.add_child(cune_left)

	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", Color("#C8A84B"))
	title_label.add_theme_font_size_override("font_size", 28)
	header_row.add_child(title_label)

	var cune_right = Label.new()
	cune_right.text = "𒈨 𒆠 𒀭"
	cune_right.add_theme_color_override("font_color", Color("#5A4520"))
	cune_right.add_theme_font_size_override("font_size", 14)
	header_row.add_child(cune_right)

	# Gold separator line
	var sep = ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#C8A84B")
	sep.modulate.a = 0.5
	right_vbox.add_child(sep)

	# Event description
	description_label = RichTextLabel.new()
	description_label.bbcode_enabled = true
	description_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description_label.custom_minimum_size = Vector2(0, 100)
	description_label.add_theme_font_size_override("normal_font_size", 17)
	description_label.add_theme_color_override("default_color", Color("#D4C8A0"))
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(description_label)

	# Consequence hint (shown on button hover)
	consequence_label = RichTextLabel.new()
	consequence_label.bbcode_enabled = true
	consequence_label.custom_minimum_size = Vector2(0, 36)
	consequence_label.add_theme_font_size_override("normal_font_size", 15)
	right_vbox.add_child(consequence_label)

	# Mini-game container (empty until a mini-game event is loaded)
	mini_game_container = Control.new()
	mini_game_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(mini_game_container)

	# Options container (buttons added dynamically)
	options_container = VBoxContainer.new()
	options_container.add_theme_constant_override("separation", 8)
	right_vbox.add_child(options_container)


# ── PUBLIC API ────────────────────────────────────────────────────────────────

func show_event(event: EventData) -> void:
	AudioManager.play("lore_reveal")
	_current_event = event
	visible = true
	consequence_label.text = ""

	# Clear previous mini-game children
	for child in mini_game_container.get_children():
		child.queue_free()

	# Title
	_original_title = event.title
	title_label.text = _original_title

	# Illustration
	if event.illustration:
		illustration_rect.texture = event.illustration
		illustration_rect.visible = true
	else:
		illustration_rect.visible = false

	# Flavor banner (use madness_description as flavor if no dedicated field)
	flavor_banner.text = ""

	# Pick description based on sanity
	var text = event.description
	if RunState.player_current_sanity < 25 and event.madness_description != "":
		text = event.madness_description

	_original_description = text
	description_label.text = text

	# Clear old options
	for child in options_container.get_children():
		child.queue_free()

	# Fade in
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(self, "modulate:a", 1.0, 0.4)

	await _type_text(text)

	if _current_event.mini_game_type != "":
		_show_mini_game()
	else:
		_show_options()


# ── TYPING ANIMATION ──────────────────────────────────────────────────────────

func _type_text(text: String) -> void:
	_is_typing = true
	description_label.visible_characters = 0

	if _type_tween:
		_type_tween.kill()

	var duration = text.length() * 0.02
	_type_tween = create_tween()
	_type_tween.tween_property(description_label, "visible_characters", text.length(), duration)
	await _type_tween.finished
	_is_typing = false


func _skip_typing() -> void:
	if _type_tween:
		_type_tween.kill()
	_is_typing = false
	description_label.visible_characters = -1


# ── OPTIONS ───────────────────────────────────────────────────────────────────

func _show_options() -> void:
	for option in _current_event.options:
		if _check_requirements(option):
			_create_option_button(option)


func _check_requirements(option: EventOptionData) -> bool:
	var reqs = option.requirements
	if reqs.is_empty(): return true
	if reqs.has("sanity_below") and RunState.player_current_sanity >= reqs["sanity_below"]:
		return false
	if reqs.has("sanity_above") and RunState.player_current_sanity <= reqs["sanity_above"]:
		return false
	return true


func _create_option_button(option: EventOptionData) -> Button:
	var btn = Button.new()
	btn.text = option.option_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 46)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color("#D4C8A0"))
	btn.add_theme_color_override("font_color_hover", Color("#C8A84B"))
	btn.add_theme_color_override("font_color_pressed", Color("#C8A84B"))

	var sn = StyleBoxFlat.new()
	sn.bg_color = Color("#1A1408")
	sn.border_color = Color("#5A4520")
	sn.border_width_left = 2
	sn.content_margin_left = 12
	sn.content_margin_right = 12
	sn.content_margin_top = 8
	sn.content_margin_bottom = 8

	var sh = StyleBoxFlat.new()
	sh.bg_color = Color("#221C0A")
	sh.border_color = Color("#C8A84B")
	sh.border_width_left = 2
	sh.content_margin_left = 20
	sh.content_margin_right = 12
	sh.content_margin_top = 8
	sh.content_margin_bottom = 8

	var sp = StyleBoxFlat.new()
	sp.bg_color = Color("#0D0B08")
	sp.border_color = Color("#C8A84B")
	sp.border_width_left = 1
	sp.content_margin_left = 12
	sp.content_margin_right = 12
	sp.content_margin_top = 8
	sp.content_margin_bottom = 8

	btn.add_theme_stylebox_override("normal", sn)
	btn.add_theme_stylebox_override("hover", sh)
	btn.add_theme_stylebox_override("pressed", sp)
	btn.add_theme_stylebox_override("focus", sn)

	btn.mouse_entered.connect(func(): _update_consequence_text(option.consequence_text))
	btn.mouse_exited.connect(func(): _update_consequence_text(""))
	btn.pressed.connect(func(): _on_option_selected(option))

	options_container.add_child(btn)
	return btn


func _update_consequence_text(text: String) -> void:
	if text == "":
		consequence_label.text = ""
	else:
		consequence_label.text = "[center][color=#C8A84B][b]Consecuencia:[/b] %s[/color][/center]" % text


# ── MINI-GAME DISPATCH ────────────────────────────────────────────────────────

func _activate_game_layout() -> void:
	_left_col.visible = false
	description_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	description_label.custom_minimum_size = Vector2(0, 0)
	mini_game_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mini_game_container.custom_minimum_size = Vector2(0, 360)


func _show_mini_game() -> void:
	_activate_game_layout()
	var controller = MiniGameController.new()
	mini_game_container.add_child(controller)
	controller.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controller.setup(_current_event)
	controller.mini_game_finished.connect(_on_mini_game_finished)


func _on_mini_game_finished(outcome: String, effects: Dictionary) -> void:
	for child in mini_game_container.get_children():
		child.queue_free()
	mini_game_container.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mini_game_container.custom_minimum_size = Vector2(0, 0)
	description_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description_label.custom_minimum_size = Vector2(0, 100)
	_left_col.visible = true

	await _apply_effects(effects)

	# Find matching option for twist text and net effect direction
	var matched_opt: EventOptionData = null
	for opt in _current_event.options:
		if opt.mini_game_outcome == outcome:
			matched_opt = opt
			break

	var net := 0
	if matched_opt:
		for key in matched_opt.effects:
			if key in ["hp", "sanity", "max_sanity"]:
				net += matched_opt.effects[key]

	var announce: String
	var announce_color: Color
	if net > 0:
		announce = "⚔   VICTORIA   ⚔"
		announce_color = Color("#C8A84B")
	elif net < 0:
		announce = "✗   DERROTA   ✗"
		announce_color = Color("#CC4444")
	else:
		announce = "⊘   EMPATE   ⊘"
		announce_color = Color("#8A7A5A")

	description_label.add_theme_font_size_override("normal_font_size", 30)
	description_label.add_theme_color_override("default_color", announce_color)
	description_label.text = "[center]%s[/center]" % announce
	description_label.modulate.a = 0.0
	var at = create_tween()
	at.tween_property(description_label, "modulate:a", 1.0, 0.3)
	await get_tree().create_timer(1.4).timeout

	description_label.add_theme_font_size_override("normal_font_size", 17)
	description_label.add_theme_color_override("default_color", Color("#D4C8A0"))
	description_label.modulate.a = 1.0

	var twist = "Las sombras toman nota de tu elección."
	if matched_opt:
		twist = matched_opt.hidden_twist

	_original_description = twist
	description_label.text = twist
	await _type_text(twist)
	_show_continue_button()


# ── OPTION RESOLUTION ─────────────────────────────────────────────────────────

func _on_option_selected(option: EventOptionData) -> void:
	AudioManager.play("button_click")
	consequence_label.text = ""

	await _apply_effects(option.effects)

	for child in options_container.get_children():
		child.queue_free()

	var resolution_text = option.hidden_twist
	if resolution_text == "":
		resolution_text = "Has tomado tu decisión. Las sombras toman nota."

	_original_description = resolution_text
	description_label.text = resolution_text
	await _type_text(resolution_text)
	_show_continue_button()


func _show_continue_button() -> void:
	var btn = Button.new()
	btn.text = "CONTINUAR"
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.custom_minimum_size = Vector2(0, 50)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color("#C8A84B"))

	var sc = StyleBoxFlat.new()
	sc.bg_color = Color("#1A1408")
	sc.border_color = Color("#C8A84B")
	sc.border_width_left = 1
	sc.border_width_right = 1
	sc.border_width_top = 1
	sc.border_width_bottom = 1
	sc.content_margin_left = 24
	sc.content_margin_right = 24
	sc.content_margin_top = 10
	sc.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", sc)
	btn.add_theme_stylebox_override("focus", sc)

	var sh = StyleBoxFlat.new()
	sh.bg_color = Color("#221C0A")
	sh.border_color = Color("#C8A84B")
	sh.border_width_left = 2
	sh.border_width_right = 2
	sh.border_width_top = 2
	sh.border_width_bottom = 2
	sh.content_margin_left = 24
	sh.content_margin_right = 24
	sh.content_margin_top = 10
	sh.content_margin_bottom = 10
	btn.add_theme_stylebox_override("hover", sh)
	btn.add_theme_stylebox_override("pressed", sh)

	btn.pressed.connect(_close_event)
	options_container.add_child(btn)


func _close_event() -> void:
	var tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	await tween.finished
	visible = false
	event_finished.emit()


# ── EFFECTS ───────────────────────────────────────────────────────────────────

func _apply_effects(effects: Dictionary) -> void:
	if effects.is_empty():
		return

	# Pre-load cards/curses so we can name them in the summary and show modals after commit.
	var cards_to_notify: Array = []  # [[CardData, bool is_curse], ...]

	var summary_parts: Array[String] = []
	for key in effects.keys():
		var val = effects[key]
		match key:
			"hp":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#CC4444]Vida %s%d[/color]" % [sign_str, val])
			"max_hp":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#CC4444]Vida máx %s%d[/color]" % [sign_str, val])
			"sanity":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#3C3489]Cordura %s%d[/color]" % [sign_str, val])
			"max_sanity":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#3C3489]Cordura máx %s%d[/color]" % [sign_str, val])
			"strength":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#C8A84B]Fuerza %s%d[/color]" % [sign_str, val])
			"add_card":
				if FileAccess.file_exists(val):
					var card := load(val) as CardData
					if card:
						summary_parts.append("[color=#85B7EB]+1 carta: %s[/color]" % card.card_name)
						cards_to_notify.append([card, false])
					else:
						push_error("EVENTO: No es CardData: " + val)
				else:
					push_error("EVENTO: Carta no existe: " + val)
			"add_curse":
				if FileAccess.file_exists(val):
					var card := load(val) as CardData
					if card:
						summary_parts.append("[color=#CC4444]MALDICIÓN: %s[/color]" % card.card_name)
						cards_to_notify.append([card, true])
					else:
						push_error("EVENTO: No es CardData (maldición): " + val)
				else:
					push_error("EVENTO: Carta maldición no existe: " + val)
			"remove_card":
				summary_parts.append("[color=#CC4444]-%d carta(s) del mazo[/color]" % val)

	if not summary_parts.is_empty():
		consequence_label.text = "[center]%s[/center]" % "  |  ".join(summary_parts)
		consequence_label.modulate.a = 0.0
		var tw_in := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		tw_in.tween_property(consequence_label, "modulate:a", 1.0, 0.2)
		await get_tree().create_timer(1.2).timeout
		var tw_out := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tw_out.tween_property(consequence_label, "modulate:a", 0.0, 0.2)
		await tw_out.finished
		consequence_label.text = ""
		consequence_label.modulate.a = 1.0

	# Commit numeric and deck effects to RunState
	for key in effects.keys():
		var val = effects[key]
		match key:
			"hp":
				RunState.player_current_health = clamp(
					RunState.player_current_health + val, 0, RunState.player_max_health)
			"max_hp":
				RunState.player_max_health += val
				RunState.player_current_health = clamp(
					RunState.player_current_health, 0, RunState.player_max_health)
			"sanity":
				RunState.player_current_sanity = clamp(
					RunState.player_current_sanity + val, 0, RunState.player_max_sanity)
			"max_sanity":
				RunState.player_max_sanity += val
				RunState.player_current_sanity = clamp(
					RunState.player_current_sanity, 0, RunState.player_max_sanity)
			"strength":
				RunState.pending_strength_bonus += val
			"add_card", "add_curse":
				if FileAccess.file_exists(val):
					var card = load(val)
					if card is CardData:
						RunState.current_deck.append(card)
			"remove_card":
				for i in range(val):
					if not RunState.current_deck.is_empty():
						var idx = randi() % RunState.current_deck.size()
						RunState.current_deck.pop_at(idx)

	RunState.save_run_to_slot()

	# Show full-screen notification modal for each card or curse received
	for entry in cards_to_notify:
		await _show_card_modal(entry[0], entry[1])


func _show_card_modal(card: CardData, is_curse: bool) -> void:
	var modal := RewardModal.new()
	add_child(modal)
	await modal.show_card(card, is_curse)
	modal.queue_free()


# ── GLITCH SYSTEM ─────────────────────────────────────────────────────────────

func _on_glitch_timeout() -> void:
	if not visible: return

	var threshold = 3
	if RunState.player_current_sanity < 25: threshold = 0
	elif RunState.player_current_sanity < 50: threshold = 1
	elif RunState.player_current_sanity < 75: threshold = 2

	if threshold <= 1:
		UIGlitchHelper.glitch_text(title_label, _original_title, threshold)
		if not _is_typing:
			UIGlitchHelper.glitch_text(description_label, _original_description, threshold)
		if threshold == 0 and randf() < 0.1:
			UIGlitchHelper.shake_node(self, 2.0)
