class_name MadnessEyeProcedural
extends Control
## Presencia de Carcosa: párpados orgánicos, iris fibroso y mirada depredadora.
## Toda la geometría es nativa; no altera el azar ni los datos del combate.

@export_range(0.0, 1.0) var intensity: float = 0.9
@export var animation_enabled: bool = true
@export var follow_cursor: bool = true

const RX: float = 330.0
const RY: float = 155.0
const IRIS: float = 93.0
const MAX_GAZE: float = 18.0
const SOCKET := Color(0.025, 0.012, 0.014)
const LID := Color(0.11, 0.055, 0.045)
const SCLERA := Color(0.34, 0.29, 0.20)
const GOLD := Color(0.72, 0.43, 0.10)
const VEIN := Color(0.24, 0.055, 0.043)
enum Presence { WATCHING, RAVENOUS, DOMINION }
var presence: Presence = Presence.WATCHING
var _dominion: float = 0.0
var _claimed_cards: Array[WeakRef] = []
var _event_card: WeakRef
var _event_mode: String = ""
var _event_time: float = 0.0
var _claim_pulse: float = 0.0

var _target_visible: bool = false
var _opacity: float = 0.0
# Posición relativa y escala de la cuenca en la pintura del encuentro.
var stage_socket := Vector3(.5,.48,1.)
# Centros, anchuras y ángulos en el lienzo de la batalla. No son objetivos.
const RIFTS := [Vector4(.382,.224,368.,-.26), Vector4(.61,.159,248.,.17), Vector4(.492,.327,210.,-.37)]
const THRESHOLDS := [50,25,12]
var rifts:Array[TextureRect]=[]
var openings:=[0.,0.,0.]
var sanity_value:=100
var field_gaze:=Vector2.ZERO
var _eye_center: Vector2 = Vector2.ZERO
var _eye_scale: float = 1.0
var _pupil_offset: Vector2 = Vector2.ZERO
var _pulse_time: float = 0.0
var _menace: float = 0.4
var _target_menace: float = 0.4
var _opening: float = 0.84
var _blink: float = -1.0
var _blink_wait: float = 8.0
var _saccade_wait: float = 2.0
var _saccade: Vector2 = Vector2.ZERO
var _crack_flash: float = 0.0
var _filaments: Array[Vector4] = []
var _veins: Array[PackedVector2Array] = []
var _motes: Array[Vector4] = []
var _rng := RandomNumberGenerator.new()

var socket_paint:TextureRect
var velocity:=Vector2.ZERO
var focus_point:=Vector2.ZERO
const FOCUS_DURATION:=.52

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 44319
	if RunState.letania:
		stage_socket = Vector3(.39,.217,.27)
		for i in RIFTS.size():
			var slit:=TextureRect.new()
			slit.mouse_filter=Control.MOUSE_FILTER_IGNORE
			slit.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			slit.texture=preload("res://art/trigo/abismo.png")
			slit.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://scripts/ui/ritual/mirada.gdshader")
			mat.set_shader_parameter("salt",float(i)*7.21)
			mat.set_shader_parameter("painting",slit.texture)
			slit.material=mat
			slit.show_behind_parent=true
			slit.hide()
			add_child(slit)
			rifts.append(slit)
		socket_paint=rifts[0]
	else:
		_build_geometry()
	_update_layout()
	hide()
	set_process(false)

func set_sanity(value: int) -> void:
	sanity_value=value
	_target_menace = 0.2 + 0.8 * clampf((50.0 - float(value)) / 50.0, 0.0, 1.0)
	presence = Presence.DOMINION if value <= 0 else (Presence.RAVENOUS if value < 25 else Presence.WATCHING)

func claim_card(card: Control, announce: bool = true) -> void:
	for reference in _claimed_cards:
		if reference.get_ref() == card: return
	_claimed_cards.append(weakref(card))
	if announce: focus_card(card,"sealed")

