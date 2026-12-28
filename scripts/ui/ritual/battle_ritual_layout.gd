class_name BattleRitualLayout
extends Node
var combat: Node
var ui: CombatUI
var hud: Control
var turn_label: Label
var faith: Button
var pause_button: Button
var heading: Label
var hint: Label
var relic_heading: Label
var backdrop: BattleRitualBackdrop

func setup(owner_combat: Node, owner_ui: CombatUI) -> void:
	combat = owner_combat
	ui = owner_ui
	# Antes de que DebugMenuUI instale su contenedor de reserva.
	combat.ready.connect(_skin_developer_tools, CONNECT_ONE_SHOT)
	if not combat.has_meta(&"entrada_escalonada"):
		combat.ready.connect(_build,CONNECT_ONE_SHOT)

static func place(control: Control, rect: Rect2) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position
	control.size = rect.size

static func button_style(button: Button, primary: bool = false) -> void:
	button.theme = RitualDesign.get_theme()
	for style in ["normal","hover","pressed","disabled","focus"]: button.remove_theme_stylebox_override(style)
	for color in ["font_color","font_hover_color","font_pressed_color","font_disabled_color"]: button.remove_theme_color_override(color)
	button.remove_theme_font_size_override("font_size")
	button.theme_type_variation = "RitualPrimary" if primary else "RitualSecondary"
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _build() -> void:
	hud = combat.get_node("DistortedUILayer/DistortedUI")
	hud.theme = RitualDesign.get_theme()
	var plate := Panel.new()
	plate.name = "RitualHeader"
	plate.add_theme_stylebox_override("panel",RitualDesign.box(RitualDesign.INK,RitualDesign.BRONZE))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(plate)
	preload("res://scripts/ui/ritual/firmamento.gd").mount(plate,19.)
	plate.get_node("Firmamento").modulate.a=.36
	hud.move_child(plate,0)
	heading = RitualDesign.label("Valdris",32,RitualDesign.IVORY,true)
	hud.add_child(heading)
	turn_label = RitualDesign.label("TURNO 01",15,RitualDesign.GOLD)
	hud.add_child(turn_label)
	if RunState.letania:
		faith = Button.new()
		button_style(faith)
		faith.add_theme_font_size_override("font_size",17)
		faith.tooltip_text = "F prepara o cancela −1 energía para la próxima carta de coste positivo. Plegaria Menor recarga una vez al alcanzar 50 de cordura."
		faith.pressed.connect(combat.toggle_letania)
		hud.add_child(faith)
	for button in [ui.deck_viewer_button,ui.codex_button,ui.toggle_log_btn,ui.turn_button]: button_style(button,button==ui.turn_button)
	ui.toggle_log_btn.text = "REGISTRO"
	pause_button = Button.new()
	pause_button.name = "BattlePauseButton"
	pause_button.text = "PAUSA · ESC"
	button_style(pause_button)
	pause_button.pressed.connect(combat._show_pause_menu)
	hud.add_child(pause_button)
	ui.status_label.add_theme_font_size_override("font_size",21)
	ui.status_label.add_theme_color_override("font_color",RitualDesign.IVORY)
	ui.status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for panel in [ui.energy_container,ui.draw_pile_container,ui.discard_pile_container]:
		panel.add_theme_stylebox_override("panel",RitualDesign.box(RitualDesign.STONE,RitualDesign.BRONZE))
	for label in [ui.energy_label,ui.draw_count_label,ui.discard_count_label]:
		label.add_theme_font_size_override("font_size",19)
		label.add_theme_color_override("font_color",RitualDesign.IVORY)
	hint = RitualDesign.label("Arrastra una carta para jugar · Clic derecho para inspeccionar",14,RitualDesign.MUTED)
	hud.add_child(hint)
	relic_heading = RitualDesign.label("RELIQUIAS",13,RitualDesign.MUTED)
	hud.add_child(relic_heading)
	backdrop = BattleRitualBackdrop.new()
	combat.get_node("Background").add_child(backdrop)
	_skin_log()
	_skin_detail()
	_skin_player()
	_skin_results()
	if faith and combat.has_meta(&"entrada_escalonada"):
		await get_tree().process_frame
		if not is_inside_tree(): return
	if not faith:
		var rayo=preload("res://scripts/ui/ritual/pulso.gd").montar(ui.energy_container,"energia",31.)
		rayo.position=Vector2(13,19)
	if faith:
		await _folio()
		if not is_inside_tree(): return
	combat.sanity_manager.sanity_changed.connect(func(value): hint.visible = not faith and value >= 50)
	get_viewport().size_changed.connect(reflow)
	reflow()

