extends RefCounted
const FLOOR_Y=638.0
static func chapel(bg:TextureRect):
	bg.stretch_mode=TextureRect.STRETCH_SCALE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/ui/ritual/pavimento.gdshader")
	bg.material=mat

static func shadow(canvas:Node2D,foot:Vector2,span:float,opacity:float=1.0):
	if opacity<.01:return
	canvas.draw_set_transform(foot,0,Vector2(1,.108))
	for i in 8:
		canvas.draw_circle(Vector2.ZERO,span*(1.0-.091*i),Color(.042,.018,.025,opacity*(.045+.024*i)))
	canvas.draw_set_transform(Vector2.ZERO)

static func margin(view:Vector2)->float:
	return clampf((view.y-1080.)*.5,0.,60.)

static func floor_y(actor:CanvasItem)->float:
	return FLOOR_Y+margin(actor.get_viewport_rect().size)

## Cargar solo la pintura del encuentro. La ambientación no interviene en los turnos.
const SOCKETS := {
	"palido":Vector3(.537,.232,.32),
	"jauria":Vector3(.506,.274,.216),
	"capitan":Vector3(.512,.191,.218),
	"bailarin":Vector3(.465,.246,.34),
	"interprete":Vector3(.402,.19,.17)
}
static func mount(battle, place:String, abyss:TextureRect=null, reaccionar:=true) -> void:
	if SOCKETS.has(place):
		battle.madness_eye.stage_socket=SOCKETS[place]
	var parent:Control=battle.combat_ui.ritual_layout.backdrop
	var canvas:=TextureRect.new()
	canvas.name="Pintura_"+place
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if place=="palido":
		# La entrada escalonada puede haber añadido ya Vigilia y el polvo.
		parent.move_child(canvas,0)
		canvas.texture=preload("res://art/testigo/capilla.png")
		chapel(canvas)
		canvas.modulate=Color(.76,.77,.82)
		return
	canvas.texture=load("res://art/escenarios/"+place+".png")
	var dye:=ShaderMaterial.new()
	dye.shader=preload("res://scripts/ui/ritual/memoria.gdshader")
	dye.set_shader_parameter("room",["jauria","capitan","bailarin","interprete","testigo"].find(place))
	canvas.material=dye
	if abyss:
		# Conserva el ojo de cordura baja solo en el techo de la sala.
		parent.add_child(abyss)
		abyss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		abyss.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		abyss.mouse_filter=Control.MOUSE_FILTER_IGNORE
		abyss.texture=preload("res://art/testigo/abismo.png")
		abyss.modulate.a=0.
		var veil:=ShaderMaterial.new()
		veil.shader=dye.shader
		veil.set_shader_parameter("room",5)
		abyss.material=veil
	if reaccionar:
		air(battle,place,canvas,dye)
	else:
		# En escenarios prestados se mueve la pintura sin buscar al actor original.
		canvas.create_tween().tween_method(func(t: float): dye.set_shader_parameter("pulse",Vector3(t,0,0)),0.,86400.,86400.)

static func air(battle,place:String,canvas:TextureRect,dye:ShaderMaterial) -> void:
	var air_layer:=preload("res://scripts/ui/ritual/ecos.gd").new()
	air_layer.battle=battle
	air_layer.place=place
	air_layer.paint=dye
	canvas.add_child(air_layer)

# Cuatro columnas por atlas. Los pivotes y las trayectorias usan las medidas V162.
static func source(sheet:Texture2D,area:Rect2)->Rect2:
	var density:=sheet.get_width()/(4.0*area.size.x)
	return Rect2(area.position*density,area.size*density)
