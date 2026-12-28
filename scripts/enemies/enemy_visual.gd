class_name EnemyVisual
extends Control

# --- Señales ---
signal health_changed(new_health: int, max_health: int)
signal death
signal intent_tooltip_requested(text: String)
signal tooltip_dismissed
signal targeted
signal untargeted
signal status_tooltip_requested(type: String, value: int, pos: Vector2)

# --- Referencias a nodos ---
@onready var intent_container: HBoxContainer = $IntentContainer
@onready var sprite: TextureRect = $VisualVBox/SpriteContainer/Sprite
@onready var sprite_container: Control = $VisualVBox/SpriteContainer
@onready var intent_icon: Label = $IntentContainer/IntentIcon
@onready var intent_value: Label = $IntentContainer/IntentValue
@onready var murmur_label: Label = $MurmurLabel
@onready var detection_area: Area2D = $DetectionArea
@onready var status_container: HBoxContainer = %StatusContainer
@onready var health_bar_ui: HealthBarUI = $VisualVBox/HealthBarUI
@onready var enemy_name_label: Label = $EnemyNameLabel
@onready var anim_player: AnimationPlayer = $AnimationPlayer

const STATUS_ICON_SCENE = preload("res://scenes/ui/components/status_icon.tscn")
const POPUP_SCENE = "res://scenes/ui/components/damage_popup.tscn"

# --- Datos y Estado ---
@export var enemy_data: EnemyData:
	set(value):
		enemy_data = value
		if is_inside_tree() and enemy_data != null:
			_setup_enemy()

var current_health: int
var current_intention_index: int = 0
var is_targeted: bool = false
var vulnerable_turns: int = 0
var weak_turns: int = 0
var stun_turns: int = 0
var strength: int = 0
var block: int = 0
var phase_two_active := false
var is_downed := false
var returns_used := 0
var _dying := false
var _uses_medallion := false
var mechanic_label: Label
var phase_label: Label
var _name_hover_count: int = 0
var _name_tween: Tween
var _original_name: String = ""
var fallback_portrait: PanelContainer
var _glitch_timer: Timer

# --- Métodos de Ciclo de Vida ---

func _ready() -> void:
	if enemy_data:
		_setup_enemy()
	murmur_label.modulate.a = 0 # Oculto por defecto
	_setup_intent_hover()
	_setup_health_hover()
	_setup_glitch_timer()
	_apply_ritual_presentation()
	play_idle()

func _setup_glitch_timer() -> void:
	_glitch_timer = Timer.new()
	_glitch_timer.wait_time = 0.5
	_glitch_timer.autostart = true
	_glitch_timer.timeout.connect(_on_glitch_timeout)
	add_child(_glitch_timer)

func _on_glitch_timeout() -> void:
	# Los identificadores de objetivos permanecen legibles incluso en Locura.
	if is_instance_valid(enemy_name_label): enemy_name_label.text = _original_name

# --- Métodos de Animación y Feedback ---

func play_idle() -> void:
	anim_player.play("idle")

func play_attack() -> void:
	anim_player.play("attack")

func play_hurt() -> void:
	anim_player.play("hurt")

func play_buff() -> void:
	anim_player.play("buff")

## Spawns a floating popup. Type matches DamagePopup.Type enum.
func show_hit_feedback(blocked: int, health_lost: int) -> void:
	HitFeedback.spawn(self, blocked, health_lost)

func spawn_popup(amount: int, type: int, is_crit: bool = false) -> void:
	if RunState.letania:
		DamagePopup.anunciar(self,amount,type)
		return
	var popup = load(POPUP_SCENE).instantiate()
	add_child(popup)
	# Posicionar sobre el enemigo
	popup.position = Vector2(size.x / 2 - 50, -60)
	popup.display(amount, type, is_crit)