func _skin_log() -> void:
	ui.log_panel.theme = RitualDesign.get_theme()
	ui.log_panel.add_theme_stylebox_override("panel",RitualDesign.panel_style())
	ui.log_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	button_style(ui.clear_log_btn)
	ui.clear_log_btn.text = "LIMPIAR"
	ui.clear_log_btn.custom_minimum_size.y = 44
	var title: Label = ui.log_panel.get_node("VBox/Header/Title")
	title.add_theme_font_size_override("font_size",17)
	title.add_theme_color_override("font_color",RitualDesign.GOLD)
	var close := Button.new()
	close.text = "CERRAR"
	button_style(close)
	close.pressed.connect(ui.toggle_log)
	ui.log_panel.get_node("VBox/Header").add_child(close)
	var box: VBoxContainer = ui.log_panel.get_node("VBox")
	box.offset_left = 18
	box.offset_right = -18
	box.offset_top = 18
	box.offset_bottom = -18
	box.add_theme_constant_override("separation",12)
	combat.get_node("LogLayer").layer = 60

func _skin_detail() -> void:
	ui.detail_overlay.theme = RitualDesign.get_theme()
	ui.detail_overlay.color = Color(.025,.035,.03,.98)

func _skin_player() -> void:
	var player: PlayerVisual = combat.player_visual
	player.theme = RitualDesign.get_theme()
	player.panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	player.panel.custom_minimum_size = Vector2(280,212)
	player.get_node("VBox").add_theme_constant_override("separation",10)
	var name_plate: Label = player.panel.get_node("Label")
	name_plate.text = "CLEA"
	name_plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	name_plate.offset_top = -58
	name_plate.offset_bottom = -32
	name_plate.add_theme_color_override("font_color", RitualDesign.GOLD)
	name_plate.add_theme_font_size_override("font_size",16)
	player.health_bar_ui.apply_ritual_style()
	player.sanity_bar_ui.custom_minimum_size.y = 52
	player.passive_icon.add_theme_stylebox_override("panel",RitualDesign.box(RitualDesign.INK,RitualDesign.BRONZE))
	var shape: CollisionShape2D = player.detection_area.get_node("CollisionShape2D")
	shape.shape = shape.shape.duplicate()
	shape.shape.size = Vector2(280,380)
	player.detection_area.position = Vector2(140,190)

