class_name MiniGameController
extends Control

## Manages interactive mini-game encounters inside the Sala de Augurios.
## Builds the mini-game UI inline and emits mini_game_finished when done.

signal mini_game_finished(outcome: String, effects: Dictionary)

const GOLD := RitualDesign.GOLD
const DARK := RitualDesign.INK
const MID  := RitualDesign.STONE
const DIM  := RitualDesign.BRONZE
const TEXT := RitualDesign.IVORY

const CUNEIFORM_POOL := ["○", "△", "◇", "□", "⊕", "×", "≋", "∴"]
const DICE_FACES     := ["⚀", "⚁", "⚂", "⚃", "⚄", "⚅"]

var _event_data: EventData
var _config: Dictionary

# dice state
var _dice_frames: Array = []

# card_pairs state
var _card_symbols: Array = []
var _card_buttons: Array = []
var _revealed_indices: Array = []
var _matched_pairs: int = 0
var _attempts_left: int = 0
var _can_flip: bool = true
var _total_pairs: int = 0
var _pairs_found_lbl: Label

# roulette state
var _spin_label: Label
var _spinning: bool = false
var _roulette_outcomes: Array = []
var _roulette_result_label: Label

# doors state
var _door_outcomes: Array = []  # shuffled list of outcome keys


func setup(event: EventData) -> void:
	theme = RitualDesign.get_theme()
	_event_data = event
	_config = event.mini_game_config
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match event.mini_game_type:
		"dice":       _build_dice_game()
		"card_pairs": _build_card_pairs_game()
		"roulette":   _build_roulette_game()
		"doors":      _build_doors_game()


# ── SHARED HELPERS ────────────────────────────────────────────────────────────

func _gold_btn_style(bg: Color = MID, border: Color = GOLD, bw: int = 1) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = bw
	s.border_width_right = bw
	s.border_width_top = bw
	s.border_width_bottom = bw
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _make_label(txt: String, size: int = 16, col: Color = TEXT) -> Label:
	var l = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _resolve(outcome: String) -> void:
	var effects = {}
	for opt in _event_data.options:
		if opt.mini_game_outcome == outcome:
			effects = opt.effects
			break
	mini_game_finished.emit(outcome, effects)


func _build_stakes_strip() -> HBoxContainer:
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 32)

	for opt in _event_data.options:
		if opt.mini_game_outcome == "" or opt.consequence_text == "": continue
		var net := 0
		for key in opt.effects:
			if key in ["hp", "sanity", "max_sanity"]:
				net += opt.effects[key]
		var col = Color("#CC4444") if net < 0 else RitualDesign.GOLD
		var prefix = "✗ " if net < 0 else "● "
		row.add_child(_make_label(prefix + opt.consequence_text, 16, col))

	return row


# ── DICE MINI-GAME ────────────────────────────────────────────────────────────

