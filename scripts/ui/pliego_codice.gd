extends Control
const Laton = preload("res://scripts/ui/laton_carta.gd")
const Oro = Color("c69b59")
const Bronce = Color("815832")


func _ready():
	var fondo := ColorRect.new()
	fondo.mouse_filter = MOUSE_FILTER_IGNORE
	fondo.material = ShaderMaterial.new()
	fondo.material.shader = preload("res://scripts/ui/papel_codice.gdshader")
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var orla := Control.new()
	orla.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(orla)
	orla.draw.connect(_ornamento.bind(orla))

const GRAJO = preload("res://art/events/grajo.png")
var actual: Texture2D
var transicion: Tween

var lavado: Tween
func revelar_lamina():
	var mat: ShaderMaterial = get_child(0).material
	if lavado: lavado.kill()
	if not MapRitualDesign.motion_enabled:
		mat.set_shader_parameter("revelar",1.)
		return
	lavado = create_tween()
	lavado.tween_property(mat,"shader_parameter/revelar",1.,1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func grabado(arte: Texture2D, animar := false, velada := false, semilla := 0):
	if arte == null: arte = GRAJO
	var mat: ShaderMaterial = get_child(0).material
	if lavado: lavado.kill()
	if actual:
		mat.set_shader_parameter("revelado_previo",mat.get_shader_parameter("revelar"))
		mat.set_shader_parameter("semilla_previa",mat.get_shader_parameter("semilla"))
	mat.set_shader_parameter("revelar",0. if velada else 1.)
	mat.set_shader_parameter("semilla",float(semilla % 73))
	if transicion: transicion.kill()
	if animar and actual and actual != arte and MapRitualDesign.motion_enabled:
		mat.set_shader_parameter("anterior", actual)
		mat.set_shader_parameter("era_grajo", actual == GRAJO)
		mat.set_shader_parameter("proporcion", float(actual.get_width()) / actual.get_height())
		mat.set_shader_parameter("fundido", 0.)
		transicion = create_tween()
		transicion.tween_property(mat,"shader_parameter/fundido",1.,.32)
	else:
		mat.set_shader_parameter("fundido", 1.)
	actual = arte
	mat.set_shader_parameter("grajo", arte == GRAJO)
	mat.set_shader_parameter("estampa", arte)
	mat.set_shader_parameter("aspecto", float(arte.get_width()) / arte.get_height())

func _ornamento(n: Control):
	for lado in [0,1]:
		n.draw_set_transform(Vector2.ZERO)
		var origen := Vector2(42+752*lado,42)
		var rect := Rect2(origen,Vector2(704,762))
		n.draw_rect(rect,Bronce,false,1.)
		n.draw_rect(rect.grow(-5),Color(Bronce,.48),false,1.)
		for a in [0,1]:
			for b in [0,1]:
				n.draw_set_transform(origen+rect.size*Vector2(a,b),0,Vector2(1-2*a,1-2*b))
				n.draw_polyline(PackedVector2Array([Vector2(0,72),Vector2(0,30),Vector2(30,0),Vector2(72,0)]),Oro,1.6,true)
				for r in [11,17,23]:
					n.draw_arc(Vector2(7,7),r,0,PI*.5,24,Bronce,1.,true)
				Laton.rombo(n,Vector2(8,8),Vector2(4,7),Oro)
		n.draw_set_transform(Vector2(394+752*lado,141))
		for s in [-1,1]:
			n.draw_line(Vector2(17*s,0),Vector2(245*s,0),Bronce,1.)
			Laton.rombo(n,Vector2(238*s,0),Vector2(8,2),Oro)
		Laton.rombo(n,Vector2.ZERO,Vector2(6,10),Oro)
	n.draw_set_transform(Vector2.ZERO)
	for i in 17:
		var y := 55+i*46
		n.draw_line(Vector2(765,y),Vector2(775,y+6),Color("795339"),2.,true)
		n.draw_circle(Vector2(765,y),2,Color.BLACK)
		n.draw_circle(Vector2(775,y+6),2,Color.BLACK)
