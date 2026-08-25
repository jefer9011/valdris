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
	CardData.CardType.ATTACK: Color("#C8A84B"),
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

var _cards: Array[CardData] = []
var _title_label: Label
var _cards_row: HBoxContainer
var _skip_btn: Button


func _ready() -> void:
	_build_ui()
	visible = false
	modulate.a = 0.0


# ── Public API ─────────────────────────────────────────────────────────────────

## Display the modal with the given card choices.
## Pass an Array[CardData] with 1-4 entries; typically 3.
func show_reward(cards: Array[CardData], title: String = "ELIGE UNA RECOMPENSA") -> void:
	_cards = cards
	_title_label.text = title
	_populate_cards()
	visible = true
	var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tw.tween_property(self, "modulate:a", 1.0, 0.35)


# ── UI construction (done once in _ready) ─────────────────────────────────────

func _build_ui() -> void:
	# Full-screen dim overlay
	color = Color(0.0, 0.0, 0.0, 0.82)
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# ── Outer panel ────────────────────────────────────────────────────────────
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 480)
	var ps := StyleBoxFlat.new()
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
	cune_l.text = "𒀭 𒆠"
	cune_l.add_theme_color_override("font_color", Color("#5A4520"))
	cune_l.add_theme_font_size_override("font_size", 16)
	header_row.add_child(cune_l)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_color", Color("#C8A84B"))
	_title_label.add_theme_font_size_override("font_size", 26)
	header_row.add_child(_title_label)

	var cune_r := Label.new()
	cune_r.text = "𒆠 𒀭"
	cune_r.add_theme_color_override("font_color", Color("#5A4520"))
	cune_r.add_theme_font_size_override("font_size", 16)
	header_row.add_child(cune_r)

	# Gold separator
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#C8A84B")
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
	_skip_btn.add_theme_font_size_override("font_size", 15)
	_skip_btn.add_theme_color_override("font_color", Color("#7A6030"))
	_skip_btn.add_theme_color_override("font_color_hover", Color("#C8A84B"))

	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(0, 0, 0, 0)
	_skip_btn.add_theme_stylebox_override("normal", ss)
	_skip_btn.add_theme_stylebox_override("hover", ss)
	_skip_btn.add_theme_stylebox_override("pressed", ss)
	_skip_btn.add_theme_stylebox_override("focus", ss)
	_skip_btn.pressed.connect(_on_skip_pressed)
	vbox.add_child(_skip_btn)


# ── Card population ────────────────────────────────────────────────────────────

func _populate_cards() -> void:
	for child in _cards_row.get_children():
		child.queue_free()

	for card in _cards:
		_cards_row.add_child(_build_card_panel(card))


