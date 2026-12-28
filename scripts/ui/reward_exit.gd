extends RefCounted
## Durante la salida se conserva la distribución del panel. Ningún control se oculta hasta el relevo.
const Motion = preload("res://scripts/ui/ritual/folio_motion.gd")

static func play(panel, chosen: CardVisual, pile: Control):
	var cards = panel.cards_container.get_children()
	var hint = panel.reward_hint
	var duration := .78 if chosen else .43
	var reverse = Motion.back(chosen) if chosen else null
	var target = Vector2.ZERO
	if chosen:
		chosen.z_index = 40
		reverse.hide()
		var dest = pile.get_global_transform_with_canvas() * (pile.size * .5) if pile else Vector2(105,970)
		target = panel.cards_container.get_global_transform_with_canvas().affine_inverse() * dest
	var origins = []
	for card in cards:
		origins.append(card.position)
		card.pivot_offset = card.size * .5
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if hint and hint.faces.has(card): hint.faces[card].focus(card == chosen, false, false)
	var frame = panel.results_panel.get_node_or_null("Firmamento")
	var tween = panel.create_tween()
	tween.tween_method(func(t: float):
		var fade = smoothstep(.04, .42 if chosen else .74, t)
		panel.skip_btn.modulate.a = 1. - fade
		if hint: hint.modulate.a = 1. - fade
		panel.title_label.modulate.a = 1. - fade
		panel.summary_label.modulate.a = 1. - fade
		var veil = smoothstep(.35 if chosen else .45, 1., t)
		panel.results_panel.self_modulate.a = 1. - veil
		if frame: frame.modulate.a = 1. - veil
		panel.color.a = .68 * (1. - veil)
		for i in cards.size():
			var card = cards[i]
			if card == chosen:
				var p = smoothstep(.26, 1., t)
				var rise = smoothstep(0., .23, t) * (1. - p)
				var arc = sin(PI * p)
				card.position = origins[i].lerp(target - card.pivot_offset, p) + Vector2(0., -26. * rise - 135. * arc)
				card.rotation = -.17 * arc
				var zoom = 1. + .055 * rise - .84 * p
				card.scale = Vector2(zoom * maxf(.018, absf(cos(PI * p))), zoom)
				reverse.visible = p >= .5
				card.modulate.a = 1. - smoothstep(.89, 1., p)
			else:
				var delay = .045 * i
				var p = smoothstep(delay, (.55 if chosen else .84) + delay, t)
				card.position = origins[i] + Vector2(0., p * (40. if chosen else 78.))
				card.scale = Vector2.ONE * (1. - .13 * p)
				card.rotation = .035 * (i - (cards.size()-1)*.5) * p
				card.modulate.a = 1. - p
		panel.modulate.a = 1. - smoothstep(.88,1.,t)
	,0.,1.,duration)
	if chosen:
		# La vuelta suena en el giro y el golpe de papel coincide con el pulso del mazo.
		tween.parallel().tween_callback(AudioManager.folio.bind("guardar")).set_delay(duration * .46)
	else:
		AudioManager.folio("pasar")
	await tween.finished
	if chosen and is_instance_valid(pile): Motion.pulse(pile)
