extends Node2D
## Dos planos de espigas. La fase procede del reloj del Segador, nunca del RNG del combate.
var farm
var foreground:=false
var tick:=-1
var omen:=false
var breeze:=0.0
# Cada instancia contiene 6 tramos de tallo, nueve granos y nueve aristas.
# La geometría se comparte y el reloj sigue siendo el de la escena.
static var tallo:ArrayMesh
var viento:ShaderMaterial
func _ready():
	if foreground or omen or DisplayServer.get_name()=="headless":return
	if not tallo:
		var vertices=PackedVector2Array()
		var indices=PackedInt32Array()
		for tramo in 24:
			var i=vertices.size()
			for esquina in 4:vertices.append(Vector2(tramo,esquina))
			indices.append_array([i,i+1,i+2,i+2,i+1,i+3])
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=vertices
		a[Mesh.ARRAY_INDEX]=indices
		tallo=ArrayMesh.new()
		tallo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		tallo.custom_aabb=AABB(Vector3(-110,-210,-1),Vector3(220,230,2))
	var campo=MultiMesh.new()
	campo.transform_format=MultiMesh.TRANSFORM_2D
	campo.use_colors=true
	campo.use_custom_data=true
	campo.mesh=tallo
	campo.instance_count=304
	for i in 304:
		var x:=fmod(i*733.9,1920.)
		var depth:=.5+.5*sin(i*41.6)
		var y:=506+depth*87+sin(i*3.1)*18
		var h:=46+depth*52+26*cos(i*7.1)+11*sin(x*.019)
		var shade:=Color("93612f").lerp(Color("efd089"),.45+.45*sin(13*i))
		shade.a=.17+depth*.28
		campo.set_instance_transform_2d(i,Transform2D(0.,Vector2(x,y)))
		campo.set_instance_color(i,shade)
		campo.set_instance_custom_data(i,Color(x,h,9.+13.*sin(i),0.))
	var lote=MultiMeshInstance2D.new()
	lote.multimesh=campo
	viento=ShaderMaterial.new()
	viento.shader=preload("res://scripts/combat/espigas.gdshader")
	lote.material=viento
	lote.show_behind_parent=true
	add_child(lote)
func _process(_dt):
	if viento:viento.set_shader_parameter("pulso",Vector2(farm.clock,farm.dark))
	breeze+=_dt
	var frame:=int((breeze if omen else farm.clock)*60)
	if tick!=frame:
		tick=frame
		queue_redraw()

func _draw():
	var time:float=breeze if omen else farm.clock
	if omen:
		_border(time)
		return
	if foreground:
		if farm.clip not in ["campo","cosechar","segar"]: return
		var field:bool=farm.clip=="campo"
		var heavy:bool=farm.clip=="cosechar"
		var progress:float=farm.age/farm.duration
		for i in (44 if field else 32):
			var u:=fmod(i*0.618034,1.0)
			var phase:=progress-(absf(u-.42)*.48 if field else (1-u)*.32)
			var growth:=smoothstep(.03,.38,phase)*(1-smoothstep(.76,1,progress))
			if growth<.01:continue
			var x:=835+u*866 if field else 210+u*853
			var h:float=(185 if field else (142 if heavy else 98))*(.73+.22*sin(17.1*i)+.19*cos(i*8.12))
			var base:=Vector2(x,farm.feet().y+2+sin(i*9.13)*16)
			var bend:float=growth*h*((u-.45)*.7 if field else -.5)+sin(i+time*7)*12+growth*22*cos(11.4*i)
			var gold:=Color("ffce70").lerp(Color("884128"),.42+.38*cos(i*1.38))
			gold.a=growth*(.74+.23*cos(i*7.2))
			stalk(base,h*growth,bend,gold,1.7)
			var mote:=base+Vector2(bend,-h*growth)-Vector2(35*phase,phase*(38+i%5*19))
			draw_line(mote,mote+Vector2(3,6),Color(1,.87,.5,growth),2,true)
		return
	for i in range(0,304,5):
		var x:=fmod(i*733.9,1920.)
		var depth:=.5+.5*sin(i*41.6)
		var y:=506+depth*87+sin(i*3.1)*18
		var wind:=sin(time*2.1-x*.006)+.42*sin(time*3.4-x*.012)
		var shade:=Color("93612f").lerp(Color("efd089"),.45+.45*sin(13*i))
		shade=shade.lerp(Color("806a66"),farm.dark*.76)
		shade.a=.17+depth*.28
		var seed_pos:=Vector2(fposmod(x+time*32,1920),y-124+22*sin(i+time))
		draw_line(seed_pos,seed_pos+Vector2(5,wind*2),shade,1.7,true)

func _border(time:float):
	# Espigas a contraluz, en los márgenes del folio de augurio.
	var view:=get_viewport_rect().size
	for i in 208:
		var x:=fmod(i*743.73,view.x)
		var edge:=1.-smoothstep(.0,.34,minf(x,view.x-x)/view.x)
		var h:=(120.+edge*350.)*(.63+.21*sin(i*7.1)+.16*cos(i*1.9))
		var wind:=sin(1.87*time-.006*x)+.36*sin(time*3.23-.014*x)
		var ink:=Color("573820").lerp(Color("e8be78"),.47+.45*sin(13*i))
		ink.a=.35+.24*sin(i*2.41)
		stalk(Vector2(x,view.y+21.+sin(i)*26.),h,h*(.12*wind+.11*sin(i*3.6)),ink,2.0)

func stalk(base:Vector2,h:float,sway:float,paint:Color,weight:float):
	var tip:=base+Vector2(sway,-h)
	var mid:=base+Vector2(sway*.23,-h*.53)
	var dir:=(tip-mid).normalized()
	var cross:=dir.orthogonal()
	var scale_unit:=minf(h*.009,weight)
	var stem:=PackedVector2Array([base])
	for n in range(1,7):
		var u:=n/6.0
		stem.append(base+Vector2(sway*u*u,-h*u))
	var colors:=PackedColorArray()
	for n in stem.size():
		colors.append(Color(paint.darkened(.38),paint.a*(.08+.72*n/6.0)))
	draw_polyline_colors(stem,colors,weight,true)
	var strokes:=PackedVector2Array()
	var grain:=PackedVector2Array()
	for k in 9:
		var node:=tip-dir*(k*3.65*scale_unit)
		var edge:=node+(dir*5+cross*(3.6 if k%2 else -3.6))*scale_unit
		grain.append(node)
		grain.append(edge)
		strokes.append(edge)
		strokes.append(edge+dir*(13-k*.75)*scale_unit)
	if scale_unit<.06:return
	draw_multiline(grain,paint,2.15*scale_unit,true)
	if foreground:
		for k in range(0,grain.size(),4):
			draw_line(grain[k]+cross,grain[k+1],Color(paint.lightened(.38),paint.a),1.4,true)
	draw_multiline(strokes,paint,.65*weight,true)
	if foreground and h>8:
		draw_colored_polygon(PackedVector2Array([mid,mid+Vector2(5,-h*.12),mid+Vector2(26,-h*.24)]),paint)