func _build_card_panel(card: CardData) -> Control:
	# ── Outer button (the whole card is a clickable area) ──────────────────────
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(CARD_W, CARD_H)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# Remove default Button chrome; we paint everything ourselves
	var blank := StyleBoxFlat.new()
	blank.bg_color = Color(0, 0, 0, 0)
	btn.add_theme_stylebox_override("normal", blank)
	btn.add_theme_stylebox_override("focus", blank)

	# Hover style: faint gold glow border
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(0, 0, 0, 0)
	hover_sb.border_color = Color("#C8A84B")
	hover_sb.border_width_left = 2
	hover_sb.border_width_right = 2
	hover_sb.border_width_top = 2
	hover_sb.border_width_bottom = 2
	hover_sb.corner_radius_top_left = 10
	hover_sb.corner_radius_top_right = 10
	hover_sb.corner_radius_bottom_left = 10
	hover_sb.corner_radius_bottom_right = 10
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)

	# Scale animation on hover
	btn.mouse_entered.connect(func() -> void:
		var tw := btn.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.12)
		btn.pivot_offset = btn.size * 0.5
	)
	btn.mouse_exited.connect(func() -> void:
		var tw := btn.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.10)
	)

	btn.pressed.connect(func() -> void: _on_card_chosen(card))

	# ── Card face (MarginContainer + VBoxContainer) ────────────────────────────
	var face := PanelContainer.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var face_style := StyleBoxFlat.new()
	face_style.bg_color = Color("#1A1408")
	face_style.border_color = Color("#C8A84B")
	face_style.border_width_left = 1
	face_style.border_width_right = 1
	face_style.border_width_top = 1
	face_style.border_width_bottom = 1
	face_style.corner_radius_top_left = 10
	face_style.corner_radius_top_right = 10
	face_style.corner_radius_bottom_left = 10
	face_style.corner_radius_bottom_right = 10
	face.add_theme_stylebox_override("panel", face_style)
	btn.add_child(face)

	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 8)
	inner.add_theme_constant_override("margin_right", 8)
	inner.add_theme_constant_override("margin_top", 8)
	inner.add_theme_constant_override("margin_bottom", 8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(inner)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(col)

	# Header: cost badge + name
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(header)

	var cost_badge := Label.new()
	cost_badge.text = str(card.energy_cost)
	cost_badge.add_theme_font_size_override("font_size", 14)
	cost_badge.add_theme_color_override("font_color", Color("#C8A84B"))
	cost_badge.custom_minimum_size = Vector2(20, 0)
	cost_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(cost_badge)

	var name_lbl := Label.new()
	name_lbl.text = card.card_name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color("#D4C8A0"))
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(name_lbl)

	# Type badge
	var type_lbl := Label.new()
	var type_color: Color = _TYPE_COLORS.get(card.card_type, Color("#B4B2A9"))
	type_lbl.text = _TYPE_LABELS.get(card.card_type, "")
	type_lbl.add_theme_font_size_override("font_size", 11)
	type_lbl.add_theme_color_override("font_color", type_color)
	type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(type_lbl)

	# Art area (coloured placeholder, replaced by texture if available)
	var art_rect := ColorRect.new()
	art_rect.color = type_color.darkened(0.55)
	art_rect.custom_minimum_size = Vector2(0, 80)
	art_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(art_rect)

	if card.art_texture:
		var tex_rect := TextureRect.new()
		tex_rect.texture = card.art_texture
		tex_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_rect.add_child(tex_rect)

	# Separator
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = type_color
	div.modulate.a = 0.4
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(div)

	# Description
	var desc_lbl := RichTextLabel.new()
	desc_lbl.bbcode_enabled = true
	desc_lbl.text = card.description
	desc_lbl.custom_minimum_size = Vector2(0, 48)
	desc_lbl.add_theme_font_size_override("normal_font_size", 11)
	desc_lbl.add_theme_color_override("default_color", Color("#D4C8A0"))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(desc_lbl)

	# Rarity footer
	var rarity_lbl := Label.new()
	rarity_lbl.text = _RARITY_LABELS.get(card.rarity, "")
	rarity_lbl.add_theme_font_size_override("font_size", 10)
	rarity_lbl.add_theme_color_override("font_color", type_color.lightened(0.2))
	rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rarity_lbl)

	return btn


# ── Notification modal (single card already received) ─────────────────────────

