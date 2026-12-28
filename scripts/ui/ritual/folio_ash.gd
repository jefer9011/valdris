extends TextureRect
## Una impresión de la carta al salir. La frontera quemada no altera su descripción.
var progress := 0.0:
	set(value):
		progress = value
		material.set_shader_parameter("consumed", value)

func mount(card: CardVisual):
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	z_index = 7
	hide()
	card.visual_root.add_child(self)
	size = card.size
	var surface := SubViewport.new()
	surface.disable_3d = true
	surface.gui_disable_input = true
	surface.transparent_bg = true
	surface.size = Vector2i(size)
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(surface)
	var face = preload("res://scripts/cards/folio_face.gd").new()
	face.card = card
	surface.add_child(face)
	texture = surface.get_texture()
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/ui/ritual/folio_ash.gdshader")
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or not is_instance_valid(card): return
	card.folio.hide()
	card.visual_root.self_modulate.a = 0.
	show()
