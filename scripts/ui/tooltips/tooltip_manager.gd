extends CanvasLayer
const T = preload("res://scripts/ui/theme/ui_tokens.gd")
const PANEL = preload("res://scenes/ui/tooltips/tooltip_panel.tscn")
const Columna = preload("res://scripts/ui/tooltips/columna_carta.gd")
var columna: Columna
var anchor:Control
var data:TooltipData
var panels:Array[Control] = []
var elapsed := 0.0
var blocked:Array[Rect2] = []
var expanded := false
var pending := false
var fades:Dictionary = {}

func _ready():
	layer = 100
	set_process(false)

func request(node:Control, info:TooltipData, exclusions:Array[Rect2]=[]) -> void:
	dismiss()
	anchor = node
	_iluminar(info, true)
	data = info
	blocked = exclusions
	elapsed = 0
	expanded = false
	set_process(true)

func dismiss(source:Control=null):
	if source != null and source != anchor: return
	set_process(false)
	if data: _iluminar(data, false)
	data = null
	anchor = null
	pending = false
	if columna:
		_retirar(columna, T.CARD_EXIT_FADE if MapRitualDesign.motion_enabled else T.FADE_OUT_DURATION)
		columna = null
	else:
		for panel in panels: _retirar(panel, T.FADE_OUT_DURATION)
	panels.clear()
	fades.clear()

# Solo el dibujo del rival recibe luz. Los rótulos y el escenario conservan su color.
func _iluminar(info: TooltipData, encender: bool):
	var figura := info.figura
	if not is_instance_valid(figura): return
	if info.sabueso >= 0:
		figura.set("foco_sabueso", info.sabueso if encender else -1)
		return
	if figura.has_meta("fundido_intencion"):
		var anterior: Tween = figura.get_meta("fundido_intencion")
		anterior.kill()
	if not figura.has_meta("color_intencion"):
		figura.set_meta("color_intencion", figura.self_modulate)
	var base: Color = figura.get_meta("color_intencion")
	var destino := base * Color(1.135, 1.092, 1.038) if encender else base
	var fundido := figura.create_tween()
	figura.set_meta("fundido_intencion", fundido)
	var tiempo := .15 if MapRitualDesign.motion_enabled else 0.
	for canal in ["r","g","b"]:
		fundido.parallel().tween_property(figura, "self_modulate:" + canal, destino[canal], tiempo).set_trans(Tween.TRANS_SINE)
	fundido.chain().tween_callback(func():
		figura.remove_meta("fundido_intencion")
		if not encender: figura.remove_meta("color_intencion")
	)

func _retirar(nodo: Control, segundos: float):
	if fades.has(nodo): fades[nodo].kill()
	if nodo.modulate.a <= 0.:
		nodo.queue_free()
		return
	var fade := nodo.create_tween()
	fade.tween_property(nodo, "modulate:a", 0., segundos * sqrt(nodo.modulate.a)).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(nodo.queue_free)

func _spawn(info:TooltipData):
	var panel = PANEL.instantiate()
	if data.kind in ["card", "intent", "status", "relic"]:
		if not columna:
			columna = Columna.new()
			add_child(columna)
		columna.add_child(panel)
	else:
		add_child(panel)
		panel.modulate.a = 0
	panel.configure(info, columna != null)
	if columna: panel.minimum_size_changed.connect(panel.reset_size,CONNECT_DEFERRED)
	panels.append(panel)
	pending = true

func _process(delta:float):
	if not is_instance_valid(anchor) or not anchor.is_visible_in_tree():
		dismiss()
		return
	elapsed += delta
	var delay := T.HOVER_DELAY_STANDARD
	match data.kind:
		"card": delay = T.HOVER_DELAY_CARD
		"intent": delay = T.HOVER_DELAY_FAST
	if elapsed < delay: return
	if panels.is_empty(): _spawn(data)
	if not expanded and (columna != null or elapsed>=T.HOVER_DELAY_SATELLITE or Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_SHIFT)):
		expanded = true
		for extra in data.satellites: _spawn(extra)
	if pending:
		pending = false
		for panel in panels: panel.reset_size()
		return
	var target := anchor.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,anchor.size)
	if columna:
		columna.distribuir(panels, target, get_viewport().get_visible_rect().size, data.kind == "card")
		if data.kind != "card":
			var zonas := blocked.duplicate()
			zonas.append(target)
			if data.sabueso >= 0:
				columna.enlazar_jauria(target, get_viewport().get_visible_rect().size)
			elif data.lado_acolito:
				columna.enlazar_acolito(target, data.lado_acolito, get_viewport().get_visible_rect().size)
			else:
				columna.position = _place(target, columna.size * columna.scale, zonas, false)
				if data.kind == "intent": columna.enlazar_intencion(target, data.pie_intencion)
		_mostrar(columna, T.CARD_HELP_FADE if MapRitualDesign.motion_enabled else T.FADE_IN_DURATION)
		return
	var avoid := blocked.duplicate()
	avoid.append(target)
	for i in panels.size():
		var panel := panels[i]
		var base := panels[0].get_global_rect() if i else target
		panel.position = _place(base,panel.size,avoid,i>0)
		avoid.append(panel.get_global_rect())
		_mostrar(panel, T.FADE_IN_DURATION)