func reflow() -> void:
	if not is_instance_valid(hud): return
	var view := get_viewport().get_visible_rect().size
	place(hud.get_node("RitualHeader"),Rect2(24,24,view.x-48,84))
	place(heading,Rect2(48,38,240,50))
	place(turn_label,Rect2(280,48,150,30))
	if faith: place(faith,Rect2(418,42,430,48))
	var buttons := [ui.codex_button,ui.toggle_log_btn,ui.deck_viewer_button,pause_button]
	for i in buttons.size(): place(buttons[i],Rect2(view.x-608+i*140,42,128,48))
	place(ui.status_label,Rect2(420,120,540,48) if combat.witness or combat.captain or combat.dancer or combat.ring else Rect2(430,120,view.x-480,48))
	place(combat.get_node("Background"),Rect2(Vector2.ZERO,view))
	place(backdrop,Rect2(Vector2.ZERO,view))
	place(combat.player_visual,Rect2(124,177,280,405))
	combat.player_visual.scale = Vector2.ONE
	place(combat.get_node("EnemyContainer"),Rect2(430,180,view.x-500,420))
	combat._layout_enemies()
	place(ui.energy_container,Rect2(48,view.y-290,270,70))
	place(ui.draw_pile_container,Rect2(48,view.y-196,270,60))
	place(ui.discard_pile_container,Rect2(view.x-290,view.y-196,242,60))
	place(ui.turn_button,Rect2(view.x-290,view.y-290,242,70))
	place(hint,Rect2(420,view.y-450,view.x-760,24))
	place(relic_heading,Rect2(60,590,270,24))
	ui.hand_container.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ui.hand_container.anchor_left = .5
	ui.hand_container.anchor_right = .5
	ui.hand_container.offset_left = 50
	ui.hand_container.offset_right = 50
	ui.hand_container.offset_top = -36
	ui.hand_container.offset_bottom = -36
	var hand := ui.hand_container as HandManager
	hand.vertical_offset = -385
	hand.max_hand_width = minf(1200,view.x-720)
	hand.max_card_spacing = 215
	hand.max_rotation_deg = 2.0
	hand.arc_curvature = 12
	hand.reorganize_hand(false)
	place(ui.log_panel,Rect2(view.x-650,128,590,440))
	refresh_turn()
	place(combat.debug_menu.toggle_btn,Rect2(view.x-188,view.y-100,140,40))
	place(combat.debug_menu.panel,Rect2(view.x-510,130,460,780))

	if faith: _arrange(view)

