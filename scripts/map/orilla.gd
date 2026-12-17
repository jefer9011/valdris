extends RefCounted
const TRACKS={
	"toque":preload("res://audio/escucha48/toque.wav"),
	"eco":preload("res://audio/escucha48/eco.wav"),
	"aliento":preload("res://audio/escucha48/aliento.wav"),
	"niebla":preload("res://audio/escucha48/niebla.wav")
}
const SIGNS=["guardar","cortar","llamar"]
const Astro=preload("res://scripts/ui/ritual/astro41.gd")

static func prior()->Dictionary:
	var entry:Dictionary=ProgressionManager.listener_memory.get("orilla",{})
	if RunState.practice or entry.get("uid","")==RunState.run_metrics.get("listener_uid",""):return {}
	return entry

static func next_chapter()->String:
	var visits:=int(prior().get("visits",0))
	if visits<2:return "barca" if visits==0 else "velo"
	return "bronce" if visits%2==0 else "aula"

static func save(id:String)->bool:
	if RunState.practice:return true
	var uid:String=RunState.run_metrics.get("listener_uid","")
	var memory:Dictionary=ProgressionManager.listener_memory
	var old:Dictionary=memory.get("orilla",{})
	if uid.is_empty() or old.get("uid","")==uid:return false
	memory.orilla={"uid":uid,"id":id,"visits":int(old.get("visits",0))+1}
	if ProgressionManager.save_progression()==OK:return true
	if old.is_empty():memory.erase("orilla")
	else:memory.orilla=old
	push_warning("No se pudo guardar el recuerdo de La Escucha.")
	return false

static func sound(host:Node,key:String,db:float,pitch:=1.):
	var player:=AudioStreamPlayer.new()
	player.stream=TRACKS[key]
	player.bus=AudioManager.mix162.BELL
	player.volume_db=db
	player.pitch_scale=pitch
	host.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

static func draw(canvas:Control,veil:bool,t:float,beat:float):
	var s:=canvas.size
	var bell:=s*(Vector2(.384,.595) if veil else Vector2(.699,.72))
	var amber:=Color("ffce81")
	var wave:=exp(-beat*1.55)
	for k in 9:
		canvas.draw_circle(bell,8.+k*8,Color(amber,.046*wave))
	for j in 3:
		var radius:float=(beat-j*.21)*89.
		if radius>0 and radius<156:
			canvas.draw_arc(bell,radius,-.18,PI+.18,48,Color(amber,.57*(1.-radius/156.)),1.2,true)
	if veil:
		var seam:=PackedVector2Array([Vector2(.34,.79),Vector2(.49,.76),Vector2(.58,.712),Vector2(.68,.69),Vector2(.76,.6),Vector2(.86,.533),Vector2(.982,.493)])
		var pos:=fposmod(t*.13,1.)*6.
		for i in 6:
			for j in 5:
				var p:=seam[i].lerp(seam[i+1],j*.2)
				var q:=seam[i].lerp(seam[i+1],j*.2+.12)
				var a:=exp(-absf(pos-i-j*.2)*2.5)
				canvas.draw_line(p*s,q*s,Color(amber,a*.84),2.,true)
	else:
		for j in 25:
			var f:=float(j)/25.
			var y:=.783+f*.102
			var x:=.677-.02*f+.013*sin(43*f+t*2.4)
			var width:=.008+.033*pow(sin(j*3.25+t*1.75),2)
			canvas.draw_line(Vector2(x-width,y)*s,Vector2(x+width,y)*s,Color(amber,(.22+wave*.5)*sin(PI*f)),1.4,true)
	for i in 49:
		var age:=fposmod(t*(.045+.009*(i%5))+.618*i,1.)
		var p:=Vector2(.5+.42*sin(i*5.7)+.045*sin(i+t*.7),1.-age)
		if not veil:p.y*=.55
		Astro.star(canvas,p*s,3. if i%8==0 else 1.5,Color(amber if veil else Color("b4d9ea"),.52*sin(PI*age)))