func _build_dice_game() -> void:
	var num_dice: int = _config.get("num_dice", 2)
	var low: int      = _config.get("low_threshold", 5)
	var high: int     = _config.get("high_threshold", 9)
	_dice_frames = []

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	add_child(vbox)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	vbox.add_child(_make_label("DOS DADOS · UN DESTINO", 16, GOLD))
	vbox.add_child(_build_stakes_strip())

	# Outer atmospheric frame centering the dice
	var center = CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(center)

	var outer_frame = PanelContainer.new()
	var ofs = StyleBoxFlat.new()
	ofs.bg_color = Color("#0A0806")
	ofs.border_color = Color("#3A2E10")
	ofs.border_width_left = 1; ofs.border_width_right = 1
	ofs.border_width_top = 1;  ofs.border_width_bottom = 1
	ofs.corner_radius_top_left = 6; ofs.corner_radius_top_right = 6
	ofs.corner_radius_bottom_left = 6; ofs.corner_radius_bottom_right = 6
	outer_frame.add_theme_stylebox_override("panel", ofs)
	center.add_child(outer_frame)

	var inner_margin = MarginContainer.new()
	inner_margin.add_theme_constant_override("margin_left", 24)
	inner_margin.add_theme_constant_override("margin_right", 24)
	inner_margin.add_theme_constant_override("margin_top", 20)
	inner_margin.add_theme_constant_override("margin_bottom", 20)
	outer_frame.add_child(inner_margin)

	var dice_row = HBoxContainer.new()
	dice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dice_row.add_theme_constant_override("separation", 40)
	inner_margin.add_child(dice_row)

	var dice_labels: Array[Label] = []
	for i in range(num_dice):
		var frame = PanelContainer.new()
		frame.custom_minimum_size = Vector2(150, 150)
		var fs = StyleBoxFlat.new()
		fs.bg_color = Color("#111111")
		fs.border_color = GOLD
		fs.border_width_left = 2; fs.border_width_right = 2
		fs.border_width_top = 2;  fs.border_width_bottom = 2
		fs.corner_radius_top_left = 8; fs.corner_radius_top_right = 8
		fs.corner_radius_bottom_left = 8; fs.corner_radius_bottom_right = 8
		frame.add_theme_stylebox_override("panel", fs)

		var die_center = CenterContainer.new()
		frame.add_child(die_center)

		var die = _make_label("⚅", 64, GOLD)
		die_center.add_child(die)

		dice_row.add_child(frame)
		dice_labels.append(die)
		_dice_frames.append(frame)

	var result_label = _make_label("", 20, TEXT)
	result_label.modulate.a = 0.0
	vbox.add_child(result_label)

	var roll_btn = Button.new()
	roll_btn.text = "LANZAR LOS DADOS"
	roll_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	roll_btn.custom_minimum_size.y = 54
	roll_btn.add_theme_font_size_override("font_size", 18)
	roll_btn.add_theme_color_override("font_color", GOLD)
	roll_btn.add_theme_stylebox_override("normal", _gold_btn_style(MID, GOLD, 1))
	roll_btn.add_theme_stylebox_override("hover", _gold_btn_style(Color("#221C0A"), GOLD, 2))
	roll_btn.add_theme_stylebox_override("pressed", _gold_btn_style(DARK, GOLD, 1))
	roll_btn.add_theme_stylebox_override("focus", RitualDesign.get_theme().get_stylebox("focus", "RitualChoice"))
	vbox.add_child(roll_btn)

	roll_btn.pressed.connect(func():
		roll_btn.disabled = true
		_animate_dice(dice_labels, low, high, result_label, roll_btn)
	)


