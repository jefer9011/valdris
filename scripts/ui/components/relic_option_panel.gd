class_name RelicOptionPanel
extends Control

signal selected

var _relic_data: RelicData
var _select_btn := Button.new()
var _icon_rect := TextureRect.new()
var _light := TextureRect.new()
var _motion: Tween
const Gestures = preload("res://scripts/ui/components/relic_gestures.gd")
var _grabado := false
var _coro: AudioStreamPlayer
var _accent := Color("d3a768")

static func style_button(button:Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font",RitualDesign.heading_font())
	button.add_theme_font_size_override("font_size",23)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var fill := Color("180f0c")
		var edge := Color("89643f")
		if state=="hover" or state=="pressed": fill = Color("541d16")
		if state=="focus":
			fill = Color.TRANSPARENT
			edge = Color("efcd89")
		button.add_theme_stylebox_override(state,RitualDesign.box(fill,edge,2 if state=="focus" else 1,3))
		button.add_theme_color_override("font_"+state+"_color",Color("f1d6ab"))
	button.add_theme_color_override("font_color",Color("dfc49b"))

func inscription(value:String,top:int,h:int,points:int,tint:Color) -> Label:
	var label := Label.new()
	label.position = Vector2(0,top)
	label.size = Vector2(340,h)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font",RitualDesign.heading_font())
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",tint)
	label.text = value
	add_child(label)
	while label.get_minimum_size().y > h and points>16:
		points -= 1
		label.add_theme_font_size_override("font_size",points)
	label.size.y = h
	return label

func setup(relic:RelicData) -> void:
	_relic_data = relic
	size = Vector2(340,630)
	if relic.is_cursed: _accent = Color("dc7866")
	var halo := GradientTexture2D.new()
	halo.width = 256
	halo.height = 256
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5,.5)
	halo.fill_to = Vector2(1,.5)
	halo.gradient = Gradient.new()
	halo.gradient.colors = PackedColorArray([_accent,Color(_accent,0.)])
	_light.texture = halo
	_light.size = Vector2(340,350)
	_light.position.y = -57
	_light.modulate.a = .12
	add_child(_light)
	_icon_rect.texture = relic.icon
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.position = Vector2(60,8)
	_icon_rect.size = Vector2(220,220)
	_icon_rect.pivot_offset = _icon_rect.size/2
	if relic.id == "candelabro_de_hastur":
		var llamas := ShaderMaterial.new()
		llamas.shader = preload("res://shaders/ui/llamas_hastur.gdshader")
		llamas.set_shader_parameter("foco",0.0)
		_icon_rect.material = llamas
		_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	elif relic.id == "moneda_de_ur":
		var reflejo := ShaderMaterial.new()
		reflejo.shader = preload("res://shaders/ui/reflejo_ur.gdshader")
		reflejo.set_shader_parameter("recuerdo",preload("res://art/relics/verde/recuerdo_ur.png"))
		reflejo.set_shader_parameter("foco",0.0)
		_icon_rect.material = reflejo
		_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	elif relic.id == "sigilo_maldito":
		var lacre := ShaderMaterial.new()
		lacre.shader = preload("res://shaders/ui/sigilo.gdshader")
		lacre.set_shader_parameter("foco",0.0)
		_icon_rect.material = lacre
		_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	elif relic.id == "idolo_sangrante":
		var marfil := ShaderMaterial.new()
		marfil.shader = preload("res://shaders/ui/idolo_sangrante.gdshader")
		marfil.set_shader_parameter("foco",0.0)
		_icon_rect.material = marfil
		_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	elif relic.id == "verde_rescoldo":
		var brasa := ShaderMaterial.new()
		brasa.shader = preload("res://shaders/ui/rescoldo.gdshader")
		brasa.set_shader_parameter("foco",0.0)
		_icon_rect.material = brasa
		_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	elif relic.id == "verde_sello":
		var puerta := ShaderMaterial.new()
		puerta.shader = preload("res://shaders/ui/puerta_muda.gdshader")
		puerta.set_shader_parameter("foco",0.0)
		_icon_rect.material = puerta
		_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_coro = AudioStreamPlayer.new()
		_coro.stream = preload("res://audio/v162/cantores.wav")
		_coro.bus = AudioManager.mix162.route("papel")
		add_child(_coro)
		visibility_changed.connect(func():
			if not is_visible_in_tree(): _coro.stop()
		)
	else:
		_grabado = Gestures.mount(_icon_rect,relic.id)
	add_child(_icon_rect)
	var rarity := _rarity_text(relic.rarity).to_upper() + ("  ·  MALDITA" if relic.is_cursed else "")
	inscription(rarity,236,28,17,_accent if relic.is_cursed else _rarity_color(relic.rarity))
	inscription(relic.relic_name,262,68,31,Color("f3dcac"))
	var text := preload("res://scripts/ui/components/inscripcion244.gd").new()
	add_child(text)
	text.write(relic.description)
	var rule:=Control.new()
	rule.mouse_filter=MOUSE_FILTER_IGNORE
	rule.position=Vector2(41,330)
	rule.size=Vector2(258,14)
	add_child(rule)
	preload("res://scripts/ui/ritual/pliego.gd").overlay(rule,"rule","",_accent)
	inscription(relic.flavor_text.trim_prefix('"').trim_suffix('"'),496,68,19,Color("bca389"))
	_select_btn.text = "Recoger"
	if MapRitualDesign.motion_enabled:
		for line in get_children():
			if line is Label:
				line.visible_ratio=0.
				line.create_tween().tween_property(line,"visible_ratio",1.,.43 if line.position.y<400 else .95).set_delay(.15 if line.position.y<400 else .86)
	_select_btn.position = Vector2(49,576)
	_select_btn.size = Vector2(242,48)
	style_button(_select_btn)
	add_child(_select_btn)
	_select_btn.pressed.connect(func():
		_select_btn.text = "Recogida"
		selected.emit()
	)
	_select_btn.focus_entered.connect(_highlight.bind(true))
	_select_btn.focus_exited.connect(_highlight.bind(false))
	mouse_entered.connect(func():
		if not _select_btn.disabled: _select_btn.grab_focus()
	)