func _highlight(enabled: bool) -> void:
	var tween = create_tween()
	if enabled:
		targeted.emit()
		tween.tween_property(sprite, "modulate", Color(1.5, 1.5, 1.5), 0.1)
		tween.parallel().tween_property(sprite, "scale", Vector2(1.05, 1.05), 0.1)
	else:
		untargeted.emit()
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
		tween.parallel().tween_property(sprite, "scale", Vector2.ONE, 0.1)

func _highlight_invalid(enabled: bool) -> void:
	var tween = create_tween()
	if enabled:
		tween.tween_property(sprite, "modulate", Color(1.7, 0.25, 0.2), 0.1)
		tween.parallel().tween_property(sprite, "scale", Vector2(0.97, 0.97), 0.1)
	else:
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
		tween.parallel().tween_property(sprite, "scale", Vector2.ONE, 0.1)

# --- Métodos de Interacción ---

func _setup_intent_hover() -> void:
	intent_container.mouse_entered.connect(_on_intent_mouse_entered)
	intent_container.mouse_exited.connect(_on_intent_mouse_exited)

func _setup_health_hover() -> void:
	health_bar_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	sprite_container.mouse_filter = Control.MOUSE_FILTER_STOP
	health_bar_ui.mouse_entered.connect(_on_name_hover_entered)
	health_bar_ui.mouse_exited.connect(_on_name_hover_exited)
	sprite_container.mouse_entered.connect(_on_name_hover_entered)
	sprite_container.mouse_exited.connect(_on_name_hover_exited)

func _on_name_hover_entered() -> void:
	_name_hover_count += 1
	_show_enemy_name(true)

func _on_name_hover_exited() -> void:
	_name_hover_count = max(0, _name_hover_count - 1)
	if _name_hover_count == 0:
		_show_enemy_name(false)

func _show_enemy_name(_show: bool) -> void:
	enemy_name_label.show()
	enemy_name_label.modulate.a = 1.0

func _on_intent_mouse_entered() -> void:
	var intent = active_intention()
	if not intent.is_empty():
		var text = get_intent_description(intent)
		if vulnerable_turns > 0:
			text += " [VULNERABLE: " + str(vulnerable_turns) + " turnos]"
		if weak_turns > 0:
			text += " [DÉBIL: " + str(weak_turns) + " turnos]"
		intent_tooltip_requested.emit(text)

func _on_intent_mouse_exited() -> void:
	tooltip_dismissed.emit()

# --- Lógica de Combate ---

func _setup_enemy() -> void:
	if not is_instance_valid(health_bar_ui) or not is_instance_valid(enemy_name_label):
		await get_tree().process_frame
	
	phase_two_active = false
	is_downed = false
	returns_used = 0
	_dying = false
	current_health = enemy_data.max_health
	if is_instance_valid(health_bar_ui):
		health_bar_ui.setup(current_health, enemy_data.max_health, 0)
	if is_instance_valid(enemy_name_label):
		_original_name = enemy_data.enemy_name.to_upper()
		enemy_name_label.text = _original_name
		BattleRitualLayout.place(enemy_name_label,Rect2(0,0,300,32))
		enemy_name_label.size = Vector2(280, 28)
		enemy_name_label.add_theme_font_size_override("font_size", 16 if _original_name.length() > 22 else 19)
		enemy_name_label.add_theme_font_override("font",RitualDesign.heading_font())
		enemy_name_label.visible = true
		enemy_name_label.modulate.a = 1.0
	_update_intention_ui()
	_update_status_ui()
	if is_instance_valid(sprite):
		sprite.texture = enemy_data.art_texture
		sprite.flip_h = enemy_data.art_faces_right
		sprite.self_modulate = Color.WHITE
		_sync_fallback_portrait()
		_update_phase_display()