func _animate_dice(dice_labels: Array, low: int, high: int,
		result_label: Label, roll_btn: Button) -> void:
	var final_values: Array[int] = []
	for i in range(dice_labels.size()):
		final_values.append(randi() % 6 + 1)

	# Fase 1 — rápido (0.48s)
	for step in range(12):
		for j in range(dice_labels.size()):
			dice_labels[j].text = DICE_FACES[randi() % 6]
		await get_tree().create_timer(0.04).timeout

	# Fase 2 — medio (0.64s)
	for step in range(8):
		for j in range(dice_labels.size()):
			dice_labels[j].text = DICE_FACES[randi() % 6]
		await get_tree().create_timer(0.08).timeout

	# Fase 3 — lento (0.75s)
	for step in range(5):
		for j in range(dice_labels.size()):
			dice_labels[j].text = DICE_FACES[randi() % 6]
		await get_tree().create_timer(0.15).timeout

	# Fase 4 — muy lento, suspense (0.84s)
	for step in range(3):
		for j in range(dice_labels.size()):
			dice_labels[j].text = DICE_FACES[randi() % 6]
		await get_tree().create_timer(0.28).timeout

	# Landing escalonado — cada dado aterriza por separado
	var total = 0
	for i in range(dice_labels.size()):
		dice_labels[i].text = DICE_FACES[final_values[i] - 1]
		total += final_values[i]
		_flash_die(i)
		if i < dice_labels.size() - 1:
			await get_tree().create_timer(0.18).timeout

	# Pausa dramática antes de revelar el total
	await get_tree().create_timer(0.30).timeout

	# Determinar outcome
	var outcome = "neutral"
	var total_color := Color("#8A7A5A")
	var total_text := "— %d —" % total
	var flavor_text := "Los dados son indiferentes."
	if total <= low:
		outcome = "lose"
		total_color = Color("#CC4444")
		flavor_text = "Los dados te niegan."
	elif total >= high:
		outcome = "win"
		total_color = GOLD
		flavor_text = "Los dados te favorecen."

	# Animar aparición del total con scale + fade
	result_label.add_theme_color_override("font_color", total_color)
	result_label.add_theme_font_size_override("font_size", 26)
	result_label.text = total_text
	result_label.scale = Vector2(0.6, 0.6)
	result_label.modulate.a = 0.0
	var rt = create_tween().set_parallel(true)
	rt.tween_property(result_label, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rt.tween_property(result_label, "modulate:a", 1.0, 0.25)
	await get_tree().create_timer(0.25).timeout

	# Frase de flavor debajo del total
	var flavor_lbl = _make_label(flavor_text, 15, total_color)
	flavor_lbl.modulate.a = 0.0
	result_label.get_parent().add_child(flavor_lbl)
	var ft = create_tween()
	ft.tween_property(flavor_lbl, "modulate:a", 1.0, 0.3)
	await get_tree().create_timer(0.4).timeout

	# Botón de confirmación
	var done_btn = Button.new()
	done_btn.text = "ACEPTAR EL DESTINO"
	done_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	done_btn.add_theme_font_size_override("font_size", 16)
	done_btn.add_theme_color_override("font_color", GOLD)
	done_btn.add_theme_stylebox_override("normal", _gold_btn_style(MID, GOLD, 1))
	done_btn.add_theme_stylebox_override("hover", _gold_btn_style(Color("#221C0A"), GOLD, 2))
	done_btn.add_theme_stylebox_override("pressed", _gold_btn_style(DARK, GOLD, 1))
	done_btn.add_theme_stylebox_override("focus", RitualDesign.get_theme().get_stylebox("focus", "RitualChoice"))
	roll_btn.get_parent().add_child(done_btn)
	roll_btn.queue_free()

	var captured_outcome = outcome
	done_btn.pressed.connect(func(): _resolve(captured_outcome))


func _flash_die(idx: int) -> void:
	if idx >= _dice_frames.size(): return
	var frame = _dice_frames[idx]
	# Flash dorado brillante → normal
	var ft = create_tween()
	ft.tween_property(frame, "modulate", Color(2.5, 2.0, 0.5, 1.0), 0.05)
	ft.tween_property(frame, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.40)
	# Scale pop
	var st = create_tween()
	st.tween_property(frame, "scale", Vector2(1.15, 1.15), 0.08).set_trans(Tween.TRANS_BACK)
	st.tween_property(frame, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_ELASTIC)


# ── CARD PAIRS MINI-GAME ──────────────────────────────────────────────────────

func _build_card_pairs_game() -> void:
	var cols: int     = _config.get("grid_cols", 4)
	var rows: int     = _config.get("grid_rows", 2)
	_attempts_left    = _config.get("attempts", 3)
	_total_pairs      = (cols * rows) / 2
	_matched_pairs    = 0
	_revealed_indices = []
	_can_flip         = true

	# Build symbol list (pairs)
	var sym_pool = CUNEIFORM_POOL.duplicate()
	sym_pool.shuffle()
	_card_symbols = []
	for i in range(_total_pairs):
		var sym = sym_pool[i % sym_pool.size()]
		_card_symbols.append(sym)
		_card_symbols.append(sym)
	_card_symbols.shuffle()

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var info = HBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 24)
	vbox.add_child(info)
	info.add_child(_make_label("𒀭  Encuentra los pares  𒀭", 14, GOLD))

	var attempts_lbl = _make_label("Errores: %d/%d" % [0, _config.get("attempts", 3)], 14, Color("#CC4444"))
	info.add_child(attempts_lbl)

	_pairs_found_lbl = _make_label("Pares: 0/%d" % _total_pairs, 14, RitualDesign.GOLD)
	info.add_child(_pairs_found_lbl)

	vbox.add_child(_build_stakes_strip())

	var grid_center = CenterContainer.new()
	grid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid_center)

	var grid = GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid_center.add_child(grid)
	_card_buttons = []

	for i in range(_card_symbols.size()):
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(120, 120)
		btn.text = "◈"
		btn.add_theme_font_size_override("font_size", 36)
		btn.add_theme_color_override("font_color", DIM)
		btn.add_theme_stylebox_override("normal", _gold_btn_style(Color("#111111"), DIM, 1))
		btn.add_theme_stylebox_override("hover", _gold_btn_style(RitualDesign.STONE, GOLD, 1))
		btn.add_theme_stylebox_override("pressed", _gold_btn_style(DARK, GOLD, 1))
		btn.add_theme_stylebox_override("focus", RitualDesign.get_theme().get_stylebox("focus", "RitualChoice"))
		grid.add_child(btn)
		_card_buttons.append(btn)

		var idx = i
		btn.pressed.connect(func(): _on_card_flipped(idx, attempts_lbl))


