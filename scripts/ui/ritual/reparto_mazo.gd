extends Control
## Las cartas de vuelo son visuales. Las tres pilas conservan sus recursos y su orden.
var visor
var ventana: ScrollContainer
var recogidas: Array[Control] = []
var origen := Vector2.ZERO
const DURACION := .56
const INTERVALO := .043

func recoger(mazo):
	visor = mazo
	ventana = mazo.get_node("%GridScroll")
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	z_index = 12
	origen = mazo.inspection_card_container.get_global_rect().get_center() - global_position
	ventana.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	ventana.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	for carta in visor.grid_container.get_children():
		if not ventana.get_global_rect().intersects(carta.get_global_rect()): continue
		var centro: Vector2 = carta.get_global_rect().get_center() - global_position
		carta.reparent(self,false)
		carta.pivot_offset = carta.size*.5
		carta.position = centro - carta.pivot_offset
		recogidas.append(carta)
	ventana.modulate.a = 0.
	visor.get_node("%EmptyMessage").modulate.a = 0.

func repartir():
	var reloj := create_tween()
	var pausa := 0.
	if not recogidas.is_empty():
		AudioManager.folio("guardar",.89)
		recogidas.reverse()
		for i in recogidas.size():
			_vuelo(recogidas[i],i,true)
		pausa = DURACION + INTERVALO*(recogidas.size()-1)
	reloj.tween_interval(maxf(.045,pausa))
	reloj.tween_callback(_salida)

func _salida():
	if visor.reparto != self: return
	var i := 0
	for destino in visor.grid_container.get_children():
		if not ventana.get_global_rect().intersects(destino.get_global_rect()): continue
		var carta: CardVisual = visor.card_visual_scene.instantiate()
		add_child(carta)
		carta.card_data = destino.base_card_data
		carta.view_mode = CardVisual.ViewMode.GRID
		carta.current_strength = visor.current_strength
		carta.update_sanity_values(visor.current_sanity,visor.current_threshold)
		carta.size = destino.size
		carta.pivot_offset = carta.size*.5
		carta.position = destino.global_position-global_position
		_vuelo(carta,i,false)
		i += 1
	if i == 0:
		visor._finalizar_reparto()
		return
	AudioManager.folio("baraja",1.06)
	var fin := create_tween()
	fin.tween_interval(DURACION + INTERVALO*(i-1))
	fin.tween_callback(visor._finalizar_reparto)

func _vuelo(carta: Control, orden: int, vuelta: bool):
	var centro := carta.position + carta.pivot_offset
	var anim := create_tween()
	var dorso := preload("res://scripts/ui/ritual/folio_motion.gd").new()
	dorso.size = carta.size
	dorso.pivot_offset = carta.pivot_offset
	dorso.hide()
	add_child(dorso)
	if not vuelta: carta.hide()
	anim.tween_interval(orden*INTERVALO)
	anim.tween_method(_mover.bind(carta,dorso,centro,orden,vuelta),0.,1.,DURACION)
	# Agrupar pares de cartas para que la cascada conserve silencios.
	if orden % 2 == 0:
		var roce := anim.parallel().tween_callback(AudioManager.folio.bind("giro",.94 if vuelta else 1.08))
		roce.set_delay(DURACION*(.30 if vuelta else .55))
	if vuelta: anim.tween_callback(dorso.hide)

func _mover(t: float, carta: Control, dorso: Control, destino: Vector2, orden: int, vuelta: bool):
	var u := smoothstep(0.,1.,t if vuelta else 1.-t)
	var arco := sin(PI*u)
	var p := destino.lerp(origen,u)
	p.y -= arco*(55.+orden*3.)
	# El mismo giro en sentido inverso al repartir. Cambiar de cara justo de canto.
	var giro := cos(PI*smoothstep(.035,.59,u))
	carta.visible = giro >= 0.
	dorso.visible = not carta.visible
	var lado := carta if carta.visible else dorso
	lado.position = p - carta.pivot_offset
	lado.scale = Vector2(maxf(.025,absf(giro)),1.)*(1.+arco*.11+.22*u)
	lado.rotation = u*.04 + arco*(.09+.025*(orden%4))*(-1. if vuelta else 1.)
	lado.modulate.a = 1.-smoothstep(.86,1.,u)
