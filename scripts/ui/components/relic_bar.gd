class_name RelicBar
extends VBoxContainer
## Columna de reliquias (parte superior izquierda). Muestra un icono 48×48
## por cada reliquia activa, apiladas verticalmente.
const _ICON_SIZE := Vector2(48, 48)
const _SEPARATION := 6

const Gestures = preload("res://scripts/ui/components/relic_gestures.gd")
var inicio := false
var horizontal_icons:=false
var rack:GridContainer
var _icon_nodes: Dictionary = {}   # relic_id → Panel

func _ready() -> void:
	add_theme_constant_override("separation", _SEPARATION)
	if horizontal_icons:
		rack=GridContainer.new()
		rack.columns=4
		rack.add_theme_constant_override("h_separation",9)
		add_child(rack)
	RelicManager.relic_added.connect(_on_relic_added)
	RelicManager.relic_removed.connect(_on_relic_removed)
	for relic in RelicManager.active_relics:
		_build_icon(relic)

func _on_relic_added(relic: RelicData) -> void:
	_build_icon(relic)

func _on_relic_removed(relic_id: String) -> void:
	if _icon_nodes.has(relic_id):
		var panel:Panel = _icon_nodes[relic_id]
		_icon_nodes.erase(relic_id)
		if relic_id == "sigilo_maldito" and panel.is_visible_in_tree() and panel.get_child(0) is TextureRect:
			TooltipManager.dismiss(panel)
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var icon:TextureRect = panel.get_child(0)
			var rotura := ShaderMaterial.new()
			rotura.shader = preload("res://shaders/ui/sigilo.gdshader")
			rotura.set_shader_parameter("lado_icono",minf(icon.size.x,icon.size.y))
			icon.material = rotura
			for child in panel.get_children():
				if child is ColorRect: child.hide()
			AudioManager.play("v162/lacre")
			var tween := panel.create_tween()
			tween.tween_method(func(v:float): rotura.set_shader_parameter("rotura",v),0.,1.,.76)
			tween.tween_callback(panel.queue_free)
		else:
			panel.queue_free()

func _build_icon(relic: RelicData) -> void:
	var panel := Panel.new()
	panel.custom_minimum_size = _ICON_SIZE
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var circle := ShaderMaterial.new()
	circle.shader = preload("res://shaders/ui/relic_circle.gdshader")

	if relic.icon:
		var tex := TextureRect.new()
		tex.texture = relic.icon
		var animada := Gestures.mount(tex,relic.id,true)
		tex.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(tex)
		if animada and inicio and (not relic.id.begins_with("verde_") or relic.id in ["verde_dedal","verde_lengua"]):
			# La barra nace justo después de conceder los efectos de inicio.
			Gestures.animate(tex,tex.create_tween().set_parallel(true),true,relic.id in ["verde_dedal","lomo_imposible","fragmento_de_la_ciudad_hundida","vestigio_del_augurio","vestigio_mayor_del_augurio"])
		if relic.id == "verde_sello":
			var puerta := ShaderMaterial.new()
			puerta.shader = preload("res://shaders/ui/puerta_muda.gdshader")
			puerta.set_shader_parameter("cierre",1. if sello_cerrado else 0.)
			tex.material = puerta
			if not relic.effect.is_connected("puerta_cerrada",_cerrar_sello):
				relic.effect.connect("puerta_cerrada",_cerrar_sello)
		if relic.id == "verde_rescoldo":
			var brasa := ShaderMaterial.new()
			brasa.shader = preload("res://shaders/ui/rescoldo.gdshader")
			brasa.set_shader_parameter("fuego",0. if rescoldo_apagado else 1.)
			tex.material = brasa
		if relic.id == "idolo_sangrante":
			var plata := ShaderMaterial.new()
			plata.shader = preload("res://shaders/ui/idolo_sangrante.gdshader")
			tex.material = plata
			if not relic.effect.is_connected("latido",_latido):
				relic.effect.connect("latido",_latido)
	else:
		var ph := ColorRect.new()
		ph.material = circle
		ph.color = _rarity_color(relic.rarity)
		ph.set_anchors_preset(Control.PRESET_FULL_RECT)
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(ph)

		var abbr := Label.new()
		abbr.text = relic.relic_name.left(3).to_upper()
		abbr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		abbr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		abbr.set_anchors_preset(Control.PRESET_FULL_RECT)
		abbr.add_theme_font_size_override("font_size", 9)
		abbr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(abbr)

	if relic.is_cursed:
		var dot := ColorRect.new()
		dot.color = Color("bc4936")
		dot.size = Vector2(8, 8)
		dot.position = Vector2(_ICON_SIZE.x - 10, 2)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(dot)

	panel.mouse_entered.connect(_on_hover_enter.bind(panel, relic))
	panel.mouse_exited.connect(_on_hover_exit.bind(panel))

	if rack: rack.add_child(panel)
	else: add_child(panel)
	_icon_nodes[relic.id] = panel