func _on_card_flipped(idx: int, attempts_lbl: Label) -> void:
	if not _can_flip: return
	if idx in _revealed_indices: return
	if _card_buttons[idx].modulate == GOLD: return  # already matched

	# Flip-reveal animation: scale X 1→0, swap symbol, scale X 0→1
	var btn = _card_buttons[idx]
	var ft = create_tween()
	ft.tween_property(btn, "scale:x", 0.0, 0.08)
	await ft.finished
	btn.text = _card_symbols[idx]
	btn.add_theme_color_override("font_color", GOLD)
	var ft2 = create_tween()
	ft2.tween_property(btn, "scale:x", 1.0, 0.08).set_trans(Tween.TRANS_BACK)
	await ft2.finished

	_revealed_indices.append(idx)

	if _revealed_indices.size() < 2: return

	_can_flip = false
	var a = _revealed_indices[0]
	var b = _revealed_indices[1]
	_revealed_indices = []

	if _card_symbols[a] == _card_symbols[b]:
		# Match — flash gold, update counter
		var ma = create_tween().set_parallel(true)
		ma.tween_property(_card_buttons[a], "modulate", Color(2.0, 1.6, 0.3, 1.0), 0.08)
		ma.tween_property(_card_buttons[b], "modulate", Color(2.0, 1.6, 0.3, 1.0), 0.08)
		await get_tree().create_timer(0.12).timeout
		var mb = create_tween().set_parallel(true)
		mb.tween_property(_card_buttons[a], "modulate", GOLD, 0.25)
		mb.tween_property(_card_buttons[b], "modulate", GOLD, 0.25)

		_card_buttons[a].disabled = true
		_card_buttons[b].disabled = true
		_matched_pairs += 1
		if _pairs_found_lbl:
			_pairs_found_lbl.text = "Pares: %d/%d" % [_matched_pairs, _total_pairs]
		_can_flip = true

		if _matched_pairs >= _total_pairs:
			await get_tree().create_timer(0.5).timeout
			_resolve("win")
	else:
		# No match — count error, flip back
		var max_attempts: int = _config.get("attempts", 3)
		var errors_used = (max_attempts - _attempts_left) + 1
		_attempts_left -= 1
		attempts_lbl.text = "Errores: %d/%d" % [errors_used, max_attempts]

		await get_tree().create_timer(0.75).timeout
		_flip_card_back(a)
		_flip_card_back(b)
		_can_flip = true

		if _attempts_left <= 0:
			await get_tree().create_timer(0.4).timeout
			_resolve("lose")


func _flip_card_back(idx: int) -> void:
	var btn = _card_buttons[idx]
	var t = create_tween()
	t.tween_property(btn, "scale:x", 0.0, 0.07)
	t.tween_callback(func():
		btn.text = "◈"
		btn.add_theme_color_override("font_color", DIM)
	)
	t.tween_property(btn, "scale:x", 1.0, 0.07).set_trans(Tween.TRANS_BACK)


