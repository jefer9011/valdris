extends TextureRect
## Proyección de la cara. Las zonas de entrada y los movimientos siguen en CardVisual.
var card: CardVisual
var tilt := Vector2.ZERO
var goal := Vector2.ZERO
var lift := 0.0
var light := 1.0
var active := false
var dim := false
var ready_face := false
var hand := false
var surface: SubViewport
var ink: Control
var signature := []

func mount(source, in_hand := false):
	card = source
	hand = in_hand
	if hand:
		card.visual_root.add_child(self)
	else:
		card.add_child(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	z_index = 6
	hide()
	surface = SubViewport.new()
	surface.disable_3d = true
	surface.transparent_bg = true
	surface.gui_disable_input = true
	surface.size = Vector2i(card.custom_minimum_size)
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(surface)
	ink = preload("res://scripts/cards/folio_face.gd").new()
	ink.card = card
	surface.add_child(ink)
	texture = surface.get_texture()
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/ui/relic_hover.gdshader")
	material.set_shader_parameter("hand_glow",hand)
	material.set_shader_parameter("aspect_y", card.custom_minimum_size.y / card.custom_minimum_size.x)
	card.resized.connect(_layout)
	_layout()
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	ready_face = true
	if hand:
		_present(active)
	else:
		card.visual_root.hide()
		show()

func _layout():
	size = card.size * 1.32
	position = (card.size - size) * .5

func point(at):
	if hand and card.pick_right > card.pick_left:
		# Normalizar contra el hueco de la mano, incluso cuando las cartas se solapan.
		var slot = card.get_transform() * at - card.target_pos
		at.x = inverse_lerp(card.pick_left, card.pick_right, slot.x) * card.size.x
		at.y = slot.y
	goal = (at / card.size * 2.0 - Vector2.ONE).clamp(Vector2(-1,-1), Vector2.ONE)
	if hand: goal *= .76
	set_process(true)

func focus(on, muted, mouse):
	active = on
	dim = muted
	if not mouse: goal = Vector2.ZERO
	set_process(true)

func _present(on):
	if visible == on and (not on or card.folio.modulate.a == 0.): return
	card.folio.modulate.a = 0.0 if on else 1.0
	visible = on

func sync_hand(on, immediate):
	if immediate:
		active = false
		tilt = Vector2.ZERO
		goal = Vector2.ZERO
		lift = 0.
		_present(false)
		set_process(false)
		return
	if on != active: focus(on, false, on)
	if not on: return
	var state = [card.base_card_data, card.description_label.text, card.cost_label.text,
		card.current_threshold, card.is_playable, Color(card.folio.modulate,1.), card._conviction_discount_active, card.name_label.text]
	if state != signature:
		material.set_shader_parameter("lit",card.is_playable)
		self_modulate=Color(card.folio.modulate,1.)
		signature = state
		ink.queue_redraw()
		surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	if ready_face: _present(true)

func _process(delta):
	if not ready_face: return
	var target = goal if active else Vector2.ZERO
	var amount = 1.0 if active else 0.0
	var tone = .84 if dim else 1.
	var t = 1. - exp(-delta * 16.)
	tilt = tilt.lerp(target,t)
	lift = lerpf(lift,amount,t)
	light = lerpf(light,tone,t)
	if tilt.distance_to(target)<.001 and absf(amount-lift)<.001 and absf(tone-light)<.001:
		tilt = target
		lift = amount
		light = tone
		set_process(false)
	if hand and not active and lift < .035:
		_present(false)
	material.set_shader_parameter("tilt",tilt)
	material.set_shader_parameter("lift",lift)
	material.set_shader_parameter("light",light)
