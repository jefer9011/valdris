extends Control
## El registro queda pendiente hasta la impresión. Las filas fuera de la página esperan.
var clave: String
var vista: ScrollContainer
var cera := ColorRect.new()
var marca := Control.new()
var prensa := Control.new()
var tiempo := 0.
var demora := 0.
var impreso := false
var voto := false
var variante := 0
var pagina: Control

func montar(id: String, libro: Control, scroll: ScrollContainer, turno: int):
	clave = id
	pagina = libro
	vista = scroll
	voto = ProgressionManager.ACHIEVEMENT_CARDS.has(id)
	variante = id.hash() % 7
	demora = .39
	custom_minimum_size = Vector2(96,92)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE
	for parte in [cera,marca,prensa]:
		parte.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(parte)
	_preparar_cera()
	prensa.draw.connect(_matriz)
	prensa.hide()
	impreso = id not in ProgressionManager.unread_achievements
	cera.visible = impreso
	set_process(not impreso)
	if not impreso and (not MapRitualDesign.motion_enabled or DisplayServer.get_name()=="headless"):
		_imprimir(false)
		set_process(false)

func _preparar_cera():
	cera.size = Vector2(90,90)
	cera.position = Vector2(3,1)
	cera.pivot_offset = Vector2(45,45)
	cera.rotation = (variante-3)*.05
	cera.material = ShaderMaterial.new()
	cera.material.shader = preload("res://scripts/ui/ritual/lacre_logro.gdshader")
	cera.material.set_shader_parameter("semilla",float(variante))
	marca.reparent(cera,false)
	marca.position = cera.pivot_offset
	marca.draw.connect(_insignia)

func _insignia():
	var grabado := preload("res://scripts/ui/ritual/grabados_lacre.gd").textura(clave)
	if grabado:
		var luz := Color("ffda84") if voto else Color("ff975b")
		var campo := Rect2(-22,-22,44,44)
		marca.draw_texture_rect(grabado,Rect2(-21.5,-20.35,44,44),false,luz)
		marca.draw_texture_rect(grabado,campo,false,Color("400706"))
	for i in 4:
		var pos := Vector2.from_angle(i*2.4+variante)*40.
		marca.draw_circle(pos,2.5-i*.41,Color("780f07"),true,-1,true)
		marca.draw_circle(pos-Vector2(.4,.65),.78,Color("df5b35"))

func _matriz():
	for i in 12:
		var p := Vector2(0,-i)
		prensa.draw_circle(p,33.,Color("61371d").lerp(Color("d0964e"),float(i%6)/6.),true,-1,true)
	prensa.draw_circle(Vector2(0,-12),31,Color("392114"),true,-1,true)
	for radio in [29,25,18]:
		prensa.draw_arc(Vector2(0,-12),radio,0,TAU,48,Color("e8bf7a"),1.6,true)
	for i in 25:
		var p := Vector2(0,-12)+Vector2(-i*.33,-i*.93)
		prensa.draw_circle(p,13+abs(12-i)*.55,Color("25110c").lerp(Color("683721"),i/25.),true,-1,true)
	prensa.draw_circle(Vector2(-8,-36),19,Color("ad7846"),true,-1,true)
	prensa.draw_circle(Vector2(-8,-36),16,Color("301610"),true,-1,true)
	preload("res://scripts/ui/laton_carta.gd").rombo(prensa,Vector2(-8,-36),Vector2(7,13),Color("d6a15f"))

func _imprimir(sonar: bool):
	impreso = true
	cera.show()
	ProgressionManager.mark_journal_read(clave)
	if sonar:
		pagina.revelar_lacre(clave)
		AudioManager.play("v162/lacre")
		AudioManager.folio("cerrar_libro",.79)

func _process(delta: float):
	if not is_visible_in_tree() or pagina._closing or (is_instance_valid(pagina.giro) and not pagina.giro.is_queued_for_deletion()): return
	if not impreso and not vista.get_global_rect().has_point(global_position + size*.5):
		pagina.terminar_lacre(clave)
		tiempo = 0.
		prensa.hide()
		return
	if not impreso and pagina.estampando != clave:
		if pagina.estampando != "": return
		tiempo = 0.
		pagina.preparar_lacre(clave)
	tiempo += delta
	var t := tiempo-demora
	if t < 0.: return
	if t >= .19 and not impreso: _imprimir(true)
	var alto := 1.-pow(minf(1.,t/.19),3.) if t < .19 else smoothstep(.265,.49,t)
	prensa.visible = t < .49
	prensa.position = Vector2(48,49) + Vector2(24,-52)*alto
	prensa.scale = Vector2.ONE*(1.+alto*.32)
	prensa.modulate.a = 1.-alto*alto*alto
	if impreso:
		var golpe := maxf(0.,1.-(t-.19)*5.)
		cera.scale = Vector2.ONE*(1.+.15*golpe)
		cera.material.set_shader_parameter("calor",1.-smoothstep(.35,1.18,t))
	if t >= 1.42:
		pagina.terminar_lacre(clave)
		set_process(false)