# ── ROULETTE MINI-GAME ────────────────────────────────────────────────────────

func _build_roulette_game() -> void:
	_roulette_outcomes = []
	for opt in _event_data.options:
		if opt.mini_game_outcome != "":
			_roulette_outcomes.append(opt.mini_game_outcome)

	if _roulette_outcomes.is_empty():
		_resolve("neutral")
		return

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	vbox.add_child(_make_label("𒀭  La Ruleta de Carcosa gira  𒀭", 14, GOLD))

	# Spinning symbol — centered and large
	var spin_center = CenterContainer.new()
	spin_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spin_center)

	_spin_label = _make_label("◈", 72, GOLD)
	spin_center.add_child(_spin_label)

	# Outcome segments listed
	var seg_box = VBoxContainer.new()
	seg_box.add_theme_constant_override("separation", 4)
	vbox.add_child(seg_box)

	for opt in _event_data.options:
		if opt.mini_game_outcome != "":
			var seg_lbl = _make_label("◦ %s" % opt.consequence_text, 13, TEXT)
			seg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			seg_box.add_child(seg_lbl)

	_roulette_result_label = _make_label("", 15, GOLD)
	vbox.add_child(_roulette_result_label)

	var spin_btn = Button.new()
	spin_btn.text = "GIRAR"
	spin_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	spin_btn.add_theme_font_size_override("font_size", 17)
	spin_btn.add_theme_color_override("font_color", GOLD)
	spin_btn.add_theme_stylebox_override("normal", _gold_btn_style(MID, GOLD, 1))
	spin_btn.add_theme_stylebox_override("hover", _gold_btn_style(Color("#221C0A"), GOLD, 2))
	spin_btn.add_theme_stylebox_override("pressed", _gold_btn_style(DARK, GOLD, 1))
	spin_btn.add_theme_stylebox_override("focus", RitualDesign.get_theme().get_stylebox("focus", "RitualChoice"))
	vbox.add_child(spin_btn)

	spin_btn.pressed.connect(func():
		spin_btn.disabled = true
		_start_roulette_spin(vbox, spin_btn)
	)


func _start_roulette_spin(vbox: VBoxContainer, spin_btn: Button) -> void:
	const SPIN_SYMBOLS = ["◈", "◉", "◎", "○", "●", "◌"]
	var result_idx = randi() % _roulette_outcomes.size()
	_spinning = true

	# Phase 1: fast spin (18 frames × 0.07s ≈ 1.26s)
	for i in range(18):
		_spin_label.text = SPIN_SYMBOLS[i % SPIN_SYMBOLS.size()]
		await get_tree().create_timer(0.07).timeout

	# Phase 2: slow spin landing (6 frames × 0.13s ≈ 0.78s)
	for i in range(6):
		_spin_label.text = SPIN_SYMBOLS[i % SPIN_SYMBOLS.size()]
		await get_tree().create_timer(0.13).timeout

	_spin_label.text = "◈"
	_spinning = false

	var outcome = _roulette_outcomes[result_idx]
	var result_text = ""
	for opt in _event_data.options:
		if opt.mini_game_outcome == outcome:
			result_text = opt.consequence_text
			break

	_roulette_result_label.text = "La rueda decide: %s" % result_text

	var done_btn = Button.new()
	done_btn.text = "ACEPTAR"
	done_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	done_btn.add_theme_font_size_override("font_size", 15)
	done_btn.add_theme_color_override("font_color", GOLD)
	done_btn.add_theme_stylebox_override("normal", _gold_btn_style(MID, GOLD, 1))
	done_btn.add_theme_stylebox_override("hover", _gold_btn_style(Color("#221C0A"), GOLD, 2))
	done_btn.add_theme_stylebox_override("focus", RitualDesign.get_theme().get_stylebox("focus", "RitualChoice"))
	vbox.add_child(done_btn)
	spin_btn.queue_free()

	var captured = outcome
	done_btn.pressed.connect(func(): _resolve(captured))


# ── DOORS MINI-GAME ───────────────────────────────────────────────────────────

