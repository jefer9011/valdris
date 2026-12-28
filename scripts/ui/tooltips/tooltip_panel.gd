extends PanelContainer
const Laton=preload("res://scripts/ui/laton_carta.gd")
const T = preload("res://scripts/ui/theme/ui_tokens.gd")

func configure(data:TooltipData, en_columna := false) -> void:
	var box:StyleBoxFlat = get_theme_stylebox("panel").duplicate()
	box.bg_color = T.BG_TOOLTIP
	box.border_color = T.BORDER_SUBTLE
	box.set_border_width_all(T.BORDER_WIDTH)
	box.set_corner_radius_all(T.CORNER_RADIUS)
	box.shadow_size = 10
	box.shadow_offset = Vector2(0,5)
	box.shadow_color = T.SHADOW_TOOLTIP
	add_theme_stylebox_override("panel",box)
	%HBox.add_theme_constant_override("separation",0)
	var bar:StyleBoxFlat = %AccentBar.get_theme_stylebox("panel").duplicate()
	bar.bg_color = data.accent
	bar.set_border_width_all(0)
	bar.set_corner_radius_all(0)
	bar.corner_radius_top_left = T.CORNER_RADIUS
	bar.corner_radius_bottom_left = T.CORNER_RADIUS
	%AccentBar.add_theme_stylebox_override("panel",bar)
	%AccentBar.custom_minimum_size.x = T.ACCENT_BAR_WIDTH
	%AccentBar.size_flags_vertical = SIZE_EXPAND_FILL
	for side in ["left","right","top","bottom"]:
		%ContentMargin.add_theme_constant_override("margin_"+side,T.PAD_X if side in ["left","right"] else T.PAD_Y)
	%Body.add_theme_constant_override("separation",T.LINE_GAP)
	var relic := data.kind=="relic"
	var limit := T.MAX_WIDTH_RELIC if relic else (280 if data.kind in ["card","keyword"] else T.MAX_WIDTH_COMPACT)
	if en_columna:
		if data.kind=="card": limit=338
		if data.lado_acolito > 0: limit=216
		if data.sabueso >= 0: limit=374
		box.draw_center = false
		box.shadow_size = 0
		box.border_color = Color.TRANSPARENT
		%AccentBar.hide()
		if not data.title.is_empty():
			var fila:=HBoxContainer.new()
			fila.add_theme_constant_override("separation",8)
			%Body.add_child(fila)
			%Body.move_child(fila,0)
			var icono:=Control.new()
			icono.custom_minimum_size=Vector2(26,26)
			if data.insignia.is_empty():
				icono.draw.connect(Laton.glifo.bind(icono,data.title,data.accent))
			else:
				var simbolo = preload("res://scripts/ui/ritual/insignia.gd")
				icono.draw.connect(simbolo.symbol.bind(icono, Vector2(13,13), data.insignia, data.accent, .68))
			fila.add_child(icono)
			var encabezado:Label=%HeaderLabel
			encabezado.reparent(fila)
			encabezado.owner=self
			encabezado.unique_name_in_owner=true
			encabezado.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			encabezado.size_flags_horizontal=SIZE_EXPAND_FILL
			encabezado.custom_minimum_size.x=limit-2*(T.PAD_X+T.BORDER_WIDTH)-34
		custom_minimum_size.x=limit
	limit -= T.ACCENT_BAR_WIDTH + 2*(T.PAD_X+T.BORDER_WIDTH)
	var ink := T.CAT_FAITH if relic else data.accent
	_label(%HeaderLabel,data.title if relic else data.title.to_upper(),ink,T.FONT_SIZE_RELIC_TITLE if relic else (15 if en_columna else T.FONT_SIZE_HEADER),limit-34 if en_columna else limit,relic or en_columna)
	_rich(%PrimaryText,data.primary,limit,T.TEXT_PRIMARY)
	%Divider.visible = data.secondary!="" or data.lore!=""
	%Divider.custom_minimum_size.y = 1
	%Divider.color = T.DIVIDER
	_label(%SecondaryHeader,data.secondary_header,T.TEXT_MUTED,T.FONT_SIZE_HEADER,limit)
	_rich(%SecondaryText,data.secondary,limit,T.TEXT_SECONDARY)
	_label(%LoreText,data.lore.get_slice("\n",0),T.TEXT_MUTED,T.FONT_SIZE_META,limit,true,true)
	for child in find_children("*","Control",true,false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reset_size()

func _label(node:Label, value:String, ink:Color, point:int, limit:int, serif:=false, italic:=false):
	node.visible = value!=""
	if not node.visible: return
	if serif:
		var face := SystemFont.new()
		face.font_names = PackedStringArray(["Iowan Old Style","Palatino","Georgia","Liberation Serif"])
		face.font_italic = italic
		node.add_theme_font_override("font",face)
	node.add_theme_font_size_override("font_size",point)
	node.add_theme_color_override("font_color",ink)
	node.text = value
	if node.get_theme_font("font").get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x > limit:
		node.custom_minimum_size.x = limit
		if italic: node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else: node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _rich(node:RichTextLabel,value:String,limit:int,ink:Color):
	node.visible = value!=""
	if not node.visible: return
	node.bbcode_enabled = true
	node.fit_content = true
	node.scroll_active = false
	node.add_theme_color_override("default_color",ink)
	node.add_theme_font_size_override("normal_font_size",T.FONT_SIZE_BODY)
	node.autowrap_mode = TextServer.AUTOWRAP_OFF
	node.custom_minimum_size.x = 0
	node.text = KeywordRegistry.rich(value)
	var font := node.get_theme_font("normal_font")
	var natural := 0.0
	for line in node.get_parsed_text().split("\n"):
		natural = maxf(natural,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,T.FONT_SIZE_BODY).x+4)
	node.custom_minimum_size.x = minf(natural,limit)
	node.size.x = node.custom_minimum_size.x
	if natural > limit: node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.reset_size()