func focus_card(card: Control, mode: String = "impulse") -> void:
	if not is_instance_valid(card) or not _target_visible: return
	_event_card = weakref(card)
	_event_mode = mode
	_event_time = FOCUS_DURATION if socket_paint else .85
	if socket_paint:focus_point=_card_point(card)
	_claim_pulse = 1.0
	queue_redraw()

func release_cards() -> void:
	_claimed_cards.clear()
	_event_card = null
	_event_time = 0.0
	_event_mode = ""
	queue_redraw()

func claimed_count() -> int:
	_prune_claims()
	return _claimed_cards.size()

func _prune_claims() -> void:
	var live: Array[WeakRef] = []
	for reference in _claimed_cards:
		var card = reference.get_ref()
		if is_instance_valid(card) and card.is_inside_tree() and not card.is_queued_for_deletion() and not card.get("is_leaving") and card.get("is_madness_blocked"):
			live.append(reference)
	_claimed_cards = live

func _card_point(card: Control) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * (card.get_global_transform_with_canvas() * Vector2(card.size.x*0.5,16.0))

func _update_layout() -> void:
	var viewport := get_viewport_rect().size
	_eye_center = viewport * Vector2(stage_socket.x,stage_socket.y)
	_eye_scale = stage_socket.z * clampf(minf(viewport.x / 1920.0, viewport.y / 1080.0), 0.55, 1.3)

func _update_rifts(delta:float) -> void:
	var view:=get_viewport_rect().size
	for i in rifts.size():
		var slit:=rifts[i]
		var zone:Vector4=RIFTS[i]
		var called:bool=_target_visible and sanity_value<THRESHOLDS[i]
		if i>0 and openings[i-1]<.56:called=false
		openings[i]=move_toward(openings[i],1. if called else 0.,delta*(.69-.09*i if called else 1.8))
		slit.visible=openings[i]>.001
		if not slit.visible:continue
		var width:=zone.z*minf(view.x/1920.,view.y/1080.)
		if i==0:width*=clampf(stage_socket.z/.27,.68,1.05)
		slit.size=Vector2(width,width*.41)
		slit.pivot_offset=slit.size*.5
		var center:=view*Vector2(zone.x,zone.y)
		if stage_socket.x > .435:
			center=view*(Vector2(.327,.153) if i==1 else Vector2(.64,.296))
		slit.position=(_eye_center if i==0 else center)-slit.pivot_offset
		slit.rotation=zone.w
		slit.modulate.a=_opacity*intensity
		var mat:=slit.material as ShaderMaterial
		var gaze:=(_pupil_offset/MAX_GAZE+field_gaze*.38).rotated(-zone.w)
		mat.set_shader_parameter("gaze",gaze.limit_length(1.))
		mat.set_shader_parameter("clock",_pulse_time)
		mat.set_shader_parameter("aperture",smoothstep(0.,1.,openings[i]))
		mat.set_shader_parameter("blink",_opening if i==0 else .81)
		mat.set_shader_parameter("hunger",_menace)
		mat.set_shader_parameter("shock",_crack_flash)

