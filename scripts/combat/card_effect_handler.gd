class_name CardEffectHandler
extends Node
## Maneja la ejecución de los efectos de las cartas.
##
## Desacopla la lógica de daño, bloqueos y estados de la gestión del turno.

signal effect_logged(text: String, type: String)
signal status_flashed(msg: String)
signal player_defeated

const PopupType = preload("res://scripts/ui/components/damage_popup.gd").Type

func apply_effects(data: CardData, target: Object, manager: Node) -> void:
	# 1. Daño (Específico de enemigos)
	if data.damage > 0 and _is_valid_enemy_target(target):
		# Animación del jugador
		manager.player_visual.play_attack()
		await get_tree().create_timer(0.15).timeout
		if not _is_valid_enemy_target(target):
			return

		var relic_bonus: int = RelicManager.get_total_attack_damage_bonus(data)
		if relic_bonus > 0:
			effect_logged.emit("Reliquias: +%d de daño sagrado" % relic_bonus, "RELIC")
		var final_damage: int = data.damage + manager.player_strength + relic_bonus
		if manager.player_weak_turns > 0:
			final_damage = int(final_damage * 0.75)
		if manager.cards_played_this_turn == 0 and data.bonus_damage_first_card > 0:
			final_damage += data.bonus_damage_first_card

		var blocked: int = min(target.block, final_damage)
		var actual_damage: int = final_damage - blocked

		target.take_damage(final_damage) # take_damage ya maneja la resta interna y señal

		if blocked > 0:
			target.spawn_popup(blocked, PopupType.BLOCK)
			effect_logged.emit("Enemigo bloqueó %d de daño" % blocked, "ENEMY")
		if actual_damage > 0:
			target.play_hurt()
			target.spawn_popup(actual_damage, PopupType.DAMAGE)
			effect_logged.emit("Enemigo recibió %d de daño" % actual_damage, "DAMAGE")
			ProgressionManager.add_stat("total_damage_dealt", actual_damage)
		elif final_damage > 0 and actual_damage <= 0:
			effect_logged.emit("Ataque totalmente bloqueado", "ENEMY")

	# 2. Aplicar Vulnerable
	if data.vulnerable_apply > 0 and _is_valid_enemy_target(target):
		target.apply_vulnerable(data.vulnerable_apply)
		target.spawn_popup(data.vulnerable_apply, PopupType.BUFF)
		status_flashed.emit("¡OBJETIVO VULNERABLE!")
		effect_logged.emit("Enemigo ahora es VULNERABLE (%d turnos)" % data.vulnerable_apply, "INFO")

	# 3. Bloqueo (Específico de Clea)
	if data.block > 0 and target == manager.player_visual:
		var final_block = data.block
		if manager.sanity_manager.current_sanity > 75:
			final_block += data.bonus_block_high_sanity
		elif manager.sanity_manager.current_sanity < 50:
			final_block += data.bonus_block_low_sanity

		manager.player_block += final_block
		manager.player_visual.update_block(manager.player_block)
		manager.player_visual.play_buff()
		manager.player_visual.spawn_popup(final_block, PopupType.BLOCK)
		effect_logged.emit("Ganaste %d de BLOQUEO" % final_block, "INFO")
		ProgressionManager.add_stat("total_block_gained", final_block)

		# Efecto retrasado de Guardia de Zigurats: +6 bloqueo al inicio del siguiente turno
		if data.id == "guardia_de_zigurats":
			manager.delayed_effects.append({
				"type": "gain_block",
				"amount": 6,
				"source": "Guardia de Zigurats"
			})
			effect_logged.emit("Guardia de Zigurats: +6 bloqueo al inicio del siguiente turno", "INFO")

	# 4. Cordura y Vida (Específico de Clea)
	if (data.sanity_restore != 0 or data.sanity_loss != 0 or data.self_damage != 0) and target == manager.player_visual:
		var change = data.sanity_restore - data.sanity_loss
		if change != 0:
			manager.sanity_manager.change_sanity(change)
			manager.player_visual.spawn_popup(abs(change), PopupType.SANITY)
			var s_type = "recuperada" if change > 0 else "perdida"
			effect_logged.emit("Cordura %s: %d" % [s_type, abs(change)], "SANITY")
			
			if change > 0:
				ProgressionManager.add_stat("sanity_restored_total", change)
			else:
				ProgressionManager.add_stat("sanity_lost_total", abs(change))

		if data.self_damage > 0:
			manager.player_current_health = max(0, manager.player_current_health - data.self_damage)
			manager.player_visual.update_health(manager.player_current_health)
			manager.player_visual.play_hurt()
			manager.player_visual.spawn_popup(data.self_damage, PopupType.DAMAGE)
			effect_logged.emit("Sufriste %d de daño por sacrificio" % data.self_damage, "DAMAGE")
			ProgressionManager.add_stat("self_damage_taken", data.self_damage)
			if manager.player_current_health <= 0:
				player_defeated.emit()

	# 5. Fuerza y otros buffs
	if data.strength_gain > 0 and target == manager.player_visual:
		manager.player_strength += data.strength_gain
		manager.player_visual.play_buff()
		manager.player_visual.spawn_popup(data.strength_gain, PopupType.BUFF)
		manager._update_player_status_ui()
		effect_logged.emit("Ganas %d de FUERZA" % data.strength_gain, "INFO")
	
	# 6. Robo de cartas (Específico de Clea)
	if data.draw_count > 0 and target == manager.player_visual:
		effect_logged.emit("Robas %d cartas" % data.draw_count, "INFO")
		manager.draw_cards(data.draw_count)

	# 7. Ganancia de Energía
	if data.energy_gain > 0 and target == manager.player_visual:
		manager.energy += data.energy_gain
		manager._update_energy_ui()
		status_flashed.emit("ENERGÍA: +" + str(data.energy_gain))
		effect_logged.emit("Ganas %d de ENERGÍA" % data.energy_gain, "INFO")
		ProgressionManager.add_stat("energy_gained_total", data.energy_gain)

	# 8. Poderes (Específico de Clea)
	if data.card_type == CardData.CardType.POWER and target == manager.player_visual:
		status_flashed.emit("PODER ACTIVO: " + data.card_name.to_upper())
		effect_logged.emit("Poder activado: " + data.card_name, "MADNESS")
		manager.active_powers.append({
			"data": data,
			"duration": data.duration
		})

func _is_valid_enemy_target(target: Object) -> bool:
	return is_instance_valid(target) and target is EnemyVisual and not target.is_queued_for_deletion()
