extends RefCounted
## En coordenadas del atlas de Clea. El metal cede, el reflejo queda suspendido.
const TIME := 0.84
const AMBER := Color("e3aa55")
const LIGHT := Color("fff0bd")
const SHADOW := Color("100c18")

static func draw(c:Node2D,age:float,school:int) -> void:
	var t:=age/TIME
	if t>=0.997:return
	var strike:=1.0-smoothstep(0.02,0.24,t)
	var fade:=1.0-smoothstep(0.46,1.0,t)
	var opening:=1.0-pow(1.0-minf(t*3.6,1.0),3.0)
	var at:=Vector2(89-16*sin(PI*minf(1,t*1.8))+19*smoothstep(.2,.8,t),-161-16*t)
	match school:
		1:
			_martyr(c,at,t,fade,opening)
			return
		2:
			_rift(c,at,t,fade,opening)
			return
		3:
			_mind(c,at,t,fade,opening)
			return
	var r:=13+opening*32+12*t
	c.draw_set_transform(at,-.16,Vector2(.52+.28*opening,1))
	for i in 5:
		c.draw_circle(Vector2.ZERO,r+3*i,Color(SHADOW,.058*fade),true,-1,true)
	c.draw_circle(Vector2.ZERO,r,Color(SHADOW,.41*fade),true,-1,true)
	# Un eclipse incompleto. Dos filos recorren el contorno en sentidos opuestos.
	for side in [-1,1]:
		var a:float=side*(.16+t*.69)
		var b:float=side*(.35+opening*PI+t*.22)
		for j in [3,1,0]:
			c.draw_arc(Vector2.ZERO,r,a,b,40,Color(AMBER,fade*[.95,.25,0,.08][j]),.85+j*3,true)
		c.draw_arc(Vector2.ZERO,r+6,a,b*.76,30,Color(LIGHT,.55*fade),.86,true)
		c.draw_arc(Vector2.ZERO,r-3,a,a+side*1.9,22,Color(LIGHT,fade),1.06,true)
	c.draw_set_transform(Vector2.ZERO)
	# Las esquirlas vuelven hacia el punto de impacto contra su propio impulso.
	for i in 29:
		var u:=clampf((t-.004*(i%9))*1.08,0,1)
		var a:=sin(i*31.71)*1.32-.22
		var dist:float=(28+fmod(i*51.39,106))*sin(pow(u,.54)*PI)
		var dir:=Vector2.from_angle(a+u*.46)
		var p:=at+dir*dist+Vector2(0,24*u*u)
		var tail:=dir*(2+11*strike+6*u)
		c.draw_line(p,p+tail,Color(AMBER,.78*fade),.7+i%3*.35,true)
		if i%4==0:c.draw_circle(p,1.55,Color(LIGHT,fade),true,-1,true)
	# Los puntos se unen durante el repliegue y dejan una constelación incompleta.
	var chain:=PackedVector2Array()
	for i in 7:
		var phase:=float(i)/6.0
		var direction:=Vector2.from_angle(-1.20+phase*2.28+.30*t)
		var pos:=at+direction*(r*(1.15+.42*t)+sin(i*4.78)*10)
		chain.append(pos)
		c.draw_circle(pos,1.1+float(i%3)*.47,Color(LIGHT,fade*opening),true,-1,true)
	c.draw_polyline(chain,Color(AMBER,.68*fade*opening),.88,true)
	var center:=at+Vector2(14*strike,0)
	var size:float=fade*(8+19*strike+7*sin(PI*t))
	# Triangular en coordenadas locales evita vértices coincidentes al desvanecerse.
	c.draw_set_transform(center, 0, Vector2.ONE * size)
	for j in 4:
		var axis:=Vector2.from_angle(PI*.5*j-.13)
		var tip:=axis*(1.45 if j%2 else .78)
		var wing:=axis.orthogonal()*.16
		c.draw_colored_polygon([-wing,tip,wing],Color(LIGHT,fade))
	c.draw_set_transform(Vector2.ZERO)
	if strike>0:
		c.draw_line(center-Vector2(52,0)*strike,center+Vector2(109,0)*strike,Color(LIGHT,strike),1.55,true)

