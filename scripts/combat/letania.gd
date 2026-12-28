extends RefCounted
## Estado exclusivo del combate BV. El pronóstico nunca consume recursos.
signal rescoldo_consumido

var relic_uses:Dictionary = {}
var carga := false
var preparada := false
var recargada := false
var ultimo_hilo := false
var luz := 0
var ascua := false
var ataques := 0
var dolor:=0
var serena:=false
var vigilia:=false
var salvado:=0
var fe:=false
var martirio:=false
var herejia:=false

func herida(loss:int):
	dolor=mini(6,dolor+maxi(loss,0))

func control()->bool:
	if not serena: return false
	serena=false
	return true

func situacion(c,data:CardData)->int:
	if data.id=="bv_egida": return mini(12,c.player_block)
	if data.id=="bv_mandamiento" and is_instance_valid(c.enemy):
		if c.captain: return 9 if c.captain.phase==1 else 0
		if c.dancer: return 9 if c.dancer.phase==1 else 0
		if c.ring and not c.interpreter and not c.ring.pack:
			return 9 if c.enemy.current_intention_index%(4 if c.harvest else 3)==1 else 0
	return 0

func guardar() -> Dictionary:
	return {"relic_uses":relic_uses.duplicate(),"dolor":dolor,"serena":serena,"vigilia":vigilia,"salvado":salvado,"fe":fe,"martirio":martirio,"herejia":herejia,"carga":carga,"preparada":preparada,"recargada":recargada,
		"hilo":ultimo_hilo,"luz":luz,"ascua":ascua,"ataques":ataques}

func restaurar(snapshot: Dictionary) -> void:
	relic_uses=snapshot.get("relic_uses",{}).duplicate()
	dolor=snapshot.get("dolor",0)
	serena=snapshot.get("serena",false)
	vigilia=snapshot.get("vigilia",false)
	salvado=snapshot.get("salvado",0)
	fe=snapshot.get("fe",false)
	martirio=snapshot.get("martirio",false)
	herejia=snapshot.get("herejia",false)
	carga = snapshot.get("carga",false)
	preparada = carga and snapshot.get("preparada",false)
	recargada = snapshot.get("recargada",false)
	ultimo_hilo = snapshot.get("hilo",false)
	luz = snapshot.get("luz",0)
	ascua = snapshot.get("ascua",false)
	ataques = snapshot.get("ataques",0)

func bonus(data: CardData, jugadas: int, mente: int, agotadas: int, automatico: bool) -> int:
	if data.card_type != CardData.CardType.ATTACK: return 0
	var extra := 0
	if ataques == 0 and mente > 0 and mente < 25: extra += 1 if automatico else 3
	if ataques == 1 and jugadas == 1: extra += 3
	match data.id:
		"bv_diezmo": extra+=dolor
		"bv_voz": extra+=4 if mente>0 and mente<25 else (2 if mente>=25 and mente<50 else 0)
		"bv_represalia": extra+=mini(9,salvado)
		"bv_golpe": extra+=4 if fe else 0
		"bv_avanzar": extra+=5 if martirio else 0
		"bv_egida": extra+=5 if herejia else 0
		"bv_juicio": extra += 5*luz
		"bv_pira": extra += 3*mini(3,agotadas)
		"bv_ofrenda": extra -= 3 if mente == 0 else 0
	return extra

func alianza(mazo: Array[CardData]) -> bool:
	var fe := false
	var herejia := false
	for c in mazo:
		if c.id in ["bv_juicio","bv_voto"]: fe = true
		if c.id in ["bv_rito","bv_pira"]: herejia = true
	return fe and herejia

func aplicar(c, data: CardData, automatico: bool) -> void:
	var mente: int = c.sanity_manager.current_sanity
	if data.card_type == CardData.CardType.ATTACK:
		ataques += 1
		if ataques == 2 and c.cards_played_this_turn == 2 and data.id!="bv_egida":
			c.gain_block(6 if mente >= 50 else 1)
	match data.id:
		"bv_cilicio":
			var paid:=clampi(c.player_current_health-1,0,2)
			c.player_current_health-=paid
			c.player_visual.update_health(c.player_current_health)
			c.gain_block(paid*4)
			c.log_event("Cilicio · −%d vida · +%d bloqueo"%[paid,paid*4])
		"bv_diezmo": dolor=0
		"bv_voz":
			if mente>0 and mente<25: serena=true
		"bv_hilo":
			c.gain_block(7 if mente<25 else 5)
			c.sanity_manager.change_sanity(8 if mente<25 else -16)
		"bv_absolucion":
			if c.player_vulnerable_turns>0 or (c.harvest and c.harvest.bound>0):
				c.player_vulnerable_turns=0
				if c.harvest:
					c.harvest.bound=0
					c.harvest.exposed=false
				c._update_player_status_ui()
			else: c.sanity_manager.change_sanity(9)
		"bv_bronce":
			martirio=true
			c.gain_block(10 if c.player_block>0 else 6)
		"bv_vigilia": vigilia=true
		"bv_egida":
			herejia=false
			c.player_block=0
			c.player_visual.update_block(0)
		"bv_golpe": fe=false
		"bv_avanzar": martirio=false
		"bv_cera": fe=true
		"bv_cenizas","bv_ofrenda": herejia=true
	if data.id in ["bv_plegaria","bv_voto","bv_absolucion","bv_cera"]:
		if ascua:
			ascua = false
			c.gain_block(3)
			c.log_event("Letanía · +3 bloqueo")
		luz = mini(3,luz+1)
		if data.id == "bv_voto": c.sanity_manager.change_sanity(2*luz)
		elif data.id=="bv_plegaria" and not automatico and mente <= 12 and not ultimo_hilo:
			ultimo_hilo = true
			c.gain_block(6)
	if data.id == "bv_juicio":
		if luz >= 2 and mente >= 75: c.gain_block(3)
		if luz > 0 and relic_uses.has("rescoldo") and not relic_uses.has("rescoldo_apagado"):
			relic_uses["rescoldo_apagado"] = 1
			rescoldo_consumido.emit()
		luz = 0
	if data.id in ["bv_rito","bv_contricion"]:
		var mano: Array = c.combat_ui.hand_container.get_children()
		mano.reverse()
		for carta in mano:
			if not (carta is CardVisual) or carta.is_leaving or carta.is_queued_for_deletion(): continue
			if data.id=="bv_rito": c.deck_manager.exhaust_card(carta.base_card_data)
			else: c.deck_manager.discard_card(carta.base_card_data)
			var burn := data.id == "bv_rito"
			var pile: Control = c.combat_ui.ritual_layout.spent if burn else c.combat_ui.discard_pile_container
			preload("res://scripts/ui/ritual/folio_motion.gd").release_extra(carta, pile, burn)
			if data.id=="bv_contricion": break
			herejia=true
			ascua = alianza(RunState.current_deck)
			c.sanity_manager.change_sanity(-6)
			await c.draw_cards(2)
			break

func terminar(data: CardData, mente: int) -> void:
	if data.id == "bv_plegaria" and not carga and not recargada and mente >= 50:
		carga = true
		recargada = true
