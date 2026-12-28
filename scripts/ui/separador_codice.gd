extends Control
## La zona de entrada del botón original permanece fija durante el recorrido.
var indice: int
var boton: Button
var piel := ColorRect.new()
var relieve := Control.new()
var tiron: Tween
var brillo: Tween
var elevacion := 0.
var reflejo := -1.
var encima := false
var hundido := false
var nombre: String
var pila := false
const LATON = Color("c39856")
const LUZ = Color("ffe3a1")

func montar(b: Button, i: int, es_pila := false):
	pila = es_pila
	boton = b
	indice = i
	nombre = b.name if pila else ["Logros","Cartas","Sinergias"][i]
	b.accessibility_name = nombre
	b.text = ""
	for estado in ["normal","pressed","hover","hover_pressed","focus","disabled"]:
		b.add_theme_stylebox_override(estado,StyleBoxEmpty.new())
	mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for nodo in [piel,relieve]:
		nodo.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(nodo)
	piel.material = ShaderMaterial.new()
	piel.material.shader = preload("res://scripts/ui/cuero_separador.gdshader")
	piel.material.set_shader_parameter("semilla",float(i*137))
	relieve.draw.connect(_grabar)
	b.mouse_entered.connect(_hover.bind(true))
	b.mouse_exited.connect(_hover.bind(false))
	b.focus_entered.connect(_enfocar)
	b.focus_exited.connect(actualizar)
	b.button_down.connect(_presion.bind(true))
	b.button_up.connect(_presion.bind(false))
	b.visibility_changed.connect(_reiniciar)
	_reiniciar()

func _reiniciar():
	encima = false
	hundido = false
	if tiron: tiron.kill()
	if brillo: brillo.kill()
	reflejo = -1.
	_alzar(1. if boton.button_pressed else 0.)

func _enfocar():
	if not encima and not boton.button_pressed:
		AudioManager.folio("tira", .96 + indice * .035)
	actualizar()

func _hover(valor: bool):
	if valor and not encima and not boton.button_pressed and not boton.has_focus():
		AudioManager.folio("tira", .96 + indice * .035)
	encima = valor
	actualizar()

func _presion(valor: bool):
	hundido = valor
	actualizar()