func _build_geometry() -> void:
	# RNG local: el aspecto no depende de cuántas cartas se hayan barajado.
	for i in 180:
		_filaments.append(Vector4(float(i) / 180.0 * TAU, _rng.randf_range(0.28,0.54), _rng.randf_range(0.84,1.0), _rng.randf_range(0.25,0.95)))
	for side in [-1.0,1.0]:
		for i in 9:
			var top: bool = i % 2 == 0
			var sign_y: float = -1.0 if top else 1.0
			var x: float = _rng.randf_range(0.48,0.96)
			var edge: float = pow(1.0-x*x,0.72) * (0.92 if top else 0.62)
			var start := Vector2(side*x,sign_y*edge)
			var end := Vector2(side*_rng.randf_range(0.29,0.43),sign_y*_rng.randf_range(0.15,0.50))
			var points := PackedVector2Array()
			var bend: float = _rng.randf_range(-0.10,0.10)
			for sample in 17:
				var progress := float(sample)/16.0
				var point := start.lerp(end,progress)
				point.y += sin(progress*PI)*bend + sin(progress*TAU*1.8+float(i))*0.017
				points.append(point)
			_veins.append(points)
			var root: Vector2 = points[7]
			var branch := PackedVector2Array()
			var tip := root + Vector2(side*_rng.randf_range(-0.15,0.10),-sign_y*_rng.randf_range(0.08,0.20))
			for sample in 9:
				var progress := float(sample)/8.0
				branch.append(root.lerp(tip,progress)+Vector2(0.0,sin(progress*PI)*0.025))
			_veins.append(branch)
	for i in 22:
		_motes.append(Vector4(_rng.randf_range(-460.0,460.0), _rng.randf_range(-210.0,210.0), _rng.randf_range(4.0,12.0), _rng.randf_range(0.5,1.4)))

func _process(delta: float) -> void:
	_update_layout()
	_opacity = move_toward(_opacity, (0.55 + 0.45 * _target_menace) if _target_visible else 0.0, delta * (0.55 if _target_visible else 1.8))
	if not _target_visible and _opacity <= 0.001:
		for i in rifts.size():
			openings[i]=0.
			rifts[i].hide()
		hide()
		set_process(false)
		queue_redraw()
		return
	_menace = lerpf(_menace, _target_menace, 1.0 - exp(-delta * 1.6))
	_dominion = lerpf(_dominion,1.0 if presence == Presence.DOMINION else 0.0,1.0-exp(-delta*4.0))
	_event_time = maxf(0.0,_event_time-delta)
	_claim_pulse = maxf(0.0,_claim_pulse-delta*0.8)
	_prune_claims()
	_crack_flash = maxf(0.0, _crack_flash - delta * 0.65)
	if animation_enabled:
		_pulse_time += delta
		_blink_wait -= delta
		_saccade_wait -= delta
		if _blink_wait <= 0.0 and presence != Presence.DOMINION:
			_blink = 0.0
			_blink_wait = _rng.randf_range(7.0,13.0)
		if _blink >= 0.0:
			_blink += delta
			if _blink >= 0.82: _blink = -1.0
		if _saccade_wait <= 0.0:
			_saccade = Vector2(_rng.randf_range(-3.5,3.5),_rng.randf_range(-1.8,1.8))
			_saccade_wait = _rng.randf_range(1.2,3.8)
	var squint: float = 1.0
	if _blink >= 0.0 and animation_enabled and presence != Presence.DOMINION:
		# Cierra con rapidez, vuelve a abrir lentamente; sin destellos.
		squint = 1.0 - smoothstep(0.0,0.14,_blink) if _blink < 0.14 else smoothstep(0.14,0.82,_blink)
	_opening = maxf(0.04, (0.68 + _menace*0.16 + _dominion*0.30 + sin(_pulse_time*0.7)*0.035) * squint)
	var target := Vector2.ZERO
	if follow_cursor:
		target = (get_local_mouse_position() - _eye_center) / maxf(_eye_scale,0.1)
		target = target.limit_length(600.0) / 600.0 * MAX_GAZE
	var watched: Control = null
	if _event_time > 0.0 and _event_card and is_instance_valid(_event_card.get_ref()): watched = _event_card.get_ref()
	elif not _claimed_cards.is_empty(): watched = _claimed_cards[0].get_ref()
	if socket_paint and _event_time>0.:
		# La mirada se queda en el hueco de la mano al salir la carta.
		target=(focus_point-_eye_center).normalized()*MAX_GAZE
	elif is_instance_valid(watched):
		target = (_card_point(watched)-_eye_center).normalized()*MAX_GAZE
	elif presence == Presence.DOMINION:
		target = Vector2(0.0,MAX_GAZE*0.85)
	target += _saccade * (0.4 if is_instance_valid(watched) else 1.0) if animation_enabled else Vector2.ZERO
	if socket_paint:
		# Resorte amortiguado, limitado incluso tras una pausa de carga.
		var dt:=minf(delta,.033)
		velocity+=((target-_pupil_offset)*105.-velocity*17.)*dt
		_pupil_offset=(_pupil_offset+velocity*dt).limit_length(MAX_GAZE+4.)
		_update_rifts(delta)
	else:
		_pupil_offset = _pupil_offset.lerp(target,1.0 - exp(-delta * 4.0)).limit_length(MAX_GAZE + 4.0)
	queue_redraw()