func _sync_fallback_portrait() -> void:
	if not is_instance_valid(fallback_portrait):
		fallback_portrait = PanelContainer.new()
		fallback_portrait.name = "FallbackPortrait"
		fallback_portrait.theme = preload("res://resources/ui/end_screen_theme.tres")
		fallback_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.add_child(fallback_portrait)
		fallback_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var content := VBoxContainer.new()
		content.name = "VBoxContainer"
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fallback_portrait.add_child(content)
		var glyph := Label.new()
		glyph.text = "◈"
		glyph.theme_type_variation = "Heading"
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(glyph)
		var role := Label.new()
		role.name = "Role"
		role.theme_type_variation = "Muted"
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		role.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(role)
	var role: Label = fallback_portrait.get_node("VBoxContainer/Role")
	role.text = "JEFE" if enemy_data.phase_two_health_ratio > 0 else ("ESBIRRO" if enemy_data.resource_path.contains("minion_") else "ENEMIGO")
	fallback_portrait.visible = enemy_data.art_texture == null

func take_damage(amount: int, ignore_block: bool = false, apply_vulnerability: bool = true) -> int:
	if current_health <= 0 or _dying: return 0
	if enemy_data.shield_penitent:
		if amount > 0:
			apply_strength(1)
			_update_intention_ui()
			spawn_popup(1, DamagePopup.Type.BUFF)
			AudioManager.play("shield_gain")
		return 0
	return _receive_damage(amount,ignore_block,apply_vulnerability)

## Única vía de daño del Penitente: el escudo del jugador absorbe su propio golpe.
func suffer_shield_recoil(amount: int) -> int:
	if not enemy_data.shield_penitent or current_health <= 0: return 0
	return _receive_damage(amount,true,false)

func _receive_damage(amount: int, ignore_block: bool, apply_vulnerability: bool) -> int:
	var damage := DamageRules.attack(amount, 0, false, 1.0, apply_vulnerability and vulnerable_turns > 0)
	var result := DamageRules.hit(damage, block, current_health, ignore_block)
	block = result.block
	current_health = result.health
	if current_health <= 0 and not is_downed and returns_used < enemy_data.second_wind:
		current_health = 1
		returns_used += 1
		is_downed = true
		block = 0
		stun_turns = 0
		result.lost = maxi(0,result.lost-1)
		_update_intention_ui()
	_update_status_ui()
	health_bar_ui.update_block(block)
	health_bar_ui.update_health(current_health)
	health_changed.emit(current_health, enemy_data.max_health)
	if current_health <= 0:
		_perform_death_sequence()
	return result.lost

## El escudo dura hasta que este enemigo vuelve a actuar, no hasta que lo gana.
func start_turn() -> void:
	set_block(0)


func _perform_death_sequence() -> void:
	if _dying: return
	_dying = true
	if is_instance_valid(mechanic_label): mechanic_label.hide()
	# Bloquear interacciones y ocultar UI de intención
	if is_instance_valid(phase_label): phase_label.hide()
	intent_container.hide()
	status_container.hide()
	health_bar_ui.hide()
	
	# Animación de muerte: desvanecimiento, rotación y encogimiento
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_property(sprite, "modulate", Color.DARK_RED, 0.2)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.8)
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.8)
	tween.tween_property(sprite, "rotation", randf_range(-PI/2, PI/2), 0.8)
	
	# Efecto de sacudida final
	var shake = create_tween()
	for i in range(10):
		shake.tween_property(sprite, "position", Vector2(randf_range(-10, 10), randf_range(-10, 10)), 0.04)
	
	await tween.finished
	death.emit()
	queue_free()

func apply_vulnerable(turns: int) -> void:
	vulnerable_turns += turns
	_update_status_ui()
	_update_intention_ui()

func apply_weak(turns: int) -> void:
	weak_turns += turns
	_update_status_ui()
	_update_intention_ui()

func apply_strength(amount: int) -> void:
	strength += amount
	_update_status_ui()

func set_block(amount: int) -> void:
	block = amount
	health_bar_ui.update_block(block)
	_update_status_ui()