func _build_doors_game() -> void:
	var num_doors: int   = _config.get("num_doors", 3)
	var door_labels: Array = _config.get("door_labels", ["Norte", "Centro", "Sur"])

	# Shuffle outcomes and assign one per door
	var outcomes = []
	for opt in _event_data.options:
		if opt.mini_game_outcome != "":
			outcomes.append(opt.mini_game_outcome)
	outcomes.shuffle()
	# Pad or trim to match num_doors
	while outcomes.size() < num_doors:
		outcomes.append(outcomes[randi() % outcomes.size()] if not outcomes.is_empty() else "neutral")
	outcomes = outcomes.slice(0, num_doors)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	vbox.add_child(_make_label("𒀭  Elige una puerta. Solo una.  𒀭", 14, GOLD))

	var doors_center = CenterContainer.new()
	doors_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(doors_center)

	var doors_row = HBoxContainer.new()
	doors_row.alignment = BoxContainer.ALIGNMENT_CENTER
	doors_row.add_theme_constant_override("separation", 16)
	doors_center.add_child(doors_row)

	var reveal_label = _make_label("", 15, TEXT)
	reveal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(reveal_label)

	var chosen = false

	for i in range(num_doors):
		var door_btn = Button.new()
		var label_text = door_labels[i] if i < door_labels.size() else "Puerta %d" % (i + 1)
		door_btn.text = "𒀭\n%s\n???" % label_text
		door_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		door_btn.custom_minimum_size = Vector2(240, 240)
		door_btn.add_theme_font_size_override("font_size", 20)
		door_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		door_btn.add_theme_color_override("font_color", TEXT)
		door_btn.add_theme_color_override("font_color_hover", GOLD)

		var dn = StyleBoxFlat.new()
		dn.bg_color = Color("#111111")
		dn.border_color = DIM
		dn.border_width_left = 1; dn.border_width_right = 1
		dn.border_width_top = 1;  dn.border_width_bottom = 1
		dn.corner_radius_top_left = 4; dn.corner_radius_top_right = 4

		var dh = StyleBoxFlat.new()
		dh.bg_color = RitualDesign.STONE
		dh.border_color = GOLD
		dh.border_width_left = 2; dh.border_width_right = 2
		dh.border_width_top = 2;  dh.border_width_bottom = 2
		dh.corner_radius_top_left = 4; dh.corner_radius_top_right = 4

		door_btn.add_theme_stylebox_override("normal", dn)
		door_btn.add_theme_stylebox_override("hover", dh)
		door_btn.add_theme_stylebox_override("pressed", dn)
		door_btn.add_theme_stylebox_override("focus", RitualDesign.get_theme().get_stylebox("focus", "RitualChoice"))

		doors_row.add_child(door_btn)

		var outcome_key = outcomes[i]
		var captured_btn = door_btn
		var captured_label = label_text

		door_btn.pressed.connect(func():
			if chosen: return
			chosen = true

			# Find the twist text for this outcome
			var twist = ""
			for opt in _event_data.options:
				if opt.mini_game_outcome == outcome_key:
					twist = opt.consequence_text
					break

			captured_btn.text = "𒀭\n%s\n%s" % [captured_label, twist]
			captured_btn.add_theme_color_override("font_color", GOLD)
			reveal_label.text = twist

			# Disable all doors
			for door in doors_row.get_children():
				door.disabled = true

			var done_btn = Button.new()
			done_btn.text = "CONTINUAR"
			done_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
			done_btn.add_theme_font_size_override("font_size", 15)
			done_btn.add_theme_color_override("font_color", GOLD)
			done_btn.add_theme_stylebox_override("normal", _gold_btn_style(MID, GOLD, 1))
			done_btn.add_theme_stylebox_override("hover", _gold_btn_style(Color("#221C0A"), GOLD, 2))
			done_btn.add_theme_stylebox_override("focus", RitualDesign.get_theme().get_stylebox("focus", "RitualChoice"))
			vbox.add_child(done_btn)

			var captured_outcome = outcome_key
			done_btn.pressed.connect(func(): _resolve(captured_outcome))
		)
