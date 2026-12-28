extends Node

var channels:Dictionary={}
var since:=-10.
var t:=0.
var wound_index:=0

func setup(keys:Array):
	var bus:=&"V162_Sala" if AudioServer.get_bus_index(&"V162_Sala")>=0 else &"SFX"
	for k in keys:
		var sound:=AudioStreamWAV.load_from_file("res://huella213/"+k+".wav")
		channels[k]=[]
		# Los impactos rápidos no pueden silenciar el ataque ni el regreso.
		for i in (3 if k=="herida" else 1):
			var player:=AudioStreamPlayer.new()
			player.bus=bus
			player.stream=sound
			player.volume_db=-2.
			add_child(player)
			channels[k].append(player)

func _process(dt):
	t+=dt

func cue(k:String):
	var slot:=0
	if k=="herida":
		if t-since<.19:return
		since=t
		slot=wound_index
		wound_index=(wound_index+1)%channels[k].size()
	var player:AudioStreamPlayer=channels[k][slot]
	player.play()
	print("FX213 ",k," ",Engine.get_process_frames()," ",player.bus," ",player.playing)