func _update_status_ui() -> void:
	if not status_container: return
	for child in status_container.get_children():
		child.queue_free()
	
	if strength > 0:
		_add_status_icon("strength", "💪", strength, Color(1.0, 0.4, 0.4))
	if block > 0 and not health_bar_ui.ritual_style:
		_add_status_icon("block", "🛡️", block, Color(0.3, 0.6, 1.0))
	if vulnerable_turns > 0:
		_add_status_icon("vulnerable", "💀", vulnerable_turns, Color(0.9, 0.3, 0.3))
	if weak_turns > 0:
		_add_status_icon("weak", "📉", weak_turns, Color(0.6, 0.6, 0.6))

func _add_status_icon(type: String, icon: String, value: int, color: Color) -> void:
	var status_inst = STATUS_ICON_SCENE.instantiate()
	status_container.add_child(status_inst)
	status_inst.setup(type, icon, value, color)
	status_inst.tooltip_requested.connect(func(t, v, p): status_tooltip_requested.emit(t, v, p))
	status_inst.tooltip_dismissed.connect(func(): tooltip_dismissed.emit())

var damage_multiplier: float = 1.0
var target_vulnerable: bool = false
var target_block: int = 0
var target_health: int = 50
var _last_murmur_index: int = -1

func set_damage_context(multiplier: float, vulnerable: bool, player_block: int, player_health: int) -> void:
	damage_multiplier = multiplier
	target_vulnerable = vulnerable
	target_block = player_block
	target_health = player_health
	_update_intention_ui()

func get_intent_value(intent: Dictionary) -> int:
	if stun_turns>0:return 0
	return _base_value(intent)+int(intent.get("echo",0))

func _base_value(intent: Dictionary) -> int:
	if stun_turns > 0: return 0
	match intent.get("type", ""):
		"ATTACK", "ATTACK_DEBUFF", "ATTACK_IGNORE_BLOCK", "ATTACK_MULTI", "ATTACK_DRAIN":
			return DamageRules.attack(intent.value, strength, weak_turns > 0, damage_multiplier, target_vulnerable)
		"SANITY_DAMAGE", "SANITY_ATTACK":
			return int(intent.value * damage_multiplier)
	return intent.get("value", 0)

func get_intent_description(intent: Dictionary) -> String:
	var value := get_intent_value(intent)
	var text: String = intent.get("name", "Intención") + ": "
	if stun_turns > 0: return text + "No puede actuar este turno."
	match intent.get("type", ""):
		"ATTACK", "ATTACK_DEBUFF", "ATTACK_IGNORE_BLOCK", "ATTACK_MULTI", "ATTACK_DRAIN":
			var ignores: bool = intent.type == "ATTACK_IGNORE_BLOCK"
			var hits: int = clampi(int(intent.get("hits",1)),1,4) if intent.type == "ATTACK_MULTI" else 1
			var remaining_block := target_block
			var remaining_health := target_health
			var blocked := 0
			var lost := 0
			for i in hits:
				var result := DamageRules.incoming(value,remaining_block,remaining_health,ignores,DamageRules.intent_pierce(intent))
				remaining_block = result.block
				remaining_health = result.health
				blocked += result.blocked
				lost += result.lost
			text += "%d golpes de %d de daño." % [hits,value] if hits>1 else "%d de daño." % value
			if blocked>0: text += " Bloqueo total." if lost==0 else " Bloqueo: %d · El objetivo pierde %d de vida." % [blocked,lost]
			if intent.type == "ATTACK_DRAIN": text += " Recupera hasta %d de vida, solo por daño que atraviese el Bloqueo." % mini(int(intent.get("heal",value)),value)
			if ignores: text += " IGNORA BLOQUEO."
			elif DamageRules.intent_pierce(intent) > 0: text += " Perforación · %d de daño de cada golpe atraviesan el Bloqueo." % DamageRules.intent_pierce(intent)
			if enemy_data.shield_penitent: text += " El Bloqueo devuelve el daño absorbido."

		"SANITY_DAMAGE", "SANITY_ATTACK":
			text += "El objetivo pierde %d de Cordura y conserva su vida y su Bloqueo." % value
		_:
			text += intent.get("description", "")
	if intent.get("vulnerable", 0) > 0: text += " Aplica %d de Vulnerable." % intent.vulnerable
	if intent.get("weak", 0) > 0: text += " Aplica %d de Débil." % intent.weak
	if damage_multiplier > 1.0: text += " Multiplicador de fase: ×%.1f." % damage_multiplier
	if not enemy_data.tactical_hint.is_empty(): text += "\n" + enemy_data.combat_role + " · " + enemy_data.tactical_hint
	return text

