extends RelicEffect
## Dos legados por voto. El estado de cada uso pertenece al combate, nunca al recurso.
signal puerta_cerrada(combate: Node)

@export var key: String
const TRIGGERS := {
	"espuela":[], "campana":[],
	"rescoldo":["bv_juicio"], "sello":["bv_plegaria","bv_cera","bv_voto"],
	"dedal":["bv_diezmo"], "clavo":["bv_cilicio","bv_diezmo"],
	"lengua":["bv_pira"], "tizon":["bv_rito","bv_cenizas"],
	"huso":["bv_hilo"], "azogue":["bv_voz"]
}

func eligible(deck_ids:Dictionary) -> bool:
	if key in ["espuela","campana"]:
		for id in preload("res://scripts/combat/precision.gd").CARDS:
			if deck_ids.has(id): return true
		return false
	for id in TRIGGERS[key]:
		if deck_ids.has(id): return true
	return false

func _pay_life(c:Node) -> void:
	if c.player_current_health > 1:
		c.player_current_health -= 1
		c.player_visual.update_health(c.player_current_health)

func _record(c:Node, detail:String) -> void:
	c.bv.relic_uses[key] = 1
	if key in ["clavo","tizon","huso","azogue"] and c.has_signal("legado_activado"):
		c.emit_signal("legado_activado",key)
	var item:RelicData = RelicPoolManager.all_relics["verde_"+key]
	c.log_event(item.relic_name+" · "+detail,"RELIC")

func on_combat_start(c:Node) -> void:
	if not RunState.letania or c.bv.relic_uses.has(key): return
	match key:
		"rescoldo":
			c.bv.luz = mini(3,c.bv.luz+1)
			c.sanity_manager.change_sanity(-5)
			_record(c,"+1 Luz · −5 cordura")
		"dedal":
			c.bv.herida(2)
			_pay_life(c)
			_record(c,"+2 Heridas · sacrificio")
		"lengua":
			_pay_life(c)
			_record(c,"Pira · +3 daño")

func get_attack_damage_bonus(card:CardData) -> int:
	return 3 if RunState.letania and key=="lengua" and card.id=="bv_pira" else 0

func on_card_played(c:Node, card:CardData) -> void:
	if not RunState.letania or c.player_current_health<=0: return
	if key=="lengua" and card.id=="bv_pira" and c.has_signal("legado_activado"):
		c.emit_signal("legado_activado",key)
	if c.bv.relic_uses.has(key) or card.id not in TRIGGERS[key]: return
	match key:
		"sello":
			_pay_life(c)
			c.gain_block(5)
			_record(c,"+5 bloqueo · sacrificio")
			puerta_cerrada.emit(c)
		"clavo","tizon":
			var guard := 5 if key=="clavo" else 4
			var price := 6 if key=="clavo" else 7
			c.gain_block(guard)
			c.sanity_manager.change_sanity(-price)
			_record(c,"+%d bloqueo · −%d cordura"%[guard,price])
		"huso":
			_pay_life(c)
			c.sanity_manager.change_sanity(9)
			_record(c,"+9 cordura · sacrificio")
		"azogue":
			var mind:int = c.sanity_manager.current_sanity
			if mind < 8 or mind >= 50: return
			c.gain_block(6)
			c.sanity_manager.change_sanity(-8)
			_record(c,"+6 bloqueo · −8 cordura")
