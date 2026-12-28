extends Node
## Dos reproductores por pliego. Los fondos son bucles y los detalles usan
## fragmentos de las mismas grabaciones, con ataques alineados al grabado.
const BANK = {
	"ascuas":preload("res://audio/estampas/ascuas.wav"),
	"bronce":preload("res://audio/estampas/bronce.wav"),
	"rio":preload("res://audio/estampas/rio.wav"),
	"vidrio":preload("res://audio/estampas/vidrio.wav"),
	"lino":preload("res://audio/estampas/lino.wav"),
	"voces":preload("res://audio/estampas/voces.wav"),
	"trigo":preload("res://audio/estampas/trigo.wav"),
	"huesos":preload("res://audio/estampas/huesos.wav")
}
# Pico de cada gesto en segundos, medido después del fundido del bucle.
const PEAKS = {
	"ascuas":[17.05,24.45,1.30],"bronce":[6.50,9.20,5.15],
	"rio":[8.05,5.00,10.95],"vidrio":[20.50,4.35,17.55],
	"lino":[3.50,1.90,6.50],"voces":[5.05,6.45,11.90],
	"trigo":[9.90,1.65,14.55],"huesos":[3.55,5.65,7.20]
}
# Fondo, dB, velocidad, detalle, dB, velocidad, primer máximo, periodo.
const ROOMS = {
	"R":["ascuas",-15.,.94,"ascuas",-19.,1.09,1.87,TAU/3.1*2.],
	"hoguera_campana":["ascuas",-17.,.82,"bronce",-19.,.57,TAU/1.8,TAU/1.8*2.],
	"hoguera_barca":["ascuas",-19.,1.04,"rio",-15.,.91,1.18,TAU/2.1],
	"T":["vidrio",-16.,.91,"huesos",-21.,.74,2.53,TAU/3.1*3.],
	"botica_polilla":["vidrio",-18.,.77,"lino",-15.,1.32,.51,TAU/3.1*2.],
	"botica_agua":["rio",-18.,1.12,"vidrio",-16.,1.08,.5/.21,1./.21],
	"callador":["lino",-24.,.62,"bronce",-18.,1.17,2./2.9,13./2.9],
	"luto":["trigo",-23.,.72,"lino",-16.,.85,.50/.205,1./.205],
	"grajo":["trigo",-15.,1.,"bronce",-22.,.76,TAU/1.7,TAU/1.7*2.],
	"campana":["trigo",-23.,.64,"bronce",-16.,.49,1.54,TAU/2.4*3.],
	"pozo":["voces",-15.,.83,"rio",-18.,1.12,.50/.32,1./.32],
	"mercader":["voces",-19.,.68,"lino",-18.,.73,PI/3.6,TAU/1.8],
	"oraculo":["voces",-22.,.60,"huesos",-14.,.88,.5/.54,1./.54],
	"teatro":["lino",-24.,.52,"voces",-15.,.78,PI/1.74,TAU/.87],
	"barca":["rio",-18.,.88,"lino",-23.,.65,2.95,TAU/2.4*2.],
	"velo":["lino",-23.,.72,"vidrio",-23.,1.13,.50/.13,1./.13],
	"bronce":["trigo",-23.,.69,"lino",-23.,.61,2.90,TAU],
	"aula":["voces",-19.,.56,"rio",-19.,.76,2.65,TAU],
	"A":["trigo",-16.,.84,"huesos",-21.,.73,PI/2.,TAU],
	"P":["vidrio",-19.,.69,"rio",-21.,1.19,1.54,PI*2.]
}
var bed:=AudioStreamPlayer.new()
var detail:=AudioStreamPlayer.new()
var profile:Array
var start_offset:=0.
var elapsed:=0.
var next_hit:=0.
var count:=0
var picture:TextureRect
var animated:=false
var closing:=false
var age:=100.
var duration:=0.

static func attach(art:TextureRect,key:String,motion:bool):
	if not ROOMS.has(key):return
	var room:=new()
	room.profile=ROOMS[key]
	room.start_offset={"hoguera_campana":8.4,"hoguera_barca":19.6,"botica_polilla":12.1,"campana":17.6,"mercader":6.1,"teatro":3.2,"aula":8.1,"bronce":10.8,"velo":2.8,"oraculo":3.6,"A":19.1,"P":7.1}.get(key,0.)
	room.picture=art
	room.animated=motion
	AudioManager.add_child(room)
	art.tree_exiting.connect(room.release,CONNECT_ONE_SHOT)

func _ready():
	add_to_group("ambiente_estampa")
	for player in [bed,detail]:
		add_child(player)
		player.bus=AudioManager.mix162.FX
		player.volume_db=-70.
	bed.stream=BANK[profile[0]]
	bed.pitch_scale=profile[2]
	detail.stream=BANK[profile[3]]
	detail.pitch_scale=profile[5]
	next_hit=profile[6]
	bed.play(start_offset)

func _process(delta:float):
	if closing:return
	elapsed+=delta
	if animated and picture.material is ShaderMaterial:
		picture.material.set_shader_parameter("clock",elapsed)
	var audible:=picture.is_visible_in_tree()
	var gain:=smoothstep(0.,.92,elapsed) if audible else 0.
	bed.volume_db=profile[1]+linear_to_db(maxf(.001,gain))
	age+=delta
	if elapsed+.12>=next_hit:
		var peaks:Array=PEAKS[profile[3]]
		if audible and not detail.playing:
			var offset:float=peaks[count%peaks.size()]
			detail.volume_db=-70.
			detail.play(maxf(0.,offset-.12*detail.pitch_scale))
			age=0.
			duration=minf(1.85,profile[7]*.78)
		count+=1
		next_hit+=profile[7]
		if next_hit<elapsed:next_hit=elapsed+profile[7]
	if detail.playing:
		var env:=smoothstep(0.,.072,age)*(1.-smoothstep(.26,duration,age))
		detail.volume_db=profile[4]+linear_to_db(maxf(.001,env*gain))
		if age>=duration:detail.stop()

func release():
	if closing:return
	closing=true
	set_process(false)
	if not is_inside_tree() or AudioManager._closing:
		queue_free()
		return
	var tail:=create_tween().set_parallel()
	for player in [bed,detail]:
		tail.tween_property(player,"volume_linear",.0001,.68 if player==bed else .38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tail.chain().tween_callback(queue_free)
