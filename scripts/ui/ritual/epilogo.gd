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

const Leaf=preload("res://scripts/ui/ritual/pliego.gd")
static func present(ui,won:bool):
	var data:=totals()
	var accent:=Color("edc17e") if won else Color("e49382")
	ui.color=Color("09070af5")
	ui.results_panel.hide()
	var panel:=PanelContainer.new()
	panel.name="Desenlace"
	ui.results_container.add_child(panel)
	Leaf.frame(panel,accent)
	var row:=HBoxContainer.new()
	panel.add_child(row)
	var view:=TextureRect.new()
	view.texture=load("res://art/trigo/campo.png" if won else "res://art/trigo/abismo.png")
	var page:VBoxContainer=Leaf.side(row,view,"fin",false)
	page.add_theme_constant_override("separation",34)
	var kicker:=RitualDesign.label("ANILLO VERDE      /      "+("V I C T O R I A" if won else "D E R R O T A"),20,accent)
	page.add_child(kicker)
	var rule:=Control.new()
	rule.custom_minimum_size.y=14
	page.add_child(rule)
	Leaf.overlay(rule,"rule","",accent)
	var title:="El velo se rasga" if won else "El trigo vuelve a crecer"
	page.add_child(RitualDesign.label(title,63,Leaf.PAPER,true))
	var end:="Al otro lado del velo, Clea da un paso. Esta vez solo se oye el suyo." if won else "Donde cayó Clea, el trigo ya le llega a las rodillas."
	var prose:=RitualDesign.label(end,31,RitualDesign.IVORY,true)
	prose.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	page.add_child(prose)
	var note:String=ui.message_label.text.get_slice("\n",1)
	if not note.is_empty():
		var last:=RitualDesign.label(note.replace("Última carta: ","Última carta   ·   "),22,accent,true)
		last.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		page.add_child(last)
	var score:=RitualDesign.label("%d %s      ·      %d %s      ·      %d %s"%[data.wins,"victoria" if data.wins==1 else "victorias",data.turns,"turno" if data.turns==1 else "turnos",data.plays,"carta jugada" if data.plays==1 else "cartas jugadas"],21,Color("d2c4ae"))
	page.add_child(score)
	var button:Button=ui.continue_btn if won else ui.restart_btn
	button.reparent(page,false)
	button.text="Ver logros" if not ProgressionManager.session_achievements.is_empty() else "Volver al menú"
	Book.link(button)
	button.custom_minimum_size.y=64
	button.add_theme_font_size_override("font_size",26)
	if MapRitualDesign.motion_enabled:
		view.modulate.a=0.
		var arrival:=panel.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		arrival.tween_property(view,"modulate:a",1.,1.16)
		for part in page.get_children():
			var delay:=minf(.82,.12+.14*part.get_index())
			if part==button:delay=1.04
			part.modulate.a=0.
			arrival.tween_property(part,"modulate:a",1.,.48).set_delay(delay)

static func clear_page(ui):
	var page=ui.results_container.get_node_or_null("Desenlace")
	if not page:return
	for button in [ui.continue_btn,ui.restart_btn]:
		if page.is_ancestor_of(button):
			button.modulate.a=1.
			button.reparent(ui.results_panel.get_node("Margin/VBox/ButtonsHBox"),false)
	ui.results_container.remove_child(page)
	page.queue_free()
	ui.results_panel.show()
