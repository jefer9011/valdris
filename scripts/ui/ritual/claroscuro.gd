extends Node2D
## Polvo en los haces de la capilla. Dos profundidades y pulsos largos.
var elapsed:=0.0
var stamp:=-1
var battle
func _process(delta):
	elapsed+=delta
	var frame:=int(elapsed*24)
	if frame!=stamp:
		stamp=frame
		queue_redraw()

func _draw():
	var night:=1-smoothstep(15,54,battle.sanity_manager.current_sanity)
	var pigment:=Color("ffc975").lerp(Color("a898ff"),night)
	var breeze:=sin(elapsed*.53)*14
	for j in 3:
		var shift:=Vector2(516+102*j+breeze,76)
		var beam:=PackedVector2Array([shift,shift+Vector2(54,0),shift+Vector2(514,550),shift+Vector2(312,550)])
		draw_colored_polygon(beam,Color(pigment,.022+.009*sin(elapsed*.75+j*2)))
	for i in 102:
		var near:bool=i%4==1
		var life:=fposmod(.618*i+elapsed*(.108 if near else .061),1.0)
		var y:=145+life*501
		var x:=570+fmod(i*87.38,281.)+.62*y+sin(elapsed*.73+i*3.9)*29+breeze
		var glint:=pow(.5+.5*sin(elapsed*(1.7+i%3)+i),3)
		var a:=sin(life*PI)*(.2+.6*glint)
		var r:=1.7 if near else .94
		var pos:=Vector2(x,y)
		draw_circle(pos,r,Color(pigment,a),true,-1,true)
		if near:draw_circle(pos,r*3,Color(pigment,a*.11),true,-1,true)