func _highlight(active:bool) -> void:
	if _motion: _motion.kill()
	_motion = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	if _icon_rect.material is ShaderMaterial:
		var mat := _icon_rect.material as ShaderMaterial
		_motion.tween_method(func(v:float): mat.set_shader_parameter("foco",v),
			mat.get_shader_parameter("foco"),1.0 if active else 0.0,.24)
		if active and _grabado: Gestures.animate(_icon_rect,_motion)
		if _coro:
			if active:
				mat.set_shader_parameter("gesto",0.)
				_motion.tween_method(func(v:float): mat.set_shader_parameter("gesto",v),
					0.,3.5,3.5).set_trans(Tween.TRANS_LINEAR).set_delay(.12)
				_motion.tween_callback(_cantar).set_delay(.12)
			elif _coro.playing:
				_motion.tween_property(_coro,"volume_db",-58.,.16)
				_motion.tween_callback(_coro.stop).set_delay(.17)
		if active and _relic_data.id == "verde_rescoldo":
			mat.set_shader_parameter("gesto",0.0)
			_motion.tween_method(func(v:float): mat.set_shader_parameter("gesto",v),
				0.0,3.2,3.2).set_trans(Tween.TRANS_LINEAR)
			_motion.tween_callback(_avivar).set_delay(.16)
		if active and _relic_data.id == "moneda_de_ur":
			mat.set_shader_parameter("paso",0.0)
			_motion.tween_method(func(v:float): mat.set_shader_parameter("paso",v),
				0.0,1.0,1.48).set_trans(Tween.TRANS_LINEAR)
		if active and _relic_data.id == "idolo_sangrante":
			mat.set_shader_parameter("gesto",0.0)
			_motion.tween_method(func(v:float): mat.set_shader_parameter("gesto",v),
				0.0,1.0,2.24).set_trans(Tween.TRANS_LINEAR)
		if active and _relic_data.id == "sigilo_maldito":
			_motion.tween_method(func(v:float): mat.set_shader_parameter("gesto",v),
				0.0,1.0,1.18).set_trans(Tween.TRANS_LINEAR)
			_motion.tween_callback(_crujir).set_delay(.41)
	_motion.tween_property(_light,"modulate:a",.35 if active else .12,.24)
	_motion.tween_property(_icon_rect,"scale",Vector2.ONE*(1.06 if active else 1.),.24)
	_motion.tween_property(_icon_rect,"position:y",2. if active else 8.,.24)

func _cantar() -> void:
	if is_visible_in_tree() and _select_btn.has_focus() and not _select_btn.disabled:
		if _coro.playing: _coro.stop()
		_coro.volume_db = -7.
		_coro.play()

func _avivar() -> void:
	if is_visible_in_tree() and _select_btn.has_focus() and not _select_btn.disabled:
		AudioManager.play("v162/rescoldo")

func _crujir() -> void:
	if is_visible_in_tree() and _select_btn.has_focus() and not _select_btn.disabled:
		AudioManager.play("v162/lacre")

func is_selected(relic: RelicData) -> bool:
	return _relic_data == relic

func _rarity_text(rarity: int) -> String:
	match rarity:
		RelicData.Rarity.COMUN:      return "Común"
		RelicData.Rarity.POCO_COMUN: return "Poco Común"
		RelicData.Rarity.RARA:       return "Rara"
		RelicData.Rarity.JEFE:       return "Jefe"
		RelicData.Rarity.TIENDA:     return "Tienda"
	return ""

func _rarity_color(rarity: int) -> Color:
	match rarity:
		RelicData.Rarity.COMUN:      return RitualDesign.MUTED
		RelicData.Rarity.POCO_COMUN: return Color("#9CBB94")
		RelicData.Rarity.RARA:       return Color("#A3BDD1")
		RelicData.Rarity.JEFE:       return Color("#BEA6C7")
		RelicData.Rarity.TIENDA:     return Color(0.70, 0.60, 0.10)
	return Color(0.3, 0.3, 0.3)
