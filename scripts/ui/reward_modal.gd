class_name RewardModal
extends ColorRect

## Modal overlay that lets the player choose one card from a set of offered cards.
## Instantiate programmatically, add to the scene tree, then call show_reward().
## Emits reward_accepted(card) when a card is chosen, reward_skipped when the
## player declines all cards.

signal reward_accepted(card: CardData)
signal reward_skipped

# ── Layout constants ───────────────────────────────────────────────────────────

const CARD_W: float = 180.0
const CARD_H: float = 252.0
const CARD_GAP: float = 32.0

# Type/rarity label colours — mirrors card_visual conventions
const _TYPE_COLORS: Dictionary = {
	CardData.CardType.ATTACK: RitualDesign.GOLD,
	CardData.CardType.SKILL: Color("#85B7EB"),
	CardData.CardType.POWER: Color("#534AB7"),
	CardData.CardType.SANITY: Color("#3C3489"),
}
const _RARITY_LABELS: Dictionary = {
	CardData.Rarity.COMMON: "Común",
	CardData.Rarity.UNCOMMON: "Infrecuente",
	CardData.Rarity.RARE: "Rara",
	CardData.Rarity.LEGENDARY: "Legendaria",
}
const _TYPE_LABELS: Dictionary = {
	CardData.CardType.ATTACK: "Ataque",
	CardData.CardType.SKILL: "Habilidad",
	CardData.CardType.POWER: "Poder",
	CardData.CardType.SANITY: "Cordura",
}

# ── Private state ──────────────────────────────────────────────────────────────

var _choice_made: bool = false
var _cards: Array[CardData] = []
var _title_label: Label
var _cards_row: HBoxContainer
var _skip_btn: Button


func _ready() -> void:
	theme = RitualDesign.get_theme()
	_build_ui()
	visible = false
	modulate.a = 0.0


# ── Public API ─────────────────────────────────────────────────────────────────

## Display the modal with the given card choices.
## Pass an Array[CardData] with 1-4 entries; typically 3.
func show_reward(cards: Array[CardData], title: String = "ELIGE UNA RECOMPENSA") -> void:
	_choice_made = false
	_cards = cards
	_title_label.text = title
	_populate_cards()
	visible = true
	if cards.is_empty():preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(_skip_btn)
	else:preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(_cards_row.get_child(0))
	var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tw.tween_property(self, "modulate:a", 1.0, 0.35)


# ── UI construction (done once in _ready) ─────────────────────────────────────

func _build_ui() -> void:
	# Full-screen dim overlay
	color = Color("0906108c")
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# ── Outer panel ────────────────────────────────────────────────────────────
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 480)
	var ps := RitualDesign.reading_panel(RitualDesign.GOLD,18)
	panel.add_theme_stylebox_override("panel", ps)
	preload("res://scripts/ui/ritual/firmamento.gd").mount(panel)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 28)
	margin.add_child(vbox)

	# ── Header row: cuneiform decorations + title ──────────────────────────────
	var header_row := HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	header_row.add_theme_constant_override("separation", 16)
	vbox.add_child(header_row)

	var cune_l := Label.new()
	cune_l.text = "—"
	cune_l.add_theme_color_override("font_color", RitualDesign.BRONZE)
	cune_l.add_theme_font_size_override("font_size", 16)
	header_row.add_child(cune_l)

	_title_label = Label.new()
	_title_label.add_theme_font_override("font", RitualDesign.heading_font())
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_color", RitualDesign.GOLD)
	_title_label.add_theme_font_size_override("font_size", 26)
	header_row.add_child(_title_label)

	var cune_r := Label.new()
	cune_r.text = "—"
	cune_r.add_theme_color_override("font_color", RitualDesign.BRONZE)
	cune_r.add_theme_font_size_override("font_size", 16)
	header_row.add_child(cune_r)

	# Gold separator
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = RitualDesign.GOLD
	sep.modulate.a = 0.45
	vbox.add_child(sep)

	# ── Cards row (populated dynamically in show_reward) ──────────────────────
	_cards_row = HBoxContainer.new()
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.add_theme_constant_override("separation", int(CARD_GAP))
	vbox.add_child(_cards_row)

	# ── Skip button ────────────────────────────────────────────────────────────
	_skip_btn = Button.new()
	_skip_btn.text = "No necesito esto ahora"
	_skip_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_btn.theme_type_variation = "RitualSecondary"
	_skip_btn.custom_minimum_size.y = 54
	_skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_btn.pressed.connect(_on_skip_pressed)
	vbox.add_child(_skip_btn)