func actualizar():
	var elegido := boton.button_pressed
	var atento := encima or boton.has_focus()
	var altura := .24 if hundido else (1. if elegido else .73 if atento else 0.)
	if tiron: tiron.kill()
	if not MapRitualDesign.motion_enabled or not is_visible_in_tree():
		_alzar(altura)
		return
	tiron = create_tween()
	tiron.tween_method(_alzar,elevacion,altura,.07 if hundido else .22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if (atento or elegido) and not hundido and (not brillo or not brillo.is_running()):
		brillo = create_tween()
		brillo.tween_method(_destello,-1.4,1.4,.48)

func _destello(t: float):
	reflejo = t
	relieve.queue_redraw()

func _alzar(t: float):
	elevacion = t
	var alto := roundf(62.+t*19.)
	piel.position.y = 83.-alto
	piel.size = Vector2(216,alto)
	piel.material.set_shader_parameter("altura",alto)
	piel.material.set_shader_parameter("realce",t)
	piel.material.set_shader_parameter("cuero",Color("762d20") if boton.button_pressed else Color("432820"))
	relieve.position = piel.position + Vector2(0,roundf(alto*.51))
	relieve.queue_redraw()

func _grabar():
	var n := relieve
	var h := piel.size.y
	var hilo := Color("b79563",.64)
	var y := 6.-roundf(h*.51)
	for x in range(14,202,7):
		n.draw_line(Vector2(x,y),Vector2(x+4,y+.3),hilo,1.,true)
	for x in [6,210]:
		for j in range(14,int(h)-6,7):
			n.draw_line(Vector2(x,y+j-6),Vector2(x,y+j-2),hilo,1.,true)
	var metal := LATON.lerp(LUZ,elevacion*.58)
	for x in [16,200]:
		n.draw_circle(Vector2(x,0),3.4,Color("140b08"),true,-1,true)
		n.draw_circle(Vector2(x,-.65),2.6,Color("996537"),true,-1,true)
		n.draw_circle(Vector2(x-.6,-1.35),1.45,metal,true,-1,true)
	var fuente := RitualDesign.heading_font()
	var punto := Vector2(70,8)
	n.draw_string(fuente,punto+Vector2(0,2),nombre,HORIZONTAL_ALIGNMENT_CENTER,121,20 if pila else 24,Color("170907"))
	n.draw_string(fuente,punto,nombre,HORIZONTAL_ALIGNMENT_CENTER,121,20 if pila else 24,Color("d7b889").lerp(Color("fff0cd"),elevacion))
	for k in 3:
		n.draw_set_transform(Vector2(46,1.6-k*.95))
		var tono := [Color("130905"),Color("84522b"),metal][k] as Color
		_emblema(n,tono,3.25-k*.8)
	n.draw_set_transform(Vector2(46,0))
	if absf(reflejo)<1.:
		var p := Vector2.from_angle(reflejo*1.48-PI*.5)*16.
		var fulgor := Color(LUZ,1.-absf(reflejo))
		n.draw_line(p-Vector2(5,0),p+Vector2(5,0),fulgor,1.,true)
		n.draw_line(p-Vector2(0,4),p+Vector2(0,4),fulgor,1.,true)
	if boton.button_pressed:
		n.draw_set_transform(Vector2(108,h*.49-4))
		for s in [-1,1]: n.draw_line(Vector2(7*s,0),Vector2(67*s,0),LATON,1.,true)
		preload("res://scripts/ui/laton_carta.gd").rombo(n,Vector2.ZERO,Vector2(5,3),LUZ)

func _emblema(n: Control,c: Color,w: float):
	if pila:
		match indice:
			0:
				n.draw_rect(Rect2(-9,-14,18,24),c,false,w,true)
				n.draw_polyline(PackedVector2Array([Vector2(13,-10),Vector2(13,14),Vector2(-6,14)]),c,w,true)
				preload("res://scripts/ui/laton_carta.gd").rombo(n,Vector2.ZERO,Vector2(4,7),c)
			1:
				n.draw_polyline(PackedVector2Array([Vector2(-13,5),Vector2(0,13),Vector2(13,5)]),c,w,true)
				n.draw_polyline(PackedVector2Array([Vector2(-13,-2),Vector2(0,6),Vector2(13,-2)]),c,w,true)
				n.draw_line(Vector2(0,-14),Vector2(0,5),c,w,true)
			2:
				n.draw_polyline(PackedVector2Array([Vector2(0,15),Vector2(-9,10),Vector2(-12,1),Vector2(-7,-7),Vector2(-5,0),Vector2(2,-16),Vector2(6,-2),Vector2(10,-6),Vector2(12,4),Vector2(8,11),Vector2(0,15),Vector2(2,3)]),c,w,true)
		return
	match indice:
		0:
			n.draw_polyline(PackedVector2Array([Vector2(0,16),Vector2(0,6),Vector2(-2,-10),Vector2(0,-18),Vector2(2,-10),Vector2(0,6)]),c,w,true)
			n.draw_line(Vector2(-6,6),Vector2(6,6),c,w,true)
			for s in [-1,1]:
				for j in 5:
					var a := Vector2(sin(.22+j*.32)*s,cos(.22+j*.32))*13.
					n.draw_line(a,a+Vector2(5*s,-6),c,w,true)
					n.draw_line(a,a+Vector2(-2*s,-5),c,w,true)
		1:
			for s in [-1,1]:
				n.draw_polyline(PackedVector2Array([Vector2(9*s,-9),Vector2(17*s,-6),Vector2(10*s,13)]),c,w,true)
			n.draw_rect(Rect2(-8,-14,16,27),c,false,w,true)
			preload("res://scripts/ui/laton_carta.gd").rombo(n,Vector2.ZERO,Vector2(4,8),c)
		2:
			for s in [-1,1]:
				n.draw_arc(Vector2(s*6,0),10,0,TAU,40,c,w,true)
				n.draw_line(Vector2(0,17*s),Vector2(0,11*s),c,w,true)
			n.draw_circle(Vector2.ZERO,2.,c)