## Awaitable notification that shows one card already added to the deck.
## is_curse=true uses red border + tint. Caller: await modal.show_card(card, is_curse)
func show_card(card: CardData, is_curse: bool = false) -> void:
	for child in get_children():
		child.queue_free()

	visible = true
	modulate.a = 0.0

	var border_col := Color("#CC4444") if is_curse else Color("#C8A84B")
	var header_txt := "𒀭  MALDICIÓN RECIBIDA  𒀭" if is_curse else "𒀭  CARTA OBTENIDA  𒀭"

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	panel.scale = Vector2(0.85, 0.85)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("#0D0B08")
	ps.border_color = border_col
	ps.border_width_left = 2; ps.border_width_right = 2
	ps.border_width_top = 2;  ps.border_width_bottom = 2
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
	hdr.text = header_txt
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", border_col)
	vbox.add_child(hdr)

	_add_separator(vbox, border_col, 0.45)

	# Card visual — disabled so it can't be clicked
	var card_center := CenterContainer.new()
	vbox.add_child(card_center)
	var card_btn := _build_card_panel(card)
	card_btn.disabled = true
	card_center.add_child(card_btn)

	if is_curse:
		var tint := ColorRect.new()
		tint.color = Color(0.8, 0.1, 0.1, 0.2)
		tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_btn.add_child(tint)

	_add_separator(vbox, border_col, 0.3)

	var btn := _make_accept_button(border_col, "ACEPTAR")
	vbox.add_child(btn)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.28)
	tw.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await btn.pressed

	var tw_out := create_tween()
	tw_out.tween_property(self, "modulate:a", 0.0, 0.2)
	await tw_out.finished
	visible = false


## Awaitable notification that shows a relic received.
func show_relic(relic: RelicData) -> void:
	for child in get_children():
		child.queue_free()

	visible = true
	modulate.a = 0.0

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	panel.scale = Vector2(0.85, 0.85)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("#0D0B08")
	ps.border_color = Color("#C8A84B")
	ps.border_width_left = 2; ps.border_width_right = 2
	ps.border_width_top = 2;  ps.border_width_bottom = 2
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
	hdr.text = "𒀭  RELIQUIA OBTENIDA  𒀭"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", Color("#C8A84B"))
	vbox.add_child(hdr)

	_add_separator(vbox, Color("#C8A84B"), 0.45)

	var name_lbl := Label.new()
	name_lbl.text = relic.relic_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", Color("#C8A84B"))
	vbox.add_child(name_lbl)

	var desc_lbl := RichTextLabel.new()
	desc_lbl.bbcode_enabled = true
	desc_lbl.text = relic.description
	desc_lbl.custom_minimum_size = Vector2(0, 48)
	desc_lbl.add_theme_font_size_override("normal_font_size", 15)
	desc_lbl.add_theme_color_override("default_color", Color("#D4C8A0"))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc_lbl)

	_add_separator(vbox, Color("#C8A84B"), 0.3)

	var btn := _make_accept_button(Color("#C8A84B"), "ACEPTAR")
	vbox.add_child(btn)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.28)
	tw.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await btn.pressed

	var tw_out := create_tween()
	tw_out.tween_property(self, "modulate:a", 0.0, 0.2)
	await tw_out.finished
	visible = false


func _add_separator(parent: VBoxContainer, col: Color, alpha: float) -> void:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(col.r, col.g, col.b, alpha)
	parent.add_child(sep)


func _make_accept_button(border_col: Color, label: String) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", border_col)
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color("#1A1408")
	bs.border_color = border_col
	bs.border_width_left = 1; bs.border_width_right = 1
	bs.border_width_top = 1;  bs.border_width_bottom = 1
	bs.content_margin_left = 32; bs.content_margin_right = 32
	bs.content_margin_top = 10; bs.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", bs)
	btn.add_theme_stylebox_override("focus", bs)
	var bh := bs.duplicate() as StyleBoxFlat
	bh.bg_color = Color("#221C0A")
	bh.border_width_left = 2; bh.border_width_right = 2
	bh.border_width_top = 2;  bh.border_width_bottom = 2
	btn.add_theme_stylebox_override("hover", bh)
	btn.add_theme_stylebox_override("pressed", bh)
	return btn


# ── Callbacks ──────────────────────────────────────────────────────────────────

func _on_card_chosen(card: CardData) -> void:
	RunState.current_deck.append(card)
	RunState.save_run_to_slot()
	await _fade_out()
	reward_accepted.emit(card)


func _on_skip_pressed() -> void:
	await _fade_out()
	reward_skipped.emit()


func _fade_out() -> void:
	var tw := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	await tw.finished
	visible = false
	queue_free()