func preparar_espuela(activa:bool, audible:=true) -> void:
	if _icon_nodes.has("verde_espuela"):
		_icon_nodes["verde_espuela"].get_child(0).get_child(0).preparar(activa,audible)

func activar_legado(key:String) -> void:
	var id := "verde_"+key
	if not _icon_nodes.has(id): return
	var icon:TextureRect = _icon_nodes[id].get_child(0)
	if key=="espuela":
		icon.material.set_shader_parameter("alivio",icon.get_child(0).armado)
		preparar_espuela(false)
	if icon.has_meta("gesto"):
		var anterior:Tween = icon.get_meta("gesto")
		if anterior and anterior.is_valid(): anterior.kill()
	var pulso := icon.create_tween().set_parallel(true)
	icon.set_meta("gesto",pulso)
	Gestures.animate(icon,pulso,true)

var sello_cerrado := false

func _cerrar_sello(combate:Node) -> void:
	if sello_cerrado or not combate.is_ancestor_of(self) or not _icon_nodes.has("verde_sello"): return
	sello_cerrado = true
	var icon:TextureRect = _icon_nodes["verde_sello"].get_child(0)
	var puerta := icon.material as ShaderMaterial
	AudioManager.play("v162/aldaba")
	puerta.set_shader_parameter("foco",1.)
	icon.create_tween().tween_method(func(v:float):
		puerta.set_shader_parameter("gesto",v+.36)
		puerta.set_shader_parameter("cierre",v)
	,0.,1.,1.)

var rescoldo_apagado := false

func apagar_rescoldo() -> void:
	if rescoldo_apagado: return
	rescoldo_apagado = true
	if not _icon_nodes.has("verde_rescoldo"): return
	var icon:TextureRect = _icon_nodes["verde_rescoldo"].get_child(0)
	var brasa := icon.material as ShaderMaterial
	AudioManager.play("v162/extinguir")
	var apagar := icon.create_tween().set_trans(Tween.TRANS_SINE)
	var intensidad := func(v:float): brasa.set_shader_parameter("fuego",v)
	apagar.tween_method(intensidad,1.,1.65,.09)
	apagar.tween_method(intensidad,1.65,0.,.56)

var _pulso:Tween

func _latido(combate:Node) -> void:
	if not combate.is_ancestor_of(self) or not _icon_nodes.has("idolo_sangrante"): return
	var icon:TextureRect = _icon_nodes["idolo_sangrante"].get_child(0)
	var plata := icon.material as ShaderMaterial
	if _pulso: _pulso.kill()
	_pulso = icon.create_tween().set_trans(Tween.TRANS_SINE)
	var marcar := func(v:float): plata.set_shader_parameter("pulso",v)
	_pulso.tween_method(marcar,0.,1.,.11)
	_pulso.tween_method(marcar,1.,0.,.36)

# === Hover ===

func _on_hover_enter(panel: Panel, relic: RelicData) -> void:
	var body := relic.description
	var tone := UITokens.CAT_FAITH
	for word in ["Fuerza","Bloqueo","Vulnerable","Cordura","daño"]:
		if body.findn(word)>=0:
			tone = KeywordRegistry.accent_color(word)
			break
	var info := TooltipData.new(relic.relic_name,body,tone,"relic")
	info.lore = relic.flavor_text
	if body.findn("Fuerza")>=0: info.define("Fuerza")
	TooltipManager.request(panel,info)

func _on_hover_exit(panel: Panel) -> void:
	TooltipManager.dismiss(panel)

func _rarity_color(rarity: int) -> Color:
	match rarity:
		RelicData.Rarity.COMUN:       return Color(0.70, 0.68, 0.65)
		RelicData.Rarity.POCO_COMUN:  return Color(0.15, 0.75, 0.30)
		RelicData.Rarity.RARA:        return Color(0.35, 0.55, 1.00)
		RelicData.Rarity.JEFE:        return Color(0.80, 0.10, 0.90)
		RelicData.Rarity.TIENDA:      return Color(0.90, 0.75, 0.15)
	return Color(0.4, 0.4, 0.4)