func _mostrar(nodo: Control, segundos: float):
	if fades.has(nodo): return
	var fade := nodo.create_tween()
	fades[nodo] = fade
	fade.tween_property(nodo, "modulate:a", 1., segundos).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _place(r:Rect2,s:Vector2,avoid:Array[Rect2],satellite:bool) -> Vector2:
	if data.kind == "intent":
		return _junto_a_intencion(r, s)
	var gap := T.SATELLITE_GAP if satellite else T.TOOLTIP_GAP_FROM_TARGET
	var edge := Vector2.ONE*T.VIEWPORT_MARGIN
	var upper := (get_viewport().get_visible_rect().size-edge-s).max(edge)
	var left := Vector2(r.position.x-gap-s.x,r.position.y)
	var right := Vector2(r.end.x+gap,r.position.y)
	var above := Vector2(r.get_center().x-s.x*.5,r.position.y-gap-s.y)
	var below := Vector2(r.position.x,r.end.y+gap)
	var options := [right,left,above,below]
	if not satellite:
		match data.kind:
			"passive": options = [Vector2(edge.x,below.y),below,Vector2(r.end.x+220,r.position.y-gap-s.y),right,left,above]
			"relic": options = [below,right,left,above]
			"status": options = [Vector2(r.end.x+gap,r.position.y-88.-s.y),Vector2(r.position.x-gap-s.x,r.position.y-gap-s.y),above,above-Vector2(0,76),right,left,below]
		if data.kind=="status" and data.title.begins_with("EL OJO"):
			options.push_front(Vector2(r.end.x+150,r.position.y-92-s.y))
	else:
		options.insert(1,Vector2(right.x,right.y+panels[1].size.y+gap))
		options.insert(3,Vector2(left.x,left.y+panels[1].size.y+gap))
	# Si la mano ocupa ambos lados, buscar un hueco sobre la fila.
	options.append(Vector2(get_viewport().get_visible_rect().size.x*.5-s.x*.5,r.position.y-s.y-gap))
	var best := edge
	var score := INF
	for option in options:
		var p:Vector2 = option.round().clamp(edge,upper)
		var cost:float = p.distance_to(option.round())
		for zone in avoid: cost += Rect2(p,s).intersection(zone).get_area()
		if cost==0: return p
		if cost<score:
			best = p
			score = cost
	return best

# Mantener la ayuda junto al medallón incluso cuando hay varios enemigos.
func _junto_a_intencion(r: Rect2, s: Vector2) -> Vector2:
	var margen := Vector2.ONE * T.VIEWPORT_MARGIN
	var limite := (get_viewport().get_visible_rect().size - margen - s).max(margen)
	var centro := r.get_center()
	# Dejar libre la franja superior del combate y el rostro bajo la insignia.
	margen.y = minf(74., limite.y)
	var izq := r.position.x - 32. - s.x
	var der := r.end.x + 32.
	var opciones: Array[Vector2] = []
	for x in [izq, der, izq - 72., der + 72.]:
		for y in [centro.y - s.y * .5, r.end.y - s.y, r.position.y]:
			opciones.append(Vector2(x, y))
	# Cuando no cabe entre dos insignias, mantener la columna alineada con la activa.
	for x in [centro.x - s.x * .5, r.end.x - s.x, r.position.x]:
		opciones.append(Vector2(x, r.position.y - s.y - 32.))
		opciones.append(Vector2(x, r.end.y + data.pie_intencion + 32.))
	var mejor := margen
	var coste := INF
	for opcion in opciones:
		var punto := opcion.round().clamp(margen, limite)
		var caja := Rect2(punto, s)
		var valor := punto.distance_to(opcion) + caja.get_center().distance_to(centro)
		if caja.intersects(r): valor += 1e8
		for vecina in data.otras_intenciones:
			if caja.intersects(vecina): valor += 1e7
		for zona in blocked:
			if zona.has_point(centro):
				zona = Rect2(zona.get_center().x - 76., r.end.y, 152., 168.)
			valor += zona.intersection(caja).get_area()
		if valor < coste:
			coste = valor
			mejor = punto
	return mejor
