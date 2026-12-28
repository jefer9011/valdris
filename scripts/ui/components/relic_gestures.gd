extends RefCounted
# Índices de las siluetas de reliquias.gdshader y muestras del banco de efectos.
const ROWS := [
	["verde_dedal","puntada"],["verde_clavo","aldaba"],["verde_lengua","rescoldo"],
	["verde_tizon","extinguir"],["verde_huso","puntada"],["verde_azogue","luz"],
	["verde_campana","perfecto0"],["verde_espuela","espuela_tensar"],["cerrojo_del_umbral","aldaba"],
	["diadema_del_escenario","elegir"],["esquirla_del_templo","grave"],
	["fragmento_de_la_ciudad_hundida","ventana_hali"],["hueso_veraz","lacre"],
	["hoja_inversa","papel"],["lomo_imposible","lomo_ingreso"],["mapa_del_ultimo_aliento","papel"],
	["pluma_del_final","mano"],["obolo_del_nino","luz"],["sello_de_la_congregacion","eco0"],
	["vestigio_del_augurio","juramento"],["vestigio_mayor_del_augurio","promesas"]]

static func mount(icon:TextureRect,id:String,combat:=false) -> bool:
	icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in ROWS.size():
		if ROWS[i][0]!=id: continue
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/ui/vestigios.gdshader") if i in [19,20] else preload("res://shaders/ui/reliquias.gdshader")
		if id=="fragmento_de_la_ciudad_hundida":
			mat.shader=preload("res://shaders/ui/fragmento_hali.gdshader")
			mat.set_shader_parameter("visitante",preload("res://art/relics/events/hali_visitante.png"))
		elif id=="lomo_imposible":
			mat.shader=preload("res://shaders/ui/lomo_imposible.gdshader")
			mat.set_shader_parameter("vacio",preload("res://art/relics/events/lomo_vacio.png"))
		elif id=="verde_espuela":
			mat.shader=preload("res://shaders/ui/espuela.gdshader")
		mat.set_shader_parameter("pieza",i)
		mat.set_shader_parameter("combate",combat)
		mat.set_shader_parameter("foco",1. if combat else 0.)
		icon.material=mat
		if id=="fragmento_de_la_ciudad_hundida":
			icon.add_child(preload("res://scripts/ui/components/ventana_hali.gd").new())
		elif id=="lomo_imposible":
			icon.add_child(preload("res://scripts/ui/components/lomo_imposible.gd").new())
		elif id=="verde_espuela":
			icon.add_child(preload("res://scripts/ui/components/vigilia.gd").new())
		return true
	return false

static func animate(icon:TextureRect,tween:Tween,combat:=false,sound:=true):
	var mat:=icon.material as ShaderMaterial
	var i:int=mat.get_shader_parameter("pieza")
	var duration:=.79 if combat else (2.12 if i==0 else 1.73)
	if i==7: duration=1.17 if combat else 1.85
	if i==14: duration=1.0 if combat else 2.7
	if i==11: duration=2.85
	if i in [19,20]: duration=1.55 if i==19 else 2.32
	mat.set_shader_parameter("gesto",0.)
	tween.tween_method(func(v:float): mat.set_shader_parameter("gesto",v),0.,1.,duration).set_trans(Tween.TRANS_LINEAR)
	if sound:
		var toma:String="lomo_clausura" if combat and i==14 else ROWS[i][1]
		if i==7 and mat.get_shader_parameter("alivio"): toma="espuela_soltar"
		var cue:=func():
			if icon.is_visible_in_tree(): AudioManager.play("v162/"+toma)
		var delay:=.19 if combat else (.49 if i==0 else .18)
		if i==7: delay=.045 if combat else .135
		if i==14: delay=.16 if combat else .09
		if i in [19,20]: delay=.115
		tween.tween_callback(cue).set_delay(delay)
		if i==0 and not combat: tween.tween_callback(cue).set_delay(1.22)