# ── Card population ────────────────────────────────────────────────────────────

func _populate_cards() -> void:
	for child in _cards_row.get_children():
		_cards_row.remove_child(child)
		child.queue_free()

	for card in _cards:
		_cards_row.add_child(_build_card_panel(card))


func _build_card_panel(card: CardData) -> Control:
	var btn := Button.new()
	btn.theme_type_variation = "RitualChoice"
	btn.add_theme_stylebox_override("normal",RitualDesign.reading_panel(RitualDesign.GOLD,0))
	btn.add_theme_stylebox_override("hover",RitualDesign.reading_panel(RitualDesign.IVORY,0))
	btn.custom_minimum_size = Vector2(236, 400)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.tooltip_text = card.card_name + "\n" + card.description
	btn.pressed.connect(func(): _on_card_chosen(card))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)
	var title := RitualDesign.label(card.card_name, 21, RitualDesign.IVORY, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	col.add_child(RitualDesign.label("%s  ·  Coste %s" % [_TYPE_LABELS.get(card.card_type,""),str(card.energy_cost)], 14, RitualDesign.GOLD))
	col.add_child(_card_art(card, Vector2(0,145)))
	var description := RichTextLabel.new()
	description.bbcode_enabled = true
	description.text = KeywordRegistry.rich(card.description)
	description.fit_content = true
	description.scroll_active = false
	description.add_theme_font_size_override("normal_font_size", 16)
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(description)
	col.add_child(RitualDesign.label(_RARITY_LABELS.get(card.rarity,""), 13, RitualDesign.MUTED))
	col.minimum_size_changed.connect(func(): btn.custom_minimum_size.y = maxf(400, col.get_combined_minimum_size().y+32))
	return btn

func _card_art(card: CardData, minimum: Vector2) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = minimum
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", RitualDesign.box(Color("#151B16"), RitualDesign.BRONZE, 1, 5))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if card.art_texture:
		var art := TextureRect.new()
		art.texture = card.art_texture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(art)
	else:
		frame.add_child(RitualOrnament.new())
	return frame


func show_card(card: CardData, is_curse: bool = false) -> void:
	for child in get_children(): child.queue_free()
	visible = true
	modulate.a = 0.0
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(850, 500)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side, 24)
	panel.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 22)
	margin.add_child(stack)
	var accent := RitualDesign.BLOOD if is_curse else RitualDesign.GOLD
	stack.add_child(RitualDesign.label("EL PRECIO DEL PACTO" if is_curse else "OFRENDA RECIBIDA", 15, accent))
	_add_separator(stack, accent, 0.4)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 30)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(body)
	body.add_child(_card_art(card, Vector2(250,300)))
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 16)
	body.add_child(detail)
	var name_label := RitualDesign.label(card.card_name, 32, RitualDesign.IVORY, true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(name_label)
	detail.add_child(RitualDesign.label("%s  ·  %s  ·  Coste %s" % [_TYPE_LABELS.get(card.card_type,""),_RARITY_LABELS.get(card.rarity,""),str(card.energy_cost)], 15, accent))
	var description := RichTextLabel.new()
	description.bbcode_enabled = true
	description.text = KeywordRegistry.rich(card.description)
	description.custom_minimum_size.y = 150
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("normal_font_size", 20)
	detail.add_child(description)
	var note := RitualDesign.label("La maldición ya forma parte de tu mazo." if is_curse else "La carta ya forma parte de tu mazo.", 14, RitualDesign.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(note)
	var btn := _make_accept_button(accent,"ACEPTAR")
	stack.add_child(btn)
	btn.grab_focus.call_deferred()
	var fade := create_tween()
	fade.tween_property(self,"modulate:a",1.0,0.25)
	await btn.pressed
	btn.disabled = true
	var fade_out := create_tween()
	fade_out.tween_property(self,"modulate:a",0.0,0.2)
	await fade_out.finished
	visible = false


func show_relic(relic: RelicData) -> void:
	for child in get_children():
		child.queue_free()

	visible = true
	modulate.a = 0.0

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	panel.scale = Vector2.ONE
	var ps := RitualDesign.panel_style()
	ps.bg_color = RitualDesign.INK
	ps.border_color = RitualDesign.BRONZE
	ps.border_width_left = 1; ps.border_width_right = 1
	ps.border_width_top = 1;  ps.border_width_bottom = 1
	ps.corner_radius_top_left = 4; ps.corner_radius_top_right = 4
	ps.corner_radius_bottom_left = 4; ps.corner_radius_bottom_right = 4
	panel.add_theme_stylebox_override("panel", ps)
	center.add_child(panel)

	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 28)
	mg.add_theme_constant_override("margin_right", 28)
	mg.add_theme_constant_override("margin_top", 24)
	mg.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(mg)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	mg.add_child(vbox)

	var hdr := Label.new()
	hdr.add_theme_font_override("font", RitualDesign.heading_font())
	hdr.text = "RELIQUIA CONSAGRADA"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 25)
	hdr.add_theme_color_override("font_color", RitualDesign.GOLD)
	vbox.add_child(hdr)
	if relic.icon:
		var icon := TextureRect.new()
		icon.texture = relic.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size.y = 120
		vbox.add_child(icon)
		var gestos = preload("res://scripts/ui/components/relic_gestures.gd")
		if gestos.mount(icon,relic.id):
			icon.material.set_shader_parameter("foco",1.)
			gestos.animate(icon,icon.create_tween().set_parallel(true))

	_add_separator(vbox, RitualDesign.GOLD, 0.45)

	var name_lbl := Label.new()
	name_lbl.text = relic.relic_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 30)
	name_lbl.add_theme_font_override("font", RitualDesign.heading_font())
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_color_override("font_color", RitualDesign.GOLD)
	vbox.add_child(name_lbl)

	var desc_lbl := RichTextLabel.new()
	desc_lbl.bbcode_enabled = true
	desc_lbl.text = KeywordRegistry.rich(relic.description)
	desc_lbl.custom_minimum_size = Vector2(0, 110)
	desc_lbl.add_theme_font_size_override("normal_font_size", 20)
	desc_lbl.add_theme_color_override("default_color", RitualDesign.IVORY)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc_lbl)
	var note := RitualDesign.label("La reliquia ya está en tu inventario.",14,RitualDesign.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(note)

	_add_separator(vbox, RitualDesign.GOLD, 0.3)

	var btn := _make_accept_button(RitualDesign.GOLD, "ACEPTAR")
	vbox.add_child(btn)
	btn.grab_focus.call_deferred()

	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.28)
	tw.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await btn.pressed
	btn.disabled = true

	var tw_out := create_tween()
	tw_out.tween_property(self, "modulate:a", 0.0, 0.2)
	await tw_out.finished
	visible = false


func _add_separator(parent: VBoxContainer, col: Color, alpha: float) -> void:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(col.r, col.g, col.b, alpha)
	parent.add_child(sep)


func _make_accept_button(_border_col: Color, label: String) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.theme_type_variation = "RitualPrimary"
	btn.custom_minimum_size.y = 54
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


# ── Callbacks ──────────────────────────────────────────────────────────────────

func _claim_choice() -> bool:
	if _choice_made or not visible: return false
	_choice_made = true
	_disable_choice_buttons(self)
	return true

func _disable_choice_buttons(parent: Node) -> void:
	for child in parent.get_children():
		if child is BaseButton:
			child.disabled = true
			child.release_focus()
		_disable_choice_buttons(child)


func _on_card_chosen(card: CardData) -> void:
	if not _cards.has(card) or not _claim_choice(): return
	RunState.current_deck.append(card)
	RunState.save_run_to_slot()
	await _fade_out()
	reward_accepted.emit(card)


func _on_skip_pressed() -> void:
	if not _claim_choice(): return
	await _fade_out()
	reward_skipped.emit()


func _fade_out() -> void:
	var tw := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	await tw.finished
	visible = false
	queue_free()
