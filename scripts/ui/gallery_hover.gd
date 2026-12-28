extends Node
## Solo se crea una superficie al entrar en una carta. Al salir se libera.
var card: CardVisual
var face: TextureRect
var over := false
var return_time := 0.0
var original_z: int

static func attach(target: CardVisual):
	if DisplayServer.get_name() == "headless": return
	var helper = new()
	helper.name = "GalleryHover"
	helper.card = target
	target.add_child(helper)

func _ready():
	set_process(false)
	card.mouse_entered.connect(_enter)
	card.mouse_exited.connect(_leave)
	card.gui_input.connect(_motion)
	card.focus_entered.connect(_focus)
	card.focus_exited.connect(_blur)
	card.visibility_changed.connect(_visibility)

func _visibility():
	if not card.is_visible_in_tree():
		over = false
		_drop()

func _enter():
	over = true
	_focus()
	if face: face.point(card.get_local_mouse_position())

func _motion(event: InputEvent):
	if event is InputEventMouseMotion and not event.relative.is_zero_approx():
		if not over: _enter()
		if face: face.point(event.position)

func _leave():
	over = false
	if card.has_focus():
		if face: face.point(card.size * .5)
	else:
		_blur()

func _focus():
	if not card.is_visible_in_tree() or not card.folio or not card.folio.visible: return
	# El foco y el ratón pueden activar la misma inclinación.
	if not face:
		AudioManager.folio("roce")
		original_z = card.z_index
		face = preload("res://scripts/ui/relic_hover.gd").new()
		face.mount(card, true)
		# El borde de la cuadrícula coincide con la máscara del scroll.
		if card.view_mode == CardVisual.ViewMode.GRID:
			face.pivot_offset = face.size * .5
			face.scale = Vector2.ONE * .98
	card.z_index = 8
	return_time = 0.
	face.sync_hand(true, false)
	set_process(true)

func _blur():
	if not over and face:
		face.sync_hand(false, false)
		return_time = .32

func _process(delta):
	if not is_instance_valid(face): return
	if return_time > 0.:
		return_time -= delta
		if return_time <= 0.: _drop()
	elif card.folio and card.folio.visible:
		face.sync_hand(true, false)
	else:
		_drop()

func _drop():
	set_process(false)
	if not is_instance_valid(face): return
	card.z_index = original_z
	face.sync_hand(false, true)
	face.queue_free()
	face = null
