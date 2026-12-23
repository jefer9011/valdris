class_name CardReadingPanel
extends PanelContainer
## Lectura completa separada del arte; reutilizada por combate, archivo y códice.
var content: VBoxContainer
func _ready() -> void:
	theme = RitualDesign.get_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	content = VBoxContainer.new();content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",14);scroll.add_child(content)
func section(title: String,text: String) -> void:
	if text.is_empty(): return
	content.add_child(RitualDesign.label(title,12,RitualDesign.GOLD))
	var label := RitualDesign.label(text,18,RitualDesign.IVORY)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(label)
func display(card: CardVisual) -> void:
	for child in content.get_children(): content.remove_child(child);child.queue_free()
	var identity := card.base_card_data
	var data := card.card_data
	content.add_child(RitualDesign.label(identity.card_name,26,RitualDesign.IVORY,true))
	if card.is_madness_blocked:
		section("SELLADA POR EL OJO", "Recupera 25 de cordura para volver a jugarla.")
	if data != identity:
		section("VERSIÓN ACTIVA", data.card_name)
	section("COSTE BASE","%d de energía" % identity.energy_cost)
	var targets := ["Personaje propio", "Un enemigo", "Todos los enemigos", "Sin objetivo individual"]
	section("OBJETIVO", "Todos los enemigos" if data.is_aoe else targets[data.targeting_mode])
	section("REGLA ACTUAL",data.description.replace("Exhaust","Se agota"))
	if not card.combat_preview.is_empty():
		var ctx := CardFaceRules.context(card)
		var lines: Array[String] = ["Coste actual: "+card.cost_label.text+" de energía"]
		if data.damage > 0: lines.append("Daño actual: %d" % DamageRules.card_damage(data,ctx,ctx.get("target_vulnerable",false)))
		if data.block > 0: lines.append("Bloqueo actual: %d" % DamageRules.card_block(data,ctx))
		if data.damage > 0 and ctx.get("strength",0) != 0: lines.append("Fuerza: %d" % ctx.strength)
		if ctx.get("first",false) and data.bonus_damage_first_card > 0: lines.append("Se activa el bono de primera carta.")
		if ctx.get("weak",false): lines.append("Débil reduce el daño de este ataque.")
		if ctx.get("target_vulnerable",false): lines.append("El objetivo ya es Vulnerable: recibe un 50 % más de daño de ataques.")
		section("EN ESTE MOMENTO","\n".join(lines))
	section("LORE",identity.flavor_text)
	var versions := [identity.version_murmullos,identity.version_rabia,identity.version_locura]
	for i in versions.size():
		var version: CardData = versions[i]
		if version:
			section(["MURMULLOS · CORDURA 50–74","RABIA · CORDURA 25–49","LOCURA · CORDURA 0–24"][i],version.card_name+"\n"+version.description.replace("Exhaust","Se agota"))