var choir52
func active_intention() -> Dictionary:
	var original:=_base_intent()
	if choir52:return choir52.order(original)
	return original

func _base_intent() -> Dictionary:
	if is_downed:
		return {"type":"REVIVE_SELF","name":"Volver del polvo","value":ceili(enemy_data.max_health*0.35),"description":"Se levanta con un 35% de su vida. Remátalo con otro ataque antes de que actúe."}
	return enemy_data.get_intention(current_intention_index,phase_two_active)

func rise_from_dust() -> bool:
	if not is_downed or current_health <= 0: return false
	is_downed = false
	current_health = maxi(1,ceili(enemy_data.max_health*0.35))
	current_intention_index = 0
	health_bar_ui.update_health(current_health)
	_update_intention_ui()
	health_changed.emit(current_health,enemy_data.max_health)
	return true

func _update_mechanic_display() -> void:
	if not enemy_data or not is_node_ready(): return
	if not is_instance_valid(mechanic_label):
		mechanic_label = Label.new();mechanic_label.name = "MechanicLabel"
		mechanic_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mechanic_label.position = Vector2(0,-20);mechanic_label.size = Vector2(300,20)
		mechanic_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mechanic_label.add_theme_font_size_override("font_size",12)
		add_child(mechanic_label)
	if enemy_data.phase_two_health_ratio <= 0: sprite.self_modulate = Color(.65,.5,.65) if is_downed else Color.WHITE
	mechanic_label.text = ""
	mechanic_label.add_theme_color_override("font_color",CombatPalette.SECONDARY)
	if enemy_data.shield_penitent:
		mechanic_label.text = "INMUNE · EL BLOQUEO LO HIERE · ATACAR: +1 FUE"
		mechanic_label.add_theme_font_size_override("font_size",11)
		mechanic_label.add_theme_color_override("font_color",CombatPalette.STRENGTH)
	elif is_downed:
		mechanic_label.text = "REMATAR · 1 VIDA · VA A REVIVIR"
		mechanic_label.add_theme_color_override("font_color",CombatPalette.DAMAGE)
	elif enemy_data.second_wind > returns_used: mechanic_label.text = "RETORNO · REVIVE UNA VEZ"
	elif enemy_data.combat_role == "Oficiante": mechanic_label.text = "LEVANTA A LOS CAÍDOS"
	elif enemy_data.combat_role == "Custodio": mechanic_label.text = "PROTEGE A SUS ALIADOS"
	mechanic_label.visible = not mechanic_label.text.is_empty() and current_health > 0


func activate_phase_two() -> void:
	if phase_two_active: return
	phase_two_active = true
	current_intention_index = 0
	_last_murmur_index = -1
	_update_intention_ui()

