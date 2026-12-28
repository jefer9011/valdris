extends Control
## Capa de lectura del juramento. No interviene en las entradas ni en el estado del combate.
const Escuela=preload("res://scripts/cards/escuela.gd")
const Votos=preload("res://scripts/combat/votos.gd")
const Oro=Color("ffda83")
const Hielo=Color("9be5ff")
const Sangre=Color("ff9679")
const Marca=preload("res://scripts/combat/marca258.gd")
var tiempo:=0.
var hud:Dictionary={}
var cartas:Dictionary={}
var paso:=""
var activas:Array[Control]=[]
var animado:=true

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	focus_mode=FOCUS_NONE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func limpiar():
	visible=false
	hud.clear()
	cartas.clear()
	for n in activas:
		if is_instance_valid(n):n.hide()
	activas.clear()

func actualizar(l,dt:float):
	if not l.panel.visible or not l.can_play() or l.libre or l.battle.targeting_line.is_active:
		if visible:limpiar()
		return
	visible=true
	var c=l.battle
	var ui=c.combat_ui
	var r=ui.ritual_layout
	var k:int=l.escuela
	animado=MapRitualDesign.motion_enabled
	tiempo+=dt if animado else 0.
	hud.clear()
	cartas.clear()
	var previas:=activas
	activas=[]
	var mano:Array[CardVisual]=[]
	for v in ui.hand_container.get_children():
		if v is CardVisual and is_instance_valid(v.visual_root):
			if not v.is_leaving and not v.is_queued_for_deletion() and v.is_visible_in_tree() and v.card_data:
				mano.append(v)
	paso=l.objetivo_id
	if not paso.is_empty():
		carta(mano,paso,Escuela.INK[k] if l.etapa>=4 else (Sangre if l.etapa==0 else Hielo))
	if l.etapa==1:intencion(r)
	if l.etapa in [2,3]:marcar("pasar",ui.turn_button,Oro)
	if l.etapa in [4,5]:recurso(k,c,r)
	for n in previas:
		if is_instance_valid(n) and not activas.has(n):n.hide()
	queue_redraw()

func recurso(k:int,c,r):
	match k:
		0,1:marcar("luz" if k==0 else "heridas",r.counters,Escuela.INK[k],Rect2(116*k,0,110 if k==0 else 144,40))
		2:marcar("agotadas",r.spent,Escuela.INK[k])
		3:marcar("cordura",c.player_visual.sanity_bar_ui,Escuela.INK[k])

func intencion(r):
	if not r.reading.chips.is_empty():marcar("intencion",r.reading.chips[0],Oro)

func carta(mano:Array[CardVisual],id:String,tinta:Color,rol:=0)->bool:
	for v in mano:
		if v.card_data.id==id and v.is_playable and not v.is_locked:
			sellar(v,tinta,rol)
			return true
	return false

func sellar(v:CardVisual,tinta:Color,rol:int):
	var m=v.visual_root.get_node_or_null("Marca258")
	if not m:
		m=Marca.new()
		m.name="Marca258"
		v.visual_root.add_child(m)
	cartas[v.get_instance_id()]=[v.card_data.id,rol]
	if not activas.has(m):activas.append(m)
	m.pintar(tinta,rol,tiempo,animado)

func marcar(id:String,n:Control,tinta:Color,local:=Rect2()):
	if not is_instance_valid(n) or not n.is_visible_in_tree():return
	if not local.has_area():local=Rect2(Vector2.ZERO,n.size)
	var caja:=get_global_transform_with_canvas().affine_inverse()*n.get_global_transform_with_canvas()*local
	hud[id]=[caja,tinta]

func _draw():
	var brillo:=.78+.18*sin(tiempo*3.)
	for id in hud:
		var caja:Rect2=hud[id][0]
		var oro:Color=hud[id][1]
		var p:=caja.get_center()
		if id=="energia":
			for w in [14.,7.,2.5]:
				draw_arc(p,caja.size.x*.5+5.,0,TAU,70,Color(oro,brillo*pow(2.5/w,1.6)),w,true)
			continue
		var zona:=caja.grow(5)
		if id in ["cordura","luz","heridas"]:zona=zona.intersection(Rect2(0,5,size.x,51))
		for esquina in [zona.position,zona.end,Vector2(zona.position.x,zona.end.y),Vector2(zona.end.x,zona.position.y)]:
			var dir:Vector2=(p-esquina).sign()
			var puntos:=PackedVector2Array([esquina+Vector2(18,0)*dir,esquina+Vector2(5,0)*dir,esquina+Vector2(0,5)*dir,esquina+Vector2(0,14)*dir])
			for w in [11.,6.,2.5]:
				draw_polyline(puntos,Color(oro,brillo*pow(2.5/w,1.5)),w,true)
		var pos:=Vector2(zona.end.x+13,p.y) if id in ["cordura","heridas","bloqueo"] else Vector2(zona.position.x-13,p.y)
		if id=="luz":pos.x=zona.position.x-8
		Marca.estrella(self,pos,oro,brillo)