# Martirio · las espinas perforan el círculo y la sangre asciende al filo.
static func _martyr(c:Node2D,p:Vector2,t:float,fade:float,opening:float):
	var red:=Color("d53e35")
	var r:=14+opening*34
	c.draw_circle(p,r,Color(Color("440b14"),.47*fade))
	for j in 2:
		var path:=PackedVector2Array()
		for i in 65:
			var a:=TAU*i/64.0
			path.append(p+Vector2.from_angle(a)*(r+5*sin(5*a+PI*j+6*t)))
		c.draw_polyline(path,Color(red,fade),3.4,true)
		c.draw_polyline(path,Color(AMBER,fade*.95),.94,true)
	for i in 15:
		var angle:=i*TAU/15-0.7*t
		var d:=Vector2.from_angle(angle)
		var base:=p+d*r
		var side:=d.orthogonal()
		var tip:=base+(d*float(13+13*(i%3))+side*13)*maxf(.04,opening)
		c.draw_colored_polygon([base-side*6,tip,base+side*4],Color(red,fade))
		c.draw_line(base-side*6,tip,Color(LIGHT,.9*fade),1.1,true)
		var u:=clampf(t*1.4-(i%4)*.09,0,1)
		var drop:=tip+Vector2(17*sin(i+u*4),-95*u*u)
		c.draw_line(drop,drop+Vector2(1,19*u),Color(red,fade),2.3,true)
		c.draw_circle(drop,2.6,Color(Color("ff8272"),fade),true,-1,true)

# Herejía · una incisión oblicua absorbe las esquirlas en sentido inverso.
static func _rift(c:Node2D,p:Vector2,t:float,fade:float,opening:float):
	var purple:=Color("b899ed")
	var width:=opening*(1.-smoothstep(.36,.87,t))
	c.draw_set_transform(p,.44+t*.24)
	for layer in 4:
		if width<.02:break
		var points:=PackedVector2Array()
		for i in 32:
			var a:=TAU*i/32.0
			var w:float=sin(a)*(28+layer*4+sin(7*a+6*t)*5)*width
			points.append(Vector2(w,cos(a)*(73+layer*5)*opening))
		c.draw_colored_polygon(points,Color(SHADOW,.52*fade))
		points.append(points[0])
		c.draw_polyline(points,Color(purple,(1.-layer*.21)*fade),1.25,true)
	c.draw_line(Vector2(0,-89)*opening,Vector2(0,89)*opening,Color(LIGHT,fade),1.5,true)
	for i in 24:
		var u:=clampf((t-float(i%5)*.053)*1.38,0,1)
		var d:=Vector2.from_angle(i*2.4+u*2.6)
		var v:=d*(1-u)*(69+float(i%6)*12)
		var tip:=v+d.orthogonal()*13
		c.draw_colored_polygon([v,tip,v-d*7],Color(purple,fade*(1-u)))
		c.draw_line(v,tip,Color(AMBER,fade*(1-u)),1.1,true)
	c.draw_set_transform(Vector2.ZERO)

# Cordura · dos párpados se encuentran al resolverse el piano invertido.
static func _mind(c:Node2D,p:Vector2,t:float,fade:float,opening:float):
	var ice:=Color("a3d1d5")
	var blink:=opening*(1.-smoothstep(.33,.59,t))
	c.draw_set_transform(p,-.15)
	for i in 3:
		var u:=clampf((t-i*.12)*1.42,0,1)
		c.draw_set_transform(p+Vector2(0,45*u),-.15,Vector2(1,.25))
		c.draw_arc(Vector2.ZERO,10+u*104,0,TAU,54,Color(ice,sin(PI*u)*.8),1.75,true)
	c.draw_set_transform(p,-.15)
	for side in [-1,1]:
		var lid:=PackedVector2Array()
		for i in 25:
			var x:=i/12.-1.
			lid.append(Vector2(74*x*opening,side*blink*32*(1-x*x)))
		c.draw_polyline(lid,Color(SHADOW,fade),6,true)
		c.draw_polyline(lid,Color(ice,fade),1.7,true)
	if blink>.01:
		c.draw_set_transform(p,-.15,Vector2(1,blink))
		c.draw_circle(Vector2.ZERO,26,Color(SHADOW,.88*fade))
		c.draw_arc(Vector2.ZERO,23,0,TAU,44,Color(AMBER,fade),1.3,true)
		c.draw_set_transform(p+Vector2(12*sin(9*t),0),-.15,Vector2(1,blink))
		c.draw_circle(Vector2.ZERO,8,Color(ice,fade))
		c.draw_circle(Vector2(3,-3),3,Color(LIGHT,fade))
	c.draw_set_transform(Vector2.ZERO)
