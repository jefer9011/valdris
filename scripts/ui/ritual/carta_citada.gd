extends CanvasLayer
## Vista de consulta. No participa en el reparto ni en la navegación.
var grupo:Control
var transicion:Tween
var retirando := false
var actual:CardData
var izquierda := true
var carta:CardVisual
var sombra:Panel
var margen_codice := false

static func crear(origen:Control):
	var vista=load("res://scripts/ui/ritual/carta_citada.gd").new()
	vista.layer=112
	origen.add_child(vista)
	origen.visibility_changed.connect(vista.cerrar)
	vista.hide()
	return vista

static func asociar(b:Button,data:CardData, en_codice := false):
	var vista=crear(b)
	if en_codice:
		vista.margen_codice = true
		var capa := b.get_canvas_layer_node()
		if capa:
			vista.layer = capa.layer + 1
	for entrada in [b.mouse_entered,b.focus_entered]:
		entrada.connect(vista.mostrar.bind(data,true))
	b.pressed.connect(vista.cerrar)
	b.mouse_exited.connect(func():
		if not b.has_focus():vista.retirar())
	b.focus_exited.connect(func():
		if not b.is_hovered():vista.retirar())

func mostrar(data:CardData,lado:bool):
	if not data or not get_parent().is_visible_in_tree():return
	if visible and not retirando and data==actual and lado==izquierda:return
	var retomar := visible and data==actual and lado==izquierda
	if transicion:transicion.kill()
	retirando=false
	actual=data
	izquierda=lado
	if not carta:
		grupo=Control.new()
		grupo.mouse_filter=Control.MOUSE_FILTER_IGNORE
		grupo.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
		grupo.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
		add_child(grupo)
		sombra=Panel.new()
		var marco:=StyleBoxFlat.new()
		marco.bg_color=Color("0d0908")
		marco.shadow_color=Color("000000ed")
		marco.shadow_size=48
		marco.set_corner_radius_all(13)
		marco.set_border_width_all(2)
		marco.border_color=Color("ba9459")
		sombra.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sombra.add_theme_stylebox_override("panel",marco)
		grupo.add_child(sombra)
		carta=preload("res://scenes/cards/card_visual.tscn").instantiate()
		grupo.add_child(carta)
		carta.view_mode=CardVisual.ViewMode.REWARD
		carta.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
		carta.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
	carta.card_data=data
	carta.update_sanity_values(100,0)
	var area=get_viewport().get_visible_rect().size
	var w=minf(406.,minf(area.x*.33,area.y*.49))
	if margen_codice: w = minf(w, area.x * .185)
	carta.custom_minimum_size=Vector2(w,roundf(w*438./316.))
	carta.size=carta.custom_minimum_size
	carta.position=(area*Vector2(.25 if lado else .75,.48)-carta.size*.5).round()
	if margen_codice: carta.position.x = roundf((area.x * .22 - w) * .5)
	sombra.position=carta.position-Vector2.ONE*5
	sombra.size=carta.size+Vector2.ONE*10
	if not retomar:
		grupo.position.y=7.
		grupo.modulate.a=0.
	show()
	transicion=create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	transicion.tween_property(grupo,"modulate:a",1.,.15)
	transicion.tween_property(grupo,"position:y",0.,.18)

func retirar():
	if not visible or retirando:return
	retirando=true
	if transicion:transicion.kill()
	transicion=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	transicion.tween_property(grupo,"modulate:a",0.,.095)
	transicion.tween_property(grupo,"position:y",4.,.095)
	transicion.chain().tween_callback(hide)

func cerrar():
	if transicion:transicion.kill()
	retirando=false
	hide()