func _caption(copy:String, font_size:int, color:Color, frame:Rect2, fill:Color, edge:Color) -> Label:
	var label := RitualDesign.label(copy,font_size,color,true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_stylebox_override("normal",RitualDesign.box(fill,edge,1,4))
	hud.add_child(label)
	place(label,frame)
	return label

const Metal=preload("res://scripts/ui/ritual/metal.gd")
var reading
var floating:Node2D
var omen:Label
var shade:ColorRect
var gold_line:Label
var counters:Label
var conviction_help:=""
var chain_help:=""
var enemy_round:=false

var _shown_enemy:=false
var _handoff:Tween

func refresh_turn():
	if not is_instance_valid(turn_label):return
	if not faith:
		turn_label.text="TURNO %02d"%combat.turn_count
		return
	if enemy_round!=_shown_enemy:
		_shown_enemy=enemy_round
		if _handoff and _handoff.is_valid():_handoff.kill()
		turn_label.modulate.a=1.
		if MapRitualDesign.motion_enabled and preload("res://scripts/map/verde.gd").green():
			_handoff=turn_label.create_tween()
			_handoff.tween_property(turn_label,"modulate:a",1.,.38).from(.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	turn_label.text="✦   %s   ·   %d   ✦"%["Rival" if enemy_round else "Tu turno",combat.turn_count]
	turn_label.add_theme_color_override("font_color",Color("ffac92") if enemy_round else Metal.IVORY)

var ember:ColorRect
var spent:Label
var tint_tween:Tween
var level:=1.0
func _omen() -> String:
	if combat.coro52:
		var memoria=String(RunState.run_metrics.get("cisterna57",""))
		return memoria if memoria!="" else "Pasaste de largo ante la cisterna."
	var names:={}
	for room in ["P","A"]:
		for choice in preload("res://scripts/map/verde.gd").choices(room):names[choice[4]]=choice[0]
	var result := "Sin presagio"
	for event in RunState.run_metrics.get("events",[]):
		if event.get("kind")=="green_choice":
			result=names.get(event.get("choice"),result)
	return result

func _folio() -> void:
	var viewport:=hud.get_viewport()
	if viewport.msaa_2d==Viewport.MSAA_DISABLED and DisplayServer.get_name()!="headless":
		viewport.msaa_2d=Viewport.MSAA_4X
		hud.tree_exiting.connect(func():viewport.msaa_2d=Viewport.MSAA_DISABLED, CONNECT_ONE_SHOT)
	var bronze := Color("906839")
	var ivory := Color("ffe4ab")
	var night := Color("130e10ed")
	heading.text="✧  Anillo I"
	heading.add_theme_font_size_override("font_size",23)
	heading.add_theme_color_override("font_color",ivory)
	var band:=RitualDesign.reading_panel(Metal.GOLD,0)
	band.bg_color=Color("0e0b15ae")
	band.set_border_width_all(0)
	band.border_width_bottom=1
	band.set_corner_radius_all(0)
	hud.get_node("RitualHeader").add_theme_stylebox_override("panel",band)
	var mind:=combat.player_visual.sanity_bar_ui as SanityBarUI
	mind.reparent(hud,false)
	mind.custom_minimum_size=Vector2(292,55)
	place(mind,Rect2(274,3,292,55))
	mind.background.hide()
	mind.sanity_label.hide()
	preload("res://scripts/ui/ritual/astro41.gd").mount(mind,"sanity",combat)
	omen=_caption("☽   Augurio",18,Color("dfc4fd"),Rect2(568,10,156,40),Color.TRANSPARENT,Color.TRANSPARENT)
	gold_line=_caption("",19,ivory,Rect2(162,10,104,40),Color.TRANSPARENT,Color.TRANSPARENT)
	var bolsa=preload("res://scripts/ui/ritual/pulso.gd").fila(gold_line,["oro"])
	bolsa.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
	counters=_caption("",19,ivory,Rect2(1096,10,308,40),Color.TRANSPARENT,Color.TRANSPARENT)
	spent=_caption("",16,Color("e4d3ff"),Rect2(0,0,78,56),Color("24162ce0"),Color("9874a7"))
	ui.toggle_log_btn.text="Registro"
	ui.deck_viewer_button.text="Mazo"
	ui.codex_button.text="Códice"
	pause_button.text="Pausa"
	pause_button.tooltip_text="Pausa · Esc"
	for btn in [ui.turn_button,faith,pause_button,ui.deck_viewer_button,ui.codex_button,ui.toggle_log_btn]:
		Metal.button(btn,btn==ui.turn_button)
		if btn!=ui.turn_button and btn!=faith:
			preload("res://scripts/ui/ritual/journal.gd").link(btn)
			btn.add_theme_font_override("font",ThemeDB.fallback_font)
			btn.add_theme_font_size_override("font_size",19)
			btn.add_theme_stylebox_override("hover",RitualDesign.reading_panel(Metal.GOLD,0))
	# Dejar componer el encabezado antes de construir las tres pilas.
	if combat.entrada_compleja():
		await get_tree().process_frame
		if not is_inside_tree(): return
	shade=ColorRect.new()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.material=ShaderMaterial.new()
	shade.material.shader=preload("res://scripts/ui/ritual/atril.gdshader")
	hud.add_child(shade)
	hud.move_child(shade,0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for node in [ui.energy_container,ui.draw_pile_container,ui.discard_pile_container]:
		var style:=RitualDesign.box(Color("2a1912f0"),bronze,2,0)
		if node==ui.energy_container:
			style.set_corner_radius_all(70)
			style.bg_color=Color("102932f0")
			style.border_color=ivory
			style.shadow_color=Color("d59a4744")
			style.shadow_size=10
		node.add_theme_stylebox_override("panel",style)
	for label in [ui.energy_label,ui.draw_count_label,ui.discard_count_label]:
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.add_theme_font_override("font",RitualDesign.heading_font())
		label.add_theme_font_size_override("font_size",20 if label==ui.energy_label else 17)
	ui.energy_label.offset_top=34
	var player:PlayerVisual=combat.player_visual
	player.panel.custom_minimum_size.y=364
	player.clea.position=Vector2(140,317)
	player.clea.scale=Vector2.ONE*1.78
	player.detection_area.position=Vector2(140,113)
	player.detection_area.get_node("CollisionShape2D").shape.size=Vector2(346,454)
	var name_plate:Label=player.panel.get_node("Label")
	name_plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	name_plate.offset_top=-27
	name_plate.offset_bottom=8
	name_plate.text="Clea"
	name_plate.add_theme_font_override("font",RitualDesign.heading_font())
	name_plate.add_theme_font_size_override("font_size",22)
	name_plate.add_theme_stylebox_override("normal",RitualDesign.box(Color("100c10d8"),Color.TRANSPARENT,0,0))
	player.health_bar_ui.health_bar.color=Color("9e3028")
	var astro=preload("res://scripts/ui/ritual/astro41.gd")
	astro.mount(ui.energy_container,"energy")
	ui.energy_container.move_child(ui.energy_container.get_node("Astro41"),0)
	counters.self_modulate.a=0
	astro.mount(counters,"counters",combat)
	astro.mount(faith,"faith",combat)
	astro.mount(ui.turn_button,"turn")
	player.passive_icon.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	astro.mount(player.passive_icon,"passive")
	player.passive_label.hide()
	if player._passive_name:player._passive_name.hide()
	floating=preload("res://scripts/ui/ritual/foothold.gd").new()
	hud.add_child(floating)
	floating.setup(combat,name_plate)
	# En la entrada escalonada el HUD se construye un fotograma antes que los actores.
	if not combat.has_meta(&"entrada_escalonada"):
		bind_encounter.call_deferred()
	for pile in [ui.draw_pile_container,ui.discard_pile_container,spent]:
		var tab:="AGOTADAS" if pile==spent else ("MAZO" if pile==ui.draw_pile_container else "DESCARTE")
		var open:=Button.new()
		open.flat=true
		open.focus_mode=Control.FOCUS_ALL
		open.tooltip_text="Inspeccionar · "+tab.capitalize()
		open.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		open.pressed.connect(_show_pile.bind(tab))
		pile.add_child(open)
		open.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		open.offset_bottom=27
		var count:Label=spent if pile==spent else (ui.draw_count_label if pile==ui.draw_pile_container else ui.discard_count_label)
		count.self_modulate.a=0
		count.add_theme_font_override("font",RitualDesign.heading_font())
		count.add_theme_font_size_override("font_size",23)
		count.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
		count.add_theme_color_override("font_color",Color("e3c6ff") if pile==spent else (Color("afeaff") if tab=="DESCARTE" else Metal.IVORY))
		count.add_theme_constant_override("outline_size",6)
		count.add_theme_color_override("font_outline_color",Color("100b11"))
		count.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var caption:=RitualDesign.label("Robo" if tab=="MAZO" else tab.capitalize(),19,Metal.IVORY,true)
		caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		pile.add_child(caption)
		place(caption,Rect2(-22,91,110,27))
		pile.add_theme_stylebox_override("normal" if pile==spent else "panel",StyleBoxEmpty.new())
		for i in range(2,-1,-1):
			var back:=preload("res://scripts/ui/ritual/folio_motion.gd").new()
			back.violet=pile==spent
			back.cool=pile==ui.discard_pile_container
			back.live=i==0
			back.stack_count=count
			back.size=Vector2(65,88)
			pile.add_child(back)
			back.show_behind_parent=true
			back.position=Vector2(-i*3,-i*3)
			back.rotation=deg_to_rad(-i if pile==ui.draw_pile_container else i)
	ember=ColorRect.new()
	ember.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(ember)
	hud.move_child(ember,0)
	ember.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mist:=ShaderMaterial.new()
	mist.shader=preload("res://scripts/ui/ritual/margen.gdshader")
	ember.material=mist
	combat.sanity_manager.sanity_changed.connect(_tone)
	_tone(combat.sanity_manager.current_sanity)

func _show_pile(tab:String):
	if not combat._help_available():return
	combat._on_deck_viewer_button_pressed()
	if tab!="MAZO": combat.deck_viewer._on_tab_pressed(tab)

func _tone(value:int) -> void:
	if tint_tween and tint_tween.is_valid(): tint_tween.kill()
	tint_tween=ember.create_tween()
	tint_tween.tween_method(_paint_edge,level,float(value)/100.0,0.7)

func _paint_edge(amount:float) -> void:
	level=amount
	ember.material.set_shader_parameter("sanity",amount)

func _arrange(view:Vector2) -> void:
	var margin:=preload("res://scripts/ui/ritual/escenario.gd").margin(view)
	place(backdrop,Rect2(0,margin,view.x,1080))
	shade.material.set_shader_parameter("ground",(638.0+margin)/view.y)
	place(hud.get_node("RitualHeader"),Rect2(0,0,view.x,62))
	place(heading,Rect2(29,9,192,42))
	place(turn_label,Rect2(view.x*.5-133,10,266,42))
	turn_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if counters:
		place(counters,Rect2(view.x*.5+143,10,304,40))
	turn_label.add_theme_font_size_override("font_size",21)
	turn_label.add_theme_font_override("font",RitualDesign.heading_font())
	turn_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var buttons := [ui.toggle_log_btn,ui.deck_viewer_button,ui.codex_button,pause_button]
	turn_label.add_theme_stylebox_override("normal",RitualDesign.reading_panel(Metal.GOLD,0))
	for i in buttons.size():
		var btn:Button=buttons[i]
		btn.icon=[preload("res://art/ui/map/legend.svg"),preload("res://art/ui/map/deck.svg"),preload("res://art/ui/map/codex.svg"),preload("res://art/ui/map/menu.svg")][i]
		btn.add_theme_constant_override("icon_max_width",23)
		btn.add_theme_font_size_override("font_size",19)
		place(btn,Rect2(view.x-510+i*126,10,122,Metal.HEIGHT))
	place(ui.status_label,Rect2(view.x/2-283,72,566,46))
	ui.status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui.status_label.add_theme_font_size_override("font_size",22)
	ui.status_label.add_theme_font_override("font",RitualDesign.heading_font())
	ui.status_label.add_theme_color_override("font_color",Metal.IVORY)
	var ribbon:=RitualDesign.box(Color("120e10ed"),Metal.LINE,1,6)
	ribbon.border_width_left=0
	ribbon.border_width_right=0
	ui.status_label.add_theme_stylebox_override("normal",ribbon)
	ui.status_label.add_theme_constant_override("outline_size",5)
	ui.status_label.add_theme_color_override("font_outline_color",Color("110c0bf5"))
	place(combat.player_visual,Rect2(223,321+margin,280,451))
	place(faith,Rect2(149,view.y-119,194,67))
	place(ui.energy_container,Rect2(191,view.y-244,110,110))
	place(ui.draw_pile_container,Rect2(55,view.y-151,66,86))
	place(ui.discard_pile_container,Rect2(view.x-125,view.y-151,66,86))
	place(spent,Rect2(view.x-240,view.y-151,66,86))
	place(ui.turn_button,Rect2(view.x-287,view.y-252,241,55))
	var hand:=ui.hand_container as HandManager
	hand.scale=Vector2.ONE*(.76+margin*.0012)
	hand.offset_left=0
	hand.offset_right=0
	hand.max_hand_width=1460
	hand.max_card_spacing=266
	hand.max_rotation_deg=1.6
	hand.arc_curvature=12
	hand.reorganize_hand(false)
	place(combat.debug_menu.toggle_btn,Rect2(view.x-117,view.y-44,82,35))


func _skin_results() -> void:
	var result: CombatResultsUI = combat.results_ui
	result.theme = RitualDesign.get_theme()
	result.color = Color(.025,.035,.03,.97)
	result.results_panel.add_theme_stylebox_override("panel",RitualDesign.panel_style())
	result.title_label.add_theme_font_override("font",RitualDesign.heading_font())
	result.title_label.add_theme_font_size_override("font_size",36)
	result.title_label.add_theme_color_override("font_color",RitualDesign.GOLD)
	result.message_label.add_theme_font_size_override("font_size",20)
	for button in [result.continue_btn,result.skip_btn,result.restart_btn]: button_style(button,button == result.continue_btn)

func _skin_developer_tools() -> void:
	var debug: DebugMenuUI = combat.debug_menu
	var inset: MarginContainer = debug.panel.get_node("Margin")
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 200
	debug.panel.add_child(scroll)
	inset.reparent(scroll,false)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# El contenedor debe existir antes de _ajustar_panel. El tema de los
	# botones espera a que se dibuje el primer fotograma bajo el velo.
	if combat.entrada_compleja():
		await get_tree().process_frame
		if not is_inside_tree(): return
		await get_tree().process_frame
		if not is_inside_tree(): return
	debug.panel.theme = RitualDesign.get_theme()
	debug.panel.add_theme_stylebox_override("panel",RitualDesign.panel_style())
	button_style(debug.toggle_btn)
	debug.toggle_btn.add_theme_font_size_override("font_size",12)
	for button in debug.panel.find_children("*","Button",true,false):
		button_style(button)
		button.add_theme_font_size_override("font_size",13)

func bind_encounter() -> void:
	if is_instance_valid(reading): return
	var mind:Control = combat.player_visual.sanity_bar_ui
	reading=preload("res://scripts/ui/ritual/lectura.gd").new()
	hud.add_child(reading)
	reading.setup(combat)
	if not reading.chips.is_empty() and is_instance_valid(combat.enemy):
		combat.enemy.use_intent_medallion()
	var cisterna=combat.coro52 and RunState.run_metrics.get("cisterna57","")!=""
	reading.explain(omen,"La cisterna del teatro" if cisterna else "Último augurio",_omen)
	reading.explain(mind,"Cordura",func():return "%d / %d\n"%[combat.sanity_manager.current_sanity,combat.sanity_manager.max_sanity]+Glosario.sanity_current(combat.sanity_manager.current_sanity))
	faith.tooltip_text=""
	reading.explain(faith,"Convicción",func():return conviction_help)
	reading.explain(counters,"Luz y Heridas",func():return "✦   Luz  %d/3   ·   Juicio la consume.\n◆   Heridas  %d/6   ·   Diezmo las consume.\n%s"%[combat.bv.luz,combat.bv.dolor,chain_help])
	reading.explain(ui.energy_container,"Energía",func():return "Cada arco representa 1 de Energía. Jugar cartas consume Energía. Se recupera al inicio de cada turno propio.")
	reading.explain(gold_line,"Oro",func():return "Monedas disponibles para la botica y los augurios.")
	hint.hide()
	relic_heading.hide()
	# La sombra hereda la pintura del encuentro anterior. La entrada diferida
	# puede llegar aquí después de montar el fondo y su iluminación carmesí.
	if combat.get("walker"): return
	if not (combat.witness or combat.captain or combat.dancer or combat.harvest or combat.interpreter or (combat.ring and (combat.ring.pack or combat.ring.has_method("penitente") or combat.ring.has_method("siega") or combat.ring.has_method("hilvan") or combat.ring.has_method("glass_play")))):
		var light:=preload("res://scripts/ui/ritual/claroscuro.gd").new()
		light.battle=combat
		backdrop.add_child(light)
		var vigil:=preload("res://scripts/ui/ritual/vigilia.gd").new()
		vigil.battle=combat
		backdrop.add_child(vigil)
