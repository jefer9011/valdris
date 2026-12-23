class_name CardFaceRules
extends RefCounted
## Presentación únicamente: DamageRules sigue siendo quien calcula los valores.
static func context(card: CardVisual) -> Dictionary:
	if not card.combat_preview.is_empty(): return card.combat_preview.duplicate()
	return {"strength":0,"sanity":card.current_sanity}
static var patrones:Dictionary={}
static func strip_start(text: String,pattern: String) -> String:
	if not patrones.has(pattern):patrones[pattern]=RegEx.create_from_string(pattern)
	var regex:RegEx=patrones[pattern]
	return regex.sub(text,"",false).strip_edges()
static func compact(card: CardVisual) -> String:
	var data := card.card_data
	if not data: return ""
	var ctx := context(card)
	var live := not card.combat_preview.is_empty()
	var main := ""
	var rest := data.description
	if data.damage > 0:
		var damage := DamageRules.card_damage(data,ctx,ctx.get("target_vulnerable",false)) if live else data.damage
		main = "%d DAÑO" % (0 if ctx.get("target_immune",false) else damage)
		rest = strip_start(rest,"(?i)^Haz \\d+ de daño(?: a TODOS los enemigos)?\\.\\s*")
		if data.bonus_damage_first_card > 0 and live:
			rest = strip_start(rest,"(?i)^Si es la primera carta(?: jugada)?(?: este turno)?, haz \\d+\\.\\s*")
			rest = ("Bonificación inicial incluida." if ctx.get("first",false) else "Sin bonificación inicial.") + (" " + rest if not rest.is_empty() else "")
	elif data.block > 0:
		var block := DamageRules.card_block(data,ctx) if live else data.block
		main = "%d BLOQUEO" % block
		rest = strip_start(rest,"(?i)^Gana \\d+ de bloqueo[.,]\\s*")
		if live and data.bonus_block_high_sanity > 0:
			rest = strip_start(rest,"(?i)^Si cordura >75%, gana \\d+ adicionales\\.\\s*")
			rest = ("Cordura alta activa." if card.current_sanity > 75 else "Requiere cordura >75.") + (" " + rest if not rest.is_empty() else "")
		if live and data.bonus_block_low_sanity > 0:
			rest = strip_start(rest,"(?i)^(?:u \\d+ si tu Cordura es menor a 50|Si la cordura es baja \\(<50%\\), gana \\d+ adicionales)\\.\\s*")
			rest = ("Cordura baja activa." if card.current_sanity < 50 else "Requiere cordura <50.") + (" " + rest if not rest.is_empty() else "")
	elif data.sanity_restore > 0:
		main = "+%d CORDURA" % data.sanity_restore
		rest = strip_start(rest,"(?i)^Restaura \\d+ de cordura\\.\\s*")
	# Las reglas no reconocidas se conservan completas: nunca se pierde un efecto especial.
	rest = rest.replace("Exhaust.","Se agota.").replace("Exhaust", "Se agota")
	if data.id=="bv_rito" and card.view_mode!=CardVisual.ViewMode.DETAIL:
		rest="Agota la última carta. Si la hay, pierde 6 de Cordura, roba 2 y activa Herejía. Con Fe, prepara Ascua."
	if data.id=="bv_escudo" and live:rest="Con 76+ de Cordura, gana 9."
	if data.id=="bv_plegaria" and card.view_mode!=CardVisual.ViewMode.DETAIL:
		rest="Roba 1 · +1 Luz. Con 50+ prepara Convicción (−1)."
	if data.id=="bv_quiebre" and card.view_mode!=CardVisual.ViewMode.DETAIL:
		rest="Marca activa · −6 Bloqueo y 1 Vulnerable." if ctx.get("marked",false) else "Bloqueo perfecto prepara la marca."
	if data.id=="bv_replica" and ctx.get("dawn",false): rest="Réplica activa · daño incluido."
	if not live:
		match data.id:
			"bv_voz": rest="8 de 25 a 49. De 1 a 24 haz 10 y contiene el próximo impulso."
			"bv_diezmo": rest="Consume Heridas. Hasta +6 de daño."
			"bv_egida": rest="Consume bloqueo y suma hasta 12. Herejía +5."
			"bv_mandamiento": rest="Durante Atar o Tajo, inflige 20."
			"bv_represalia": rest="Suma el bloqueo absorbido el turno anterior, hasta 9."
	if live and ctx.has("vow_hp"):
		var mind:int=ctx.sanity
		var light:int=ctx.light
		var ember:=3 if ctx.ember else 0
		match data.id:
			"bv_juicio": rest="Consume %d Luz."%light+(" +3 bloqueo." if light>=2 and mind>=75 else "")
			"bv_voto":
				main="%d BLOQUEO"%(6+ember)
				rest="Luz %d → %d · +%d cordura"%[light,mini(3,light+1),2*mini(3,light+1)]
			"bv_cilicio":
				var cost:=clampi(ctx.vow_hp-1,0,2)
				main="%d BLOQUEO"%(4*cost)
				rest="Paga %d de vida. Roba 1. Agota esta carta."%cost
			"bv_diezmo": rest="Consume %d heridas."%ctx.wounds
			"bv_pira": rest="%d agotadas · +%d incluido."%[ctx.ashes,3*mini(3,ctx.ashes)]
			"bv_hilo":
				main="%d BLOQUEO"%(7 if mind<25 else 5)
				rest="+8 de cordura." if mind<25 else "−16 de cordura."
			"bv_voz": rest="Contén el próximo Impulso." if mind>0 and mind<25 else "Con 1 a 24 de Cordura, contén el Impulso."
			"bv_represalia": rest="Incluye +%d por bloqueo anterior."%mini(9,ctx.kept)
			"bv_egida": rest="Consume %d de bloqueo."%ctx.vow_guard
			"bv_bronce":
				main="%d BLOQUEO"%(10 if ctx.vow_guard>0 else 6)
				rest="Próximo Avanzar +5."
			"bv_cera":
				main="%d BLOQUEO"%(3+ember)
				rest="+8 cordura · +1 Luz · Roba %d. Próximo Golpe +4."%(2 if mind>=67 else 1)
			"bv_mandamiento": rest="Potenciado en Atar o Tajo."
	if live and data.damage > 0 and ctx.get("target_immune",false):
		rest = "Inmune al daño directo. Atacarlo: +1 de Fuerza." + ("\n"+rest if not rest.is_empty() else "")
	elif live and data.damage > 0 and ctx.has("target_block"):
		var result := DamageRules.hit(DamageRules.card_damage(data,ctx,ctx.get("target_vulnerable",false)),ctx.get("target_block",0),ctx.get("target_health",0),ctx.get("ignore_block",false))
		rest = "%d a vida · %d bloqueado" % [result.lost,result.blocked] + ("\n"+rest if not rest.is_empty() else "")
	if ctx.get("ignore_block",false) and data.damage > 0: rest += "\nIgnora el Bloqueo."
	if ctx.get("reflect",false) and data.damage > 0:
		main = "REFLEJO · %d" % DamageRules.card_damage(data,ctx,ctx.get("target_vulnerable",false))
		rest = "Rompe el Espejo. El Bloqueo absorbe el daño reflejado."
	if ctx.get("cut_link",false):
		main = "CORTAR VÍNCULO"
		rest = "Interrumpe la posesión. El ojo no pierde vida."
	if main.is_empty(): return CombatPalette.secondary(rest)
	var large := 23 if card.view_mode != CardVisual.ViewMode.DETAIL else 32
	if card.view_mode == CardVisual.ViewMode.GRID: large = 17
	var color := CombatPalette.DAMAGE if data.damage > 0 else (CombatPalette.BLOCK if data.block > 0 or main.ends_with("BLOQUEO") else CombatPalette.SANITY)
	return "[font_size=%d][color=#%s][b]%s[/b][/color][/font_size]" % [large,color.to_html(false),main] + ("\n"+CombatPalette.secondary(rest) if not rest.is_empty() else "")
