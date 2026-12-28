extends RefCounted

const CARDS := ["bv_replica","bv_quiebre","bv_retorno","bv_ceder","bv_medida","bv_segunda"]
const PRIZES := ["+1 Luz (máx. 3)", "+1 Herida (máx. 6)", "−1 Energía en la próxima carta manual con coste de Energía y pérdida de Cordura", "+4 Cordura, o −4 entre 20 y 32"]
var perfect := -1
var response := -1
var trim := -1
var second := -1
var draw := -1
var marked := false
var discount := false

func save() -> Dictionary:
	return {"perfect":perfect,"response":response,"trim":trim,"second":second,"draw":draw,"marked":marked,"discount":discount}

func restore(snapshot:Dictionary):
	for key in save():
		if snapshot.has(key): set(key,snapshot[key])

func school() -> int:
	var vows:Array = RunState.run_metrics.get("initial_vows",[])
	return clampi(int(vows[0]),0,3) if not vows.is_empty() else 0

func hint() -> String:
	var k := school()
	return "Absorbe todo un impacto y queda con 0 de Bloqueo. Una vez por turno enemigo. %s · %s." % [preload("res://scripts/combat/votos.gd").NAMES[k],PRIZES[k]]

func bonus(c, card:CardData, resolving:bool) -> int:
	if card.card_type != CardData.CardType.ATTACK: return 0
	var ready:bool = perfect>0 and perfect==c.turn_count-1
	var extra := 6 if ready and card.id=="bv_replica" else 0
	if card.id=="bv_quiebre" and marked: extra+=3
	if c.bv.ataques==(1 if resolving else 0) and RelicManager.has_relic("verde_espuela"):
		if c.turn_count==1: extra-=1
		elif ready: extra+=3
	return extra

func play(c,card:CardData,amount:int):
	if card.card_type==CardData.CardType.ATTACK and c.bv.ataques==0 and RelicManager.has_relic("verde_espuela"):
		if (c.turn_count==1 or perfect==c.turn_count-1) and c.has_signal("legado_activado"):
			c.emit_signal("legado_activado","espuela")
	match card.id:
		"bv_retorno": response=c.turn_count
		"bv_segunda": second=c.turn_count
		"bv_medida": c.gain_block(amount)
		"bv_ceder":
			if amount>0 and amount<=c.player_block:
				c.player_block-=amount
				c.player_visual.update_block(c.player_block)
				c._refresh_enemy_previews()
				trim=c.turn_count

static func split(c,source,move:Dictionary) -> int:
	if not RunState.letania or move.type!="ATTACK": return 1
	if move.has("cortes_segador"):return clampi(move.cortes_segador,1,3)
	match move.get("name",""):
		"Primer surco","Siega inversa": return 2
		"Contradanza": return 3 if c.dancer else 1
		"Reverencia": return 2 if c.captain else 1
		"Filo a compás": return 2 if c.dancer else 1
		"Tajo": return 2 if source.enemy_data.enemy_name=="Caballero Pálido" else 1
		"Desgarro": return 2 if c.ring and c.ring.pack else 1
	return 1

static func portion(total:int,n:int,i:int,move:Dictionary={})->int:
	if move.get("name","") in ["Primer surco","Siega inversa"]:
		var light:=roundi(total*4.0/11.0)
		return light if (i==0)==(move.name=="Primer surco") else total-light
	return total/n+int(i<total%n)

static func pierce(move:Dictionary,total:int,n:int,i:int)->int:
	var raw:=DamageRules.intent_pierce(move)
	if n==1:return raw
	return maxi(0,raw-(total/n)*i-mini(i,total%n))

func hit(c,source,damage:int,absorbed:int,index:int,hits:int) -> bool:
	if not RunState.letania or damage<=0 or absorbed!=damage or c.player_current_health<=0:return false
	var triggered:=false
	if c.player_block==0 and perfect!=c.turn_count:
		perfect=c.turn_count
		triggered=true
		c.player_visual.clea.perfect_guard(school())
		marked=true
		if trim==perfect: draw=perfect+1
		var reply:=5 if response==perfect else 0
		if RelicManager.has_relic("verde_campana"):
			reply+=3
			if c.has_signal("legado_activado"): c.emit_signal("legado_activado","campana")
			c.sanity_manager.change_sanity(-4)
		if reply>0 and source.current_health>0:
			if c.coro52 and source==c.enemy: reply=c.coro52.nucleo56(reply)
			var shield:int=source.block
			var dealt:int=source.take_damage(reply,false,false)
			source.show_hit_feedback(shield-source.block,dealt)
		var k:=school()
		match k:
			0: c.bv.luz=mini(3,c.bv.luz+1)
			1: c.bv.herida(1)
			2: discount=true
			3:
				var sanity:int=c.sanity_manager.current_sanity
				c.sanity_manager.change_sanity(-4 if sanity>=20 and sanity<=32 else 4)
		var msg:String="Bloqueo perfecto · "+preload("res://scripts/combat/votos.gd").NAMES[k]
		c.log_event(msg,"INFO")
		c._flash_status(msg)
	if second==c.turn_count and index==0 and hits>1 and source.current_health>0:
		second=-1
		c.gain_block(3)
	return triggered