func _update_phase_display() -> void:
	if not is_instance_valid(phase_label):
		phase_label = RitualDesign.label("",13,RitualDesign.GOLD)
		phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(phase_label)
		BattleRitualLayout.place(phase_label,Rect2(0,-29,300,24))
	phase_label.visible = enemy_data.phase_two_health_ratio > 0
	if phase_label.visible:
		phase_label.text = "FASE II · DESESPERACIÓN" if phase_two_active else "FASE I · EL CORO"
		phase_label.add_theme_color_override("font_color",RitualDesign.BLOOD if phase_two_active else RitualDesign.GOLD)
		var tint := Color(1,.79,.64) if phase_two_active else Color.WHITE
		sprite.self_modulate = tint
		if is_instance_valid(fallback_portrait): fallback_portrait.self_modulate = tint

func _update_intention_ui() -> void:
	if enemy_data and is_node_ready(): _update_phase_display()
	if not is_instance_valid(intent_value) or not enemy_data: return
	_update_mechanic_display()
	var intent := active_intention()
	if intent.is_empty(): return
	match intent.type:
		"ATTACK", "ATTACK_DEBUFF" when DamageRules.intent_pierce(intent) > 0: intent_icon.text = "↯"
		"ATTACK", "ATTACK_DEBUFF": intent_icon.text = "ATAQUE"
		"ATTACK_IGNORE_BLOCK": intent_icon.text = "↯"
		"ATTACK_MULTI": intent_icon.text = "RÁFAGA"
		"ATTACK_DRAIN": intent_icon.text = "DRENA"
		"DEBUFF": intent_icon.text = "VULNERABLE"
		"DEBUFF_WEAK": intent_icon.text = "DÉBIL"
		"BUFF": intent_icon.text = "FUERZA"
		"BLOCK", "SUMMON_AND_BLOCK": intent_icon.text = "BLOQUEO"
		"SANITY_DAMAGE", "SANITY_ATTACK": intent_icon.text = "CORDURA"
		"REVIVE_SELF": intent_icon.text = "REVIVIR"
		"REANIMATE": intent_icon.text = "ALZAR / CURAR"
		"GUARD_ALL": intent_icon.text = "BLOQUEO ALIADO"
	var color := CombatPalette.intention(intent.type)
	intent_icon.add_theme_color_override("font_color",color)
	intent_value.add_theme_color_override("font_color",color)
	if stun_turns > 0: intent_icon.text = "⊘"
	var value := get_intent_value(intent)
	intent_value.text = "%d × %d" % [clampi(int(intent.get("hits",1)),1,4),value] if intent.type == "ATTACK_MULTI" else str(value)
	if intent.type == "REANIMATE" and stun_turns <= 0: intent_value.text = "35%% / %d" % value
	if not intent.get("murmur", "").is_empty() and _last_murmur_index != current_intention_index:
		_last_murmur_index = current_intention_index
		_show_murmur(intent.murmur)

func _show_murmur(text: String) -> void:
	murmur_label.text = text
	var tween = create_tween()
	tween.tween_property(murmur_label, "modulate:a", 1.0, 0.5)
	tween.tween_interval(2.0)
	tween.tween_property(murmur_label, "modulate:a", 0.0, 1.0)

func advance_turn() -> void:
	if vulnerable_turns > 0:
		vulnerable_turns -= 1
	if weak_turns > 0:
		weak_turns -= 1
	_update_status_ui()
	if choir52 and choir52.ahead:choir52.sequence.advance()
	current_intention_index += 1
	_update_intention_ui()

## Lectura ya presenta la intención y su ayuda. Conservar el modelo para los cálculos.
func use_intent_medallion() -> void:
	_uses_medallion = true
	intent_container.hide()
	$IntentPlate.hide()

## Refreshes the intent and status displays without changing any state.
## Called after directly setting state variables during a combat restore.
func refresh_display() -> void:
	sprite.position = Vector2.ZERO
	health_bar_ui.position = Vector2.ZERO
	intent_container.visible = not _uses_medallion
	status_container.show()
	health_bar_ui.show()
	_name_hover_count = 0
	enemy_name_label.visible = true
	enemy_name_label.modulate.a = 1.0
	enemy_name_label.position.y = 0.0
	health_bar_ui.update_health(current_health)
	health_bar_ui.update_block(block)
	_update_intention_ui()
	_update_status_ui()

