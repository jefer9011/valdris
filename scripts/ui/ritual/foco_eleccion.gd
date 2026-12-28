extends Node
## El primer gesto de navegación muestra el foco sin aceptar la opción.
static func preparar(inicio:Control):
	if not inicio:return
	var previo=inicio.get_viewport().gui_get_focus_owner()
	if previo:previo.release_focus()
	if not inicio.has_node("FocoEleccion"):
		var guia=load("res://scripts/ui/ritual/foco_eleccion.gd").new()
		guia.name="FocoEleccion"
		inicio.add_child(guia)
		guia.add_to_group("guias_eleccion")

func _input(e:InputEvent):
	var inicio:Control=get_parent()
	if not inicio.is_visible_in_tree() or RunState.has_node("Entrevelos"):return
	var foco=get_viewport().gui_get_focus_owner()
	if foco:
		if e is InputEventMouseMotion and e.relative.length()>1. and inicio.get_parent().is_ancestor_of(foco) and not foco.get_global_rect().has_point(e.position):
			foco.release_focus()
		return
	if not (e.is_action_pressed("ui_focus_next") or e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down")):return
	for guia in get_tree().get_nodes_in_group("guias_eleccion"):
		if guia!=self and guia.get_instance_id()>get_instance_id() and guia.get_parent().is_visible_in_tree():return
	inicio.grab_focus()
	if inicio.has_focus():get_viewport().set_input_as_handled()
