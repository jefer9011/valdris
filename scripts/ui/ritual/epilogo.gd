extends RefCounted
## Última página del diario. Solo lee los eventos ya registrados en esta expedición.
const Book=preload("res://scripts/ui/ritual/journal.gd")
const Metal=preload("res://scripts/ui/ritual/metal.gd")
const Vows=preload("res://scripts/combat/votos.gd")

static func totals()->Dictionary:
	var counts:={}
	var wins:=0
	var turns:=0
	var plays:=0
	for event in RunState.run_metrics.get("events",[]):
		match event.kind:
			"combat_won","combat_lost":
				turns+=int(event.get("turns",0))
				if event.kind=="combat_won":wins+=1
			"card_played":
				plays+=1
				var key:=str(event.get("base","")).trim_prefix("bv_")
				if key in Vows.KEYS:counts[key]=counts.get(key,0)+1
	var order:=counts.keys()
	order.sort_custom(func(a,b):return counts[a]>counts[b])
	var favorites:=PackedStringArray()
	for key in order.slice(0,3):
		favorites.append("%s  × %d"%[Vows.card(Vows.KEYS.find(key)).card_name,counts[key]])
	return {"wins":wins,"turns":turns,"plays":plays,"favorites":"       ·       ".join(favorites)}

static func style(label:Label,points:int,ink:Color):
	label.add_theme_font_override("font",RitualDesign.heading_font())
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",ink)

static func present(ui,won:bool):
	var panel:PanelContainer=ui.results_panel
	var page:VBoxContainer=panel.get_node("Margin/VBox")
	var accent:=Color("edc17e") if won else Color("e49382")
	var paper:=Color("f6e4c5")
	var data:=totals()
	ui.color=Color("09060af0")
	Book.frame(panel,22)
	panel.custom_minimum_size.x=1330
	page.add_theme_constant_override("separation",14)
	var kicker:Label=page.get_node("Kicker")
	kicker.text="✧     A N I L L O   V E R D E      /      "+("V I C T O R I A" if won else "D E R R O T A")+"     ✧"
	style(kicker,20,accent)
	var view:=TextureRect.new()
	view.name="Lindes"
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	view.texture=load("res://art/trigo/campo.png" if won else "res://art/trigo/abismo.png")
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.custom_minimum_size.y=230
	view.clip_contents=true
	page.add_child(view)
	page.move_child(view,1)
	view.draw.connect(func():
		view.draw_rect(Rect2(Vector2.ZERO,view.size),Color("946f49"),false,2.)
	)
	ui.title_label.text="El velo se rasga" if won else "El trigo vuelve a crecer"
	style(ui.title_label,62,paper)
	style(ui.message_label,25,accent)
	style(ui.summary_label,24,paper)
	style(ui.unlock_label,21,Color("d0baa1"))
	var ledger:=VBoxContainer.new()
	ledger.add_theme_constant_override("separation",12)
	page.add_child(ledger)
	page.move_child(ledger,ui.summary_label.get_index()+1)
	var line:=ColorRect.new()
	line.color=Color("9f784a80")
	line.custom_minimum_size.y=1
	ledger.add_child(line)
	var row:=HBoxContainer.new()
	ledger.add_child(row)
	var titles:=["Victorias","Turnos","Cartas jugadas"]
	var values:=[data.wins,data.turns,data.plays]
	for i in titles.size():
		var cell:=VBoxContainer.new()
		cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(cell)
		for label in [RitualDesign.label(str(values[i]),38,accent,true),RitualDesign.label(titles[i],21,paper,true)]:
			cell.add_child(label)
			label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if data.favorites:
		var cards:=RitualDesign.label(data.favorites,23,Color("e3c49b"),true)
		cards.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		cards.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		ledger.add_child(cards)
	ledger.add_child(line.duplicate())
	var button:Button=ui.continue_btn if won else ui.restart_btn
	Metal.button(button,true)
	button.custom_minimum_size=Vector2(322,59)
	button.add_theme_font_size_override("font_size",23)
	button.text="Volver al menú"
	view.modulate.a=0
	view.create_tween().tween_property(view,"modulate:a",1.,.65).set_trans(Tween.TRANS_SINE)
