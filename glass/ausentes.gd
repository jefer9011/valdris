extends Node2D
# White articulated mask, sampled through the leaded glass.
var time:=0.
var end_time:=-1.
const W:=Color.WHITE
func limb(a:Vector2,b:Vector2,c:Vector2,r:float,tip:=.55):
	var prev:=a
	for j in range(1,10):
		var u:=j/9.
		var p:=a.lerp(b,u).lerp(b.lerp(c,u),u)
		var radius:=lerpf(r,tip,u)
		draw_line(prev,p,W,2.*radius,true)
		draw_circle(prev,radius,W)
		prev=p
func creature(i:int,root:Vector2,mag:Vector2):
	var beat:=fposmod(time+float([.2,4.1,2.7][i]),float([6.2,7.4,5.3][i]))
	var reach:=smoothstep(.8,1.5,beat)*(1.-smoothstep(2.1,2.87,beat))
	var snap:=smoothstep(1.54,1.64,beat)*(1.-smoothstep(1.74,2.19,beat))
	var f:=clampf((end_time-float([.04,.35,.19][i]))/.93,0.,1.)
	if f>=1.:return
	var jerk:=sin(f*PI)
	var t:=time+i*3.9
	var twist:=.05*sin(t*1.6)+.27*reach-.45*snap+jerk*.6*sin(22.*f)
	var tilt:=Vector2(8.*sin(t)+24.*reach-21.*snap+jerk*20.*sin(31.*f),-19.*reach+12.*snap-jerk*26.)
	var shoulder:=Vector2(0,-49)+tilt*.45
	var head:=Vector2(-16,-124)+tilt
	draw_set_transform(root,twist*.29,mag)
	limb(Vector2(5,111),Vector2(29,4),shoulder,7,30)
	for j in 16:
		var x:=sin(j*17.8)
		limb(shoulder+Vector2(18*x,0),Vector2(58*x+12*sin(j+t),22+j*4),Vector2(49*x+27*sin(.66*t+j),110+j*5),6.-j*.25)
	limb(shoulder,shoulder+Vector2(29,-40),head,16,8)
	for side in [-1.,1.]:
		var elbow:=shoulder+Vector2(side*(79+9*sin(t+side)),36.-reach*29.+jerk*38.*side)
		var claw:=shoulder+Vector2(side*107.-reach*12.,-34+side*29.-reach*42.+snap*28.-jerk*41.)
		limb(shoulder,shoulder+Vector2(side*56.,-21),elbow,17,5)
		limb(elbow,elbow+Vector2(side*23.,-26.),claw,6,3)
		for j in 4:
			var d:=Vector2.from_angle(-1.57+side*(j*.39-.55+twist))*(36+9*sin(j))
			limb(claw,claw+d*.86+Vector2(side*11.,1),claw+d,3.7)
		for j in 6:
			var at:=shoulder+Vector2(9,j*8.)
			limb(at,at+Vector2(side*(38-j*2),-16),at+Vector2(side*(37-j),22+j*2),5.)
	draw_set_transform(root+(head*mag).rotated(twist*.29),twist,mag)
	draw_circle(Vector2.ZERO,22.,W)
	if i==1:
		for j in 13:
			var axis:=Vector2.from_angle(PI+.26*j+twist*.21)
			var q:=axis*(48+24*sin(j*4.2))
			limb(axis*10.,q.rotated(.45),q,6.)
			limb(q*.64,q*.91,q.rotated(-.2)*1.14,2.)
		for j in 7:
			limb(Vector2(j*5-16,6),Vector2(j*6-24,26),Vector2(j*4-22,29+18*sin(j*1.7)+jerk*41),3.)
	else:
		var gape:=reach*19.+jerk*43.
		limb(Vector2(3,-6),Vector2(58,-12),Vector2(74,25),14.)
		limb(Vector2(1,10),Vector2(39,30+gape),Vector2(62,20+gape),8.)
		for j in 7:
			limb(Vector2(-5,0),Vector2(-46-j*6,-34+j*8),Vector2(-59-j*4,-60+j*15),6.)
	draw_set_transform(Vector2.ZERO)
func _draw():
	creature(0,Vector2(525,295),Vector2(.76,.86))
	creature(1,Vector2(839,274),Vector2(1.07,.96))
	creature(2,Vector2(1167,236),Vector2(-.76,-.90))