func _almond(rx: float, ry: float, opening: float = 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for half in [0,1]:
		for i in (range(65) if half == 0 else range(1,64)):
			var x: float = -1.0 + float(i) / 32.0 if half == 0 else 1.0 - float(i) / 32.0
			var arc: float = pow(maxf(0.0,1.0 - x*x),0.72)
			var organic: float = 1.0 + sin(x*11.0+0.6)*0.014 + sin(x*23.0)*0.006
			var y: float = (-arc if half == 0 else arc * 0.70) * ry * opening * organic + x * 10.0
			points.append(Vector2(x * rx,y))
	return points

func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 96:
		var a := TAU * float(i) / 96.0
		points.append(center + Vector2(cos(a) * rx,sin(a) * ry))
	draw_colored_polygon(points,color)

func _draw() -> void:
	if _opacity <= 0.001: return
	var a := _opacity * intensity
	if socket_paint:
		# Polvo arrastrado hacia cada abertura, sin órbitas rígidas.
		for i in rifts.size():
			var slit:=rifts[i]
			if not slit.visible:continue
			for j in 14:
				var t:=fposmod(j*.618+_pulse_time*(.14+.033*(j%4)),1.)
				var dx:=sin(13.27*j+i)*(.52-.22*t)
				var dy:=(.31-.22*t)*cos(j*5.+i)+.03*sin(5.*t+j)
				var at:=slit.position+slit.pivot_offset+(slit.size*Vector2(dx,dy)).rotated(slit.rotation)
				var glow:float=a*openings[i]*sin(t*PI)
				draw_circle(at,2.5,Color(.85,.41,.1,glow*.14))
				draw_circle(at,.67+.28*(j%3),Color(1.,.76,.39,glow*.85),true,-1,true)
		_draw_focus(a)
		return
	var ember := GOLD.lerp(Color(0.95,0.18,0.065),_dominion*0.85)
	var growth := 1.0 + _dominion*0.14 + _claim_pulse*0.025
	draw_set_transform(_eye_center,0.0,Vector2.ONE * _eye_scale * growth)
	# La cuenca se funde con el fondo, sin una esfera ni blanco plano.
	for i in range(16,0,-1):
		var t := float(i) / 16.0
		draw_colored_polygon(_almond(RX + 32.0 + t*100.0,RY + 55.0 + t*40.0),Color(0.018,0.009,0.012,a * 0.035))
	draw_colored_polygon(_almond(RX + 24.0,RY + 25.0),Color(SOCKET,a * 0.94))
	draw_colored_polygon(_almond(RX + 11.0,RY + 12.0,_opening),Color(LID,a * 0.90))
	for i in 8:
		var t := float(i) / 7.0
		var tone := Color(0.15,0.12,0.085).lerp(SCLERA,t).lerp(Color(0.065,0.018,0.025),_dominion*0.92)
		draw_colored_polygon(_almond(RX - t*10.0,RY - t*7.0,_opening),Color(tone,a * (0.70 + t*0.025)))
	# Vasos ramificados, estables: no parpadean al regenerar números aleatorios.
	for i in _veins.size():
		var points := PackedVector2Array()
		for point in _veins[i]: points.append(Vector2(point.x*RX,point.y*RY*_opening))
		draw_polyline(points,Color(VEIN,a * (0.62 if i % 2 == 0 else 0.38)),1.7 if i % 2 == 0 else 0.9,true)
	var gaze := Vector2(_pupil_offset.x,_pupil_offset.y*_opening)
	var radius: float = IRIS * (1.0 + _dominion*0.25 + sin(_pulse_time*1.3)*0.018)
	_ellipse(gaze,radius+9.0,(radius+9.0)*_opening,Color(0.025,0.018,0.008,a))
	for i in range(12,0,-1):
		var t := float(i)/12.0
		var c := Color(0.13,0.075,0.018).lerp(ember,(1.0-t)*0.85 + 0.12)
		_ellipse(gaze,radius*t,radius*t*_opening,Color(c,a * 0.95))
	for filament in _filaments:
		var angle: float = filament.x + sin(_pulse_time*0.15) * 0.018
		var p1 := gaze + Vector2(cos(angle),sin(angle)*_opening)*radius*filament.y
		var p2 := gaze + Vector2(cos(angle+0.025),sin(angle+0.025)*_opening)*radius*filament.z
		var c := Color(0.07,0.035,0.008).lerp(ember,filament.w*0.68)
		var midpoint := p1.lerp(p2,0.55) + Vector2(sin(angle*19.0)*2.0,cos(angle*13.0)*2.0*_opening)
		draw_polyline(PackedVector2Array([p1,midpoint,p2]),Color(c,a * 0.72),1.2,true)
	# La pupila es una hendidura negra, más ancha cuanto más se pierde la cordura.
	var pupil := PackedVector2Array()
	var pupil_width: float = 11.0 + _menace*10.0 + _dominion*38.0 + _claim_pulse*11.0 + sin(_pulse_time*1.1)*1.7 - _crack_flash*5.0
	for side in [-1.0,1.0]:
		for i in (range(33) if side < 0.0 else range(1,32)):
			var y: float = -1.0 + float(i)/16.0 if side < 0.0 else 1.0-float(i)/16.0
			var width: float = pow(maxf(0.0,1.0-y*y),0.7) * pupil_width
			pupil.append(gaze + Vector2(side*width,y*radius*(0.87 + _dominion*0.10)*_opening))
	draw_colored_polygon(pupil,Color(0.006,0.004,0.003,a))
	# Borde húmedo muy tenue; sin el brillo blanco de un ojo caricaturesco.
	draw_line(gaze + Vector2(-pupil_width-3.0,-18.0*_opening),gaze + Vector2(-pupil_width-2.0,-7.0*_opening),Color(0.78,0.55,0.22,a * 0.25),1.0,true)
	var outline := _almond(RX,RY,_opening)
	outline.append(outline[0])
	draw_polyline(outline,Color(0.24,0.13,0.07,a * 0.62),2.2,true)
	# Pliegues exteriores y regueros oscuros sostienen la forma amenazante.
	for side in [-1.0,1.0]:
		var fold := PackedVector2Array([Vector2(side*RX,0),Vector2(side*(RX+28.0),-42.0),Vector2(side*(RX+4.0),-105.0),Vector2(side*(RX-80.0),-RY-35.0)])
		draw_polyline(fold,Color(0.18,0.075,0.045,a * 0.38),2.0,true)
		var tear := PackedVector2Array([Vector2(side*205.0,RY*_opening*0.52),Vector2(side*216.0,RY+4.0),Vector2(side*201.0,RY+45.0)])
		draw_polyline(tear,Color(0.07,0.025,0.018,a * 0.55),2.1,true)
	if animation_enabled:
		for mote in _motes:
			var y: float = fposmod(mote.y - _pulse_time*mote.z + 220.0,440.0)-220.0
			draw_circle(Vector2(mote.x+sin(_pulse_time*0.25+mote.y)*6.0,y),mote.w,Color(0.48,0.32,0.13,a * 0.13))
	# A cero la cuenca abre garras visibles, sin mover ni emborronar el HUD.
	if _dominion > 0.01:
		for side in [-1.0,1.0]:
			for index in 4:
				var root := Vector2(side*(210.0+index*27.0),65.0+index*5.0)
				var points := PackedVector2Array([root,root+Vector2(side*(25.0+index*7.0),45.0),root+Vector2(side*5.0,95.0+index*15.0),root+Vector2(-side*30.0,150.0+index*16.0)])
				draw_polyline(points,Color(0.012,0.005,0.008,a*_dominion),12.0-index*1.8,true)
				draw_polyline(points,Color(0.44,0.075,0.04,a*_dominion*0.45),1.2,true)
	draw_set_transform(Vector2.ZERO)
	_draw_hand_links(a)

func _draw_focus(alpha:float) -> void:
	if _event_time<=0.:return
	var time:=1.-_event_time/FOCUS_DURATION
	var start:=_eye_center+socket_paint.size*.5*_pupil_offset*Vector2(.0038,.0048)
	var axis:=focus_point-start
	var normal:=axis.normalized().orthogonal()
	var fade:=alpha*smoothstep(.0,.2,time)*(1.-smoothstep(.69,1.,time))
	for i in 38:
		var u:=time*1.55-i*.017
		if u<=.05 or u>=1.:continue
		var offset:=sin(PI*u)*(sin(i*2.4+time*5.)*7.+14.)
		var pos:=start+axis*u+normal*offset
		var strength:=fade*(1.-i/42.)*(.5+.5*sin(i*5.7+time*6.))
		draw_circle(pos,5.,Color(.94,.48,.12,strength*.18))
		draw_circle(pos,1.2+i%3*.44,Color(1.,.83,.5,strength),true,-1,true)
	var arrival:=smoothstep(.52,.74,time)*fade
	draw_arc(focus_point,7.+time*9.,PI,TAU,20,Color(1.,.76,.34,arrival),1.6,true)

func _draw_hand_links(alpha: float) -> void:
	var origin := _eye_center + Vector2(_pupil_offset.x,_pupil_offset.y*_opening)*_eye_scale
	for reference in _claimed_cards:
		var card = reference.get_ref()
		if is_instance_valid(card): _draw_link(origin,_card_point(card),Color(0.75,0.18,0.07,alpha*0.80),0.0)
	if _event_time > 0.0 and _event_card:
		var card = _event_card.get_ref()
		if is_instance_valid(card) and card.is_inside_tree():
			_draw_link(origin,_card_point(card),Color(1.0,0.64,0.24,alpha*minf(1.0,_event_time*3.0)),1.7)

func _draw_link(start: Vector2, end: Vector2, color: Color, phase: float) -> void:
	var points := PackedVector2Array()
	var control := (start+end)*0.5 + Vector2(sin(_pulse_time+phase)*30.0,-50.0)
	for sample in 33:
		var t := float(sample)/32.0
		var q := start.lerp(control,t).lerp(control.lerp(end,t),t)
		q.x += sin(t*PI)*sin(t*12.0-_pulse_time*2.0+phase)*7.0
		points.append(q)
	draw_polyline(points,Color(0.008,0.004,0.006,color.a),7.5,true)
	draw_polyline(points,color,1.8,true)
	draw_circle(end,7.0,Color(color,color.a*0.35))

func show_eye() -> void:
	_target_visible = true
	show()
	set_process(true)

func hide_eye() -> void:
	_target_visible = false
	release_cards()
	_crack_flash = 0.0
	if _opacity <= 0.001:
		hide()
		set_process(false)

func trigger_crack_flash() -> void:
	# Conserva la API anterior, pero ahora es una contracción, no un fogonazo.
	_crack_flash = 1.0
