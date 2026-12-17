extends Node
const V = preload("res://scripts/combat/votos.gd")
const L = preload("res://scripts/combat/letania.gd")
const G = preload("res://scripts/map/verde.gd")
var player_current_health := 5
var player_visual = self
var sanity_manager := SanityManager.new()
var bv = L.new()
var block := 0
var failures := 0
var checks := 0
func gain_block(n): block += n
func update_health(_n): pass
func log_event(_msg,_style): pass
func check(ok:bool,msg:String):
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	RunState.current_slot = 823901
	ProgressionManager.load_progression(RunState.current_slot)
	RunState.reset_run_state()
	RunState.iniciar_letania()
	RunState.current_map = G.generate(42)
	sanity_manager.set_block_signals(true)
	add_child(sanity_manager)
	var keys := ["rescoldo","sello","dedal","clavo","lengua","tizon","huso","azogue"]
	for i in 8:
		var k:String = keys[i]
		var relic:RelicData = RelicPoolManager.all_relics["verde_"+k]
		var card = V.card([15,14,17,16,19,18,20,21][i])
		check(relic.icon!=null and relic.event_only and relic.is_cursed,k+" recurso")
		bv = L.new()
		player_current_health = 5
		sanity_manager.current_sanity = 40
		block = 0
		for repeat in 2:
			relic.effect.on_combat_start(self)
			relic.effect.on_card_played(self,card)
			var snap = bv.guardar()
			bv = L.new()
			bv.restaurar(snap)
		check(bv.relic_uses.has(k),k+" registro")
		check(player_current_health==[5,4,4,5,4,5,4,5][i],k+" pago único")
		check(block==[0,5,0,5,0,4,0,6][i],k+" bloqueo")
		check(sanity_manager.current_sanity==[35,40,40,34,40,33,49,32][i],k+" cordura")
		check(bv.luz==(1 if i==0 else 0) and bv.dolor==(2 if i==2 else 0),k+" recurso inicial")
		check(relic.effect.get_attack_damage_bonus(card)==(3 if i==4 else 0),k+" daño")
		check(relic.effect.get_attack_damage_bonus(V.card(2))==0,k+" otro ataque")
		bv = L.new()
		player_current_health = 1
		relic.effect.on_combat_start(self)
		relic.effect.on_card_played(self,card)
		check(player_current_health==1,k+" coste no letal")
		print("VALIDADO ",k)
	for mind in [0,7,8,49,50,100]:
		bv = L.new()
		block = 0
		sanity_manager.current_sanity = mind
		RelicPoolManager.all_relics.verde_azogue.effect.on_card_played(self,V.card(21))
		check(block==(6 if mind in [8,49] else 0),"límite azogue "+str(mind))
	for school in 4:
		V.start(school)
		RelicManager.clear_relics()
		for i in 2:
			var item = RelicPoolManager.green_legacy(RunState.current_deck,23,i)
			check(item!=null and item.id in ["verde_"+keys[school*2],"verde_"+keys[school*2+1]],"afinidad")
			check(item==RelicPoolManager.green_legacy(RunState.current_deck,23,i),"oferta reproducible")
			RelicManager.add_relic(item)
		check(RelicPoolManager.green_legacy(RunState.current_deck,23,3)==null,"agotamiento")
	RelicManager.clear_relics()
	var mixed = [V.card(15),V.card(19)]
	var one = RelicPoolManager.green_legacy(mixed,23,1)
	RelicManager.add_relic(one)
	var two = RelicPoolManager.green_legacy(mixed,23,2)
	check(one!=two and two!=null,"híbrido")
	check(RelicPoolManager.green_legacy([V.card(2)],23,1)==null,"sin escuela")
	for i in 60: check(not RelicPoolManager.get_random_relic().id.begins_with("verde_"),"aislamiento")
	bv = L.new()
	bv.relic_uses[one.effect.key]=1
	RunState.combat_state={"letania":bv.guardar()}
	check(RunState.save_run_to_slot()==OK,"guardar")
	RelicManager.clear_relics()
	RunState.combat_state = {}
	check(RunState.load_run_from_slot(823901),"cargar")
	check(RelicManager.has_relic(one.id),"reliquia restaurada")
	bv = L.new()
	bv.restaurar(RunState.combat_state.get("letania",{}))
	check(bv.relic_uses.has(one.effect.key),"uso restaurado")
	bv.restaurar({})
	check(bv.relic_uses.is_empty(),"partida anterior")
	print("LEGADOS ",checks," comprobaciones · fallos ",failures)
	get_tree().quit(failures)