## Estado mecánico completo para guardar sin repetir animaciones ni efectos.
func capture_state() -> Dictionary:
	return {
		"data": enemy_data, "hp": current_health, "max_hp":enemy_data.max_health,"block": block,
		"phase_two":phase_two_active,"downed":is_downed,"returns_used":returns_used,
		"strength": strength, "vulnerable": vulnerable_turns, "weak": weak_turns,
		"stun": stun_turns, "intent": current_intention_index, "position": position, "scale": scale
	}

func restore_state(state: Dictionary) -> void:
	if state.get("data") is EnemyData:
		enemy_data = state["data"]
	# Los snapshots anteriores a las fases pertenecían al jefe de 125 HP.
	var saved_max := int(state.get("max_hp",125 if enemy_data.phase_two_health_ratio > 0 else enemy_data.max_health))
	if saved_max != enemy_data.max_health:
		enemy_data = enemy_data.duplicate()
		enemy_data.max_health = saved_max
	current_health = state.get("hp", enemy_data.max_health)
	phase_two_active = bool(state.get("phase_two",enemy_data.phase_two_health_ratio > 0 and current_health > 0 and float(current_health)/enemy_data.max_health <= enemy_data.phase_two_health_ratio))
	is_downed = state.get("downed",false)
	returns_used = state.get("returns_used",0)
	block = state.get("block", 0)
	strength = state.get("strength", 0)
	vulnerable_turns = state.get("vulnerable", 0)
	weak_turns = state.get("weak", 0)
	current_intention_index = state.get("intent", 0)
	stun_turns = state.get("stun", 0)
	position = state.get("position", position)
	scale = state.get("scale", scale)
	health_bar_ui.setup(current_health,enemy_data.max_health,block)
	visible = current_health > 0
	refresh_display()

func _apply_ritual_presentation() -> void:
	theme = RitualDesign.get_theme()
	custom_minimum_size = Vector2(300,440)
	health_bar_ui.apply_ritual_style()
	var plate := Panel.new()
	plate.name = "IntentPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel",RitualDesign.box(RitualDesign.STONE,RitualDesign.BRONZE,1,0))
	add_child(plate)
	move_child(plate,0)
	BattleRitualLayout.place(plate,Rect2(10,36,280,46))
	BattleRitualLayout.place(intent_container,Rect2(12,36,276,46))
	intent_container.add_theme_constant_override("separation",10)
	intent_icon.add_theme_font_size_override("font_size",13)
	intent_icon.add_theme_color_override("font_color",CombatPalette.intention(active_intention().type) if enemy_data else RitualDesign.IVORY)
	intent_value.add_theme_font_size_override("font_size",24)
	intent_value.add_theme_color_override("font_color",CombatPalette.intention(active_intention().type) if enemy_data else RitualDesign.IVORY)
	var body: VBoxContainer = get_node("VisualVBox")
	BattleRitualLayout.place(body,Rect2(30,96,240,340))
	sprite_container.custom_minimum_size = Vector2(240,240)
	BattleRitualLayout.place(sprite,Rect2(0,0,240,240))
	sprite.pivot_offset = Vector2(120,120)
	murmur_label.hide()
	var shape: CollisionShape2D = detection_area.get_node("CollisionShape2D")
	shape.shape = shape.shape.duplicate()
	shape.shape.size = Vector2(260,400)
	detection_area.position = Vector2(150,220)

func heal(amount: int) -> int:
	var restored: int = mini(maxi(amount,0),enemy_data.max_health-current_health)
	if restored <= 0: return 0
	current_health += restored
	health_bar_ui.update_health(current_health)
	spawn_popup(restored,DamagePopup.Type.HEAL)
	health_changed.emit(current_health,enemy_data.max_health)
	return restored
