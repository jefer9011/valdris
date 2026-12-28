extends VBoxContainer
## Pistas de recompensa del Anillo Verde. Solo lee el estado de la expedición.
var ui: Control
var heading: Label
var line: RichTextLabel
var vista
var referencias:Dictionary={}
var catalogo:Dictionary={}
var izquierda:=true
var deck: Array = []
var sanity: int
var school := -1
var hovered: Control
var focused: Control
var faces := {}

func mount(panel):
	ui = panel
	ui.rewards_vbox.add_child(self)
	ui.rewards_vbox.move_child(self, ui.reward_status.get_index())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 3)
	heading = RitualDesign.label("", 22, Color("edc47f"), true)
	line = RichTextLabel.new()
	line.bbcode_enabled=true
	line.fit_content=true
	line.scroll_active=false
	line.add_theme_font_override("normal_font",ThemeDB.fallback_font)
	line.add_theme_font_size_override("normal_font_size",23)
	line.add_theme_color_override("default_color",Color("f3e8d5"))
	for label in [heading, line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	vista=preload("res://scripts/ui/ritual/carta_citada.gd").crear(self)
	line.mouse_filter=Control.MOUSE_FILTER_STOP
	line.meta_hover_started.connect(func(id):vista.mostrar(referencias.get(id),izquierda))
	line.meta_hover_ended.connect(func(_id):vista.retirar())
	line.meta_clicked.connect(func(id):vista.mostrar(referencias.get(id),izquierda))
	line.mouse_exited.connect(vista.retirar)
	_watch(ui.skip_btn)

func _watch(item: Control):
	item.gui_input.connect(_move.bind(item))
	item.mouse_entered.connect(_enter.bind(item, true))
	item.mouse_exited.connect(_leave.bind(item, true))
	item.focus_entered.connect(_enter.bind(item, false))
	item.focus_exited.connect(_leave.bind(item, false))

func offer():
	deck.clear()
	catalogo.clear()
	for card in RunState.current_deck:
		deck.append(card.id)
		catalogo[card.id]=card
	var vows = RunState.run_metrics.get("initial_vows", [])
	school = int(vows[0]) if vows.size() == 1 else -1
	var combat = ui.get_parent()
	while combat and not combat.has_method("save_combat_state"):
		combat = combat.get_parent()
	sanity = combat.sanity_manager.current_sanity if combat else RunState.player_current_sanity
	hovered = null
	focused = null
	faces.clear()
	for card in ui.cards_container.get_children():
		card.set_meta("reward_audio", true)
		catalogo[card.base_card_data.id]=card.base_card_data
		_watch(card)
		if card.base_card_data.uses_folio() and DisplayServer.get_name() != "headless":
			faces[card] = preload("res://scripts/ui/relic_hover.gd").new()
			faces[card].mount(card)
	show()
	_refresh()

func _enter(item, mouse):
	if mouse:
		hovered = item
	else:
		focused = item
		hovered = null
	if item != ui.skip_btn and item.base_card_data:
		# El foco inicial ya tiene el sonido de la oferta.
		if not ui._navigation_started and not ui.selected_card and ui.modulate.a > .8:
			if not faces.has(item) or not faces[item].active:
				AudioManager.folio("roce")
	_refresh()

func _leave(item, mouse):
	if mouse and hovered == item:
		vista.retirar()
		hovered = null
		_highlight(null)
		return # Mantener el enlace mientras el ratón baja al texto.
	if not mouse and focused == item: focused = null
	_refresh()

func _move(event, item):
	if not event is InputEventMouseMotion or not visible or ui.selected_card: return
	if event.relative.is_zero_approx(): return
	if hovered != item: _enter(item,true)
	if faces.has(item): faces[item].point(event.position)

func _highlight(item):
	if item == ui.skip_btn: item = null
	for card in faces:
		if is_instance_valid(card):
			faces[card].focus(card == item, item != null and card != item, card == hovered)

func _refresh():
	if not visible or ui.selected_card or ui._navigation_started: return
	var item = hovered if is_instance_valid(hovered) else focused
	_highlight(item)
	vista.retirar()
	referencias.clear()
	if not is_instance_valid(item):
		heading.text = "Tu mazo   ·   %d cartas" % deck.size()
		line.text = "Señala una carta o «Continuar sin carta» para comparar."
		return
	if item == ui.skip_btn:
		heading.text = "Tu mazo   ·   %d cartas" % deck.size()
		_explicar(pass_hint(),"")
		return
	var card = item.base_card_data
	if not card: return
	var n = deck.count(card.id)
	var price = 8 if item.get_index() == 3 else 0
	var copies = "Nueva en el mazo" if n == 0 else "Copia %d" % (n + 1)
	heading.text = "%s   ·   %s" % [card.card_name, copies]
	if price:
		heading.text += "   ·   8 de Cordura"
	izquierda=item.get_global_rect().get_center().x>=get_viewport_rect().size.x*.5
	_explicar(hint(card.id,sanity-price) if sanity>=price else "Necesitas 8 de Cordura para tomar esta carta.",card.id)

func _explicar(texto:String,actual:String):
	var claves:Dictionary={}
	for id in catalogo:
		if id==actual:continue
		var nombre:String=catalogo[id].card_name
		claves[nombre]=id
		if id in ["bv_juicio","bv_voto","bv_diezmo","bv_pira","bv_rito","bv_voz","bv_hilo","bv_egida"]:
			claves[nombre.get_slice(" ",0)]=id
	var nombres=claves.keys()
	nombres.sort_custom(func(a,b):return a.length()>b.length())
	var resultado:=""
	var inicio:=0
	if not nombres.is_empty():
		var patron=RegEx.create_from_string("(?<![\\p{L}])("+"|".join(nombres.map(func(n):return "\\Q"+n+"\\E"))+")(?![\\p{L}])")
		for hit in patron.search_all(texto):
			var id=claves[hit.get_string()]
			referencias[id]=catalogo[id]
			resultado+=KeywordRegistry.rich(texto.substr(inicio,hit.get_start()-inicio))
			resultado+="[url=%s][color=#ffdc92]%s[/color][/url]"%[id,catalogo[id].card_name]
			inicio=hit.get_end()
	line.text=resultado+KeywordRegistry.rich(texto.substr(inicio))
	if not referencias.is_empty():
		var pads:=Input.get_connected_joypads()
		var tecla:String=preload("res://scripts/ui/foco_archivo.gd").nombres(pads[0])[3] if not pads.is_empty() else "Y"
		heading.text+="    ·    Ver carta   ⇧ / "+tecla

func _input(e:InputEvent):
	if not is_visible_in_tree() or referencias.is_empty():return
	if (e is InputEventKey and e.keycode==KEY_SHIFT and not e.echo) or (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_Y):
		if e.pressed:vista.mostrar(referencias.values()[0],izquierda)
		else:vista.retirar()
		get_viewport().set_input_as_handled()

func pass_hint():
	return "Si pasas, tu mazo conserva sus %d cartas." % deck.size()

func hint(id, mind):
	match id:
		"bv_voto":
			return "Voto gana Luz antes de curar la Cordura. Con tres cargas recuperas 6."
		"bv_juicio":
			if "bv_voto" in deck:
				return "Voto del alba da Luz. Juicio inflige 5 de daño sin Luz y 20 con tres cargas."
			return "Sin Luz inflige 5 de daño. Con tres cargas llega a 20."
		"bv_cilicio":
			return "Si solo te queda 1 de vida, Cilicio no da Bloqueo. Aún robas una carta."
		"bv_diezmo":
			return "Cada punto de vida perdido deja una Herida. Diezmo consume hasta seis de una vez."
		"bv_rito":
			return "La carta de la derecha queda fuera del combate. Juégala antes si aún la necesitas."
		"bv_pira":
			return "Sin cartas agotadas inflige 6 de daño. Con tres llega a 15."
		"bv_hilo":
			if mind < 25: return "Con %d de Cordura, Hilo da 7 de Bloqueo y recupera 8. Desde 25 pierdes 16." % mind
			return "Con %d de Cordura, Hilo te deja en %d. Por debajo de 25 recupera 8." % [mind, mind-16]
		"bv_voz":
			if mind > 0 and mind < 25:
				return "Entre 1 y 24 de Cordura, Voz inflige 10 de daño y evita el próximo Impulso."
			return "Voz inflige 8 de daño entre 25 y 49 de Cordura. Entre 1 y 24 inflige 10 y evita el Impulso."
		"bv_contricion":
			return "Usa primero la carta de la derecha si quieres evitar descartarla al robar dos."
		"bv_absolucion", "bv_cera", "bv_plegaria":
			return "La Luz se conserva entre turnos del combate. Puedes guardar hasta tres cargas."
		"bv_bronce":
			return "Si ya tienes Bloqueo, ganas 10 en lugar de 6."
		"bv_vigilia":
			return "Hasta 8 de Bloqueo sobrante pueden protegerte al comienzo del siguiente turno."
		"bv_mandamiento": return "Mira la intención del enemigo. Durante Atar o Tajo, el daño sube de 11 a 20."
		"bv_medida":
			match school:
				0: return "Iguala el golpe. Un Bloqueo perfecto te da 1 de Luz, hasta 3."
				1: return "Iguala el golpe. Un Bloqueo perfecto te da 1 Herida sin pagar vida."
				2: return "Un Bloqueo perfecto abarata la próxima carta manual que cueste Energía y Cordura."
				3: return "Un Bloqueo perfecto resta 4 de Cordura entre 20 y 32. Fuera de ese tramo recuperas 4."
			return "Ajusta el Bloqueo para absorber un impacto sin que sobre defensa."
		"bv_replica": return "Tras un Bloqueo perfecto en el turno enemigo, Réplica pasa de 6 a 12 de daño."
		"bv_quiebre": return "Con la marca de Bloqueo perfecto, usa Quiebre antes de otro ataque para aprovechar Vulnerable."
		"bv_retorno": return "Prepara un Bloqueo perfecto este turno. Dos Filos de retorno no duplican la respuesta."
		"bv_segunda": return "Cubre todo el primer impacto de una ráfaga para ganar 3 de Bloqueo contra los siguientes."
		"bv_ceder": return "Si te sobra defensa, retira 1 o 2 de Bloqueo para igualar el golpe."
		"bv_egida":
			return "Cada punto de Bloqueo suma 1 de daño hasta 12. Incluso si tienes más, lo gastas todo."
		"bv_represalia": return "Cuenta lo que absorbiste el turno anterior. Ganar Bloqueo ahora no aumenta este golpe."
	return "Si la tomas, tu mazo tendrá %d cartas." % (deck.size()+1)
