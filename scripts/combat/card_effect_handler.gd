class_name CardEffectHandler
extends Node
## Resuelve una carta validada; el controlador serializa las jugadas.

signal effect_logged(text: String, type: String)
signal status_flashed(msg: String)
signal player_defeated
const PopupType = preload("res://scripts/ui/components/damage_popup.gd").Type

func apply_effects(data: CardData, target: Object, manager: Node, is_first_card: bool = false) -> void:
	if data.damage > 0 and _is_valid_enemy_target(target):
		var actor = manager.player_visual.clea
		var heavy := data.id in ["bv_golpe","bv_juicio","bv_pira","bv_ofrenda","golpe_consagrado"] or data.damage >= 8
		actor.strike(target,heavy)
		if manager.coro52: manager.coro52.aim(actor,target,heavy)
		if manager.ring: manager.ring.aim(actor,target,heavy)
		if manager.captain: manager.captain.aim(actor, heavy)
		if manager.dancer: manager.dancer.aim(actor, heavy)
		if manager.witness: manager.witness.aim(actor, heavy, false)
		await get_tree().create_timer(0.35 if heavy else 0.27).timeout
		if _is_valid_enemy_target(target):
			actor.effect("fx2" if heavy else "fx0",actor.impact_at)
		if not _is_valid_enemy_target(target):
			return
		var context: Dictionary = manager.get_card_damage_context(data, true)
		context.first = is_first_card
		context.multiplier = manager._current_attack_multiplier
		var final_damage := DamageRules.card_damage(data, context, target.vulnerable_turns > 0)
		if manager.ring and manager.ring.has_method("hilvan") and target==manager.enemy and final_damage>0 and data.card_type==CardData.CardType.ATTACK:
			final_damage+=manager.ring.hilvan()
		var rupture:bool=data.id=="bv_quiebre" and manager.precision.marked
		if rupture: manager.precision.marked=false
		if manager.captain and manager.captain.mirror():
			await manager.captain.reflect(final_damage)
			return
		var normal:bool=not (manager.coro52 and manager.coro52.target>=0 and target==manager.enemy)
		if rupture and normal and target.block>0: target.set_block(maxi(0,target.block-6))
		var old_block: int = target.block
		var actual_damage: int
		if manager.coro52 and manager.coro52.target>=0 and target==manager.enemy:
			actual_damage=manager.coro52.fracture(final_damage)
		else:
			if manager.coro52 and target==manager.enemy:
				final_damage=manager.coro52.nucleo56(final_damage)
			actual_damage=target.take_damage(final_damage, manager._current_ignore_block, false)
		if rupture and normal and target.current_health>0: target.apply_vulnerable(1)
		if manager.coro52: manager.coro52.hit(target,actual_damage)
		if manager.witness: manager.witness.hit()
		var blocked: int = old_block - target.block
		if blocked > 0: AudioManager.play("shield_block")
		if actual_damage > 0: AudioManager.play("enemy_hit")
		if manager.ring and preload("res://scripts/map/verde.gd").green() and (actual_damage>0 or blocked>0):
			actor.sostener_golpe(target.current_health<=0,actual_damage==0)
		target.show_hit_feedback(blocked, actual_damage)
		if actual_damage > 0:
			target.play_hurt()
			effect_logged.emit("Enemigo recibió %d de daño" % actual_damage, "DAMAGE")
			ProgressionManager.add_stat("total_damage_dealt", actual_damage)
		if actual_damage > 0 and manager.dancer and target.current_health > 0:
			await manager.dancer.hit(heavy)
		if actual_damage > 0 and manager.captain and target.current_health > 0:
			await manager.captain.counter(heavy, actual_damage)
		if target.current_health <= 0:
			if data.sanity_restore_on_kill > 0:
				manager.sanity_manager.change_sanity(data.sanity_restore_on_kill)
			manager.player_strength += data.strength_on_kill
			manager._update_player_status_ui()

	if _is_valid_enemy_target(target):
		if data.vulnerable_apply > 0:
			target.apply_vulnerable(data.vulnerable_apply)
		if data.stun_turns > 0:
			target.stun_turns += data.stun_turns
			target._update_intention_ui()
	if target != manager.player_visual:
		if manager.ring and data.damage > 0 and is_instance_valid(target):
			await manager.ring.hurt(target,data.id in ["bv_golpe","bv_juicio","bv_pira","bv_ofrenda","golpe_consagrado"] or data.damage >= 8)
			var clea=manager.player_visual.clea
			if clea.action in ["heavy","light"] and preload("res://scripts/map/verde.gd").green():
				var remaining:float=clea.resto_pose()
				if remaining>0.:await get_tree().create_timer(remaining,false).timeout
		return

	# Los requisitos de cordura se evalúan antes de que la propia carta la cambie.
	var block_context: Dictionary = manager.get_card_damage_context(data)
	block_context.first = is_first_card
	var final_block := DamageRules.card_block(data, block_context)
	manager.gain_block(final_block)
	if data.delayed_block > 0:
		manager.delayed_effects.append({"type": "gain_block", "amount": data.delayed_block, "source": data.card_name})
	if data.delayed_energy > 0:
		manager.delayed_effects.append({"type": "gain_energy", "amount": data.delayed_energy, "source": data.card_name})

	var change: int = data.sanity_restore - data.sanity_loss
	if change != 0:
		var before: int = manager.sanity_manager.current_sanity
		manager.sanity_manager.change_sanity(change)
		var actual_change: int = manager.sanity_manager.current_sanity - before
		manager.player_visual.spawn_popup(actual_change if RunState.letania else abs(actual_change), PopupType.SANITY)
		ProgressionManager.add_stat("sanity_restored_total" if actual_change > 0 else "sanity_lost_total", abs(actual_change))
	if data.self_damage > 0:
		var damage: int = min(manager.player_current_health, data.self_damage)
		manager.player_current_health -= damage
		manager.player_visual.update_health(manager.player_current_health)
		manager.player_visual.play_hurt()
		manager.player_visual.spawn_popup(damage, PopupType.DAMAGE)
		ProgressionManager.add_stat("self_damage_taken", damage)
		if manager.player_current_health <= 0:
			player_defeated.emit()
			return
	if data.strength_gain > 0:
		manager.player_strength += data.strength_gain
		if data.temporary_strength:
			manager.temporary_strength += data.strength_gain
		manager._update_player_status_ui()
	if data.exhaust_random_sanity:
		var candidates = manager.combat_ui.hand_container.get_children().filter(func(c): return c is CardVisual and not c.is_leaving and c.card_data.card_type == CardData.CardType.SANITY)
		if not candidates.is_empty():
			var chosen: CardVisual = candidates.pick_random()
			manager.deck_manager.exhaust_card(chosen.base_card_data)
			manager.combat_ui.hand_container.remove_child(chosen)
			chosen.queue_free()
	if data.draw_count > 0:
		await manager.draw_cards(2 if data.id=="bv_cera" and manager.sanity_manager.current_sanity>=75 else data.draw_count)
	if data.energy_gain > 0:
		manager.energy += data.energy_gain
		manager._update_energy_ui()
		ProgressionManager.add_stat("energy_gained_total", data.energy_gain)
	manager.next_attack_discount += data.next_attack_discount
	manager.next_attack_multiplier *= data.next_attack_multiplier
	manager.next_attack_ignores_block = manager.next_attack_ignores_block or data.next_attack_ignores_block
	if data.card_type == CardData.CardType.POWER and data.duration > 0:
		manager.active_powers.append({"data": data, "duration": data.duration})

func _is_valid_enemy_target(target: Object) -> bool:
	return is_instance_valid(target) and target is EnemyVisual and target.current_health > 0 and not target.is_queued_for_deletion()
