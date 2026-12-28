extends Node
var checks := 0
var failures: Array[String] = []
func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok: failures.append(message);push_error("CHECK FAILED: "+message)
func frames(n: int = 10) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"): get_tree().quit(2);return
	run.call_deferred()
func run() -> void:
	Engine.time_scale = 25
	var scene := preload("res://scenes/cards/card_visual.tscn")
	var first: CardVisual
	for mode in [CardVisual.ViewMode.GRID,CardVisual.ViewMode.HAND,CardVisual.ViewMode.DETAIL]:
		var card: CardVisual = scene.instantiate();card.card_data = load("res://resources/cards/golpe_consagrado.tres");card.view_mode = mode
		add_child(card);card.update_sanity_values(100,0)
		if mode != CardVisual.ViewMode.GRID: card.set_combat_preview({"first":true,"sanity":100,"strength":1})
		await frames()
		print("CARD_TITLE_GEOMETRY ",card.name_label.get_rect()," ",card.name_label.text)
		check(card.name_label.size.x > 80 and card.name_label.size.y >= 20,"Name has a readable area")
		check(card.description_label.visible,"All views retain mechanics")
		check(not card.description_label.get_parsed_text().contains("contra Vulnerable"),"No hypothetical vulnerable branch")
		check(not card.flavor_label.visible,"Lore does not compete on face")
		check(card.visual_root.has_node("RitualTrim") and card.visual_root.get_node("BackgroundLayer").has_node("ReadingShade"),"Full art shading and ritual border")
		if mode == CardVisual.ViewMode.GRID: check(card.description_label.get_parsed_text().contains("6 DAÑO"),"Deck face shows base damage")
		else: check(card.description_label.get_parsed_text().contains("11 DAÑO"),"Combat face shows one computed damage")
		if mode == CardVisual.ViewMode.DETAIL: first = card
		else: card.queue_free()
	var panel := CardReadingPanel.new();panel.size = Vector2(480,700);add_child(panel);panel.display(first);await frames()
	var all_text := ""
	for child in panel.content.find_children("*","Label",true,false):
		if child is Label: all_text += child.text+"\n"
	check(all_text.contains(first.base_card_data.flavor_text),"Full original lore retained")
	for version in [first.base_card_data.version_murmullos,first.base_card_data.version_rabia,first.base_card_data.version_locura]:
		check(all_text.contains(version.description),"Full transformation rules retained")
	first.update_sanity_values(0,3);panel.display(first);await frames()
	check(first.card_data.damage == 18 and first.base_card_data.id == "golpe_consagrado","Transformation and base identity preserved")
	panel.queue_free();first.queue_free();await frames()
	for id in ["cenizas_de_ur","plegaria_menor","voces_del_ziggurat","doctrina_palida"]:
		var card: CardVisual = scene.instantiate();card.card_data = CardPoolManager.get_card(id);add_child(card);await frames()
		var text := card.description_label.get_parsed_text()
		if id == "cenizas_de_ur": check(text.contains("12 BLOQUEO") and text.contains("Pierde 5"),"Shield and sanity price remain visible")
		if id == "plegaria_menor": check(text.contains("8 CORDURA") and text.contains("Roba 1"),"Mental recovery and draw remain visible")
		if id == "voces_del_ziggurat": check(text.contains("Vulnerable"),"Real vulnerable application is retained")
		if id == "doctrina_palida": check(not text.is_empty(),"Complex power retains its full rule")
		card.queue_free()
	await frames()
	for sanity in [67,45,0]:
		var card: CardVisual = scene.instantiate();card.card_data = CardPoolManager.get_card("sentencia_de_bronce");add_child(card)
		card.update_sanity_values(sanity,0 if sanity > 75 else (1 if sanity > 50 else (2 if sanity > 25 else 3)))
		card.set_combat_preview({"first":true,"sanity":sanity,"strength":4});await frames()
		var text := card.description_label.get_parsed_text()
		check(text.contains("19 DAÑO") and not text.contains("haz 15"),"Sentencia includes strength without contradictory base number at sanity %d" % sanity)
		check(text.contains("Bonificación inicial incluida."),"First-card condition stays visible")
		check(card.description_label.text.ends_with("\n"+CombatPalette.secondary("Bonificación inicial incluida.")),"Secondary mechanics use the shared semantic renderer")
		check(card.description_label.text.contains(CombatPalette.DAMAGE.to_html(false)),"Damage uses semantic color")
		check(card.visual_root.get_node("RitualTrim") is RitualCardFrame,"Rotated frame uses antialiased strokes")
		card.set_combat_preview({"first":false,"sanity":sanity,"strength":4});await frames()
		check(card.description_label.get_parsed_text().contains("16 DAÑO"),"Spent first-card bonus is removed")
		card.queue_free()
	check(CombatPalette.words("Aplica 1 de Vulnerable. Pierde 3 de Cordura.").contains("[color=#"+UITokens.CAT_DEBUFF.to_html(false).to_upper()+"]1 de Vulnerable[/color]"),"Vulnerable keyword is colored")
	check(CombatPalette.intention("ATTACK_MULTI") == CombatPalette.DAMAGE and CombatPalette.intention("SUMMON_AND_BLOCK") == CombatPalette.BLOCK,"Enemy intentions share the card palette")
	await frames()
	Engine.time_scale = 1
	print("CARD_FACE_RESULT "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
