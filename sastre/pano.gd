extends RefCounted
# Cadenas de pliegues suspendidos del canesú. Las mangas llevan su propio impulso.
const NX=16
const NY=18
var mesh:=ArrayMesh.new()
var points:=PackedVector2Array()
var uv:=PackedVector2Array()
var indices:=PackedInt32Array()
var displacement:=PackedVector2Array()
var speed:=PackedVector2Array()
var previous:=Vector2.ZERO
var last_frame:=-1

func _init():
	points.resize((NX+1)*(NY+1))
	uv.resize(points.size())
	displacement.resize(5)
	speed.resize(5)
	for j in NY:
		for i in NX:
			var a:=i+j*(NX+1)
			var b:=a+NX+1
			indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))

func advance(dt:float,time:float,anchor:Vector2):
	var delta:=anchor-previous
	previous=anchor
	for j in 5:
		var prev:=Vector2.ZERO if j==0 or j>=3 else displacement[j-1]
		var wind:=Vector2(13*sin(3*time-j*.83)+6*sin(time*4.3+j),3*cos(time*3+j))
		var force:Vector2=(prev*.56+wind*(.55 if j>=3 else 1.)-displacement[j])*(96 if j>=3 else 65)
		speed[j]+=(force-speed[j]*9.)*dt
		var carry:=.19 if j>=3 else .12+j*.135
		displacement[j]=(displacement[j]+speed[j]*dt-delta*carry).limit_length(17 if j>=3 else 47)

func build(frame:int,rect:Rect2,pivot:Vector2,atlas_size:Vector2,time:float,weight:float):
	for j in NY+1:
		var y:=float(j)/NY
		var lower:=smoothstep(.42,.98,y)
		var section:=lower*1.999
		var hem:=displacement[int(section)].lerp(displacement[int(section)+1],fmod(section,1.))
		for i in NX+1:
			var x:=float(i)/NX
			var idx:=j*(NX+1)+i
			var p:=rect.position+Vector2(x,y)*rect.size
			if last_frame!=frame:uv[idx]=p/atlas_size
			var sleeve:=smoothstep(.16,.42,absf(x-.5))*smoothstep(.14,.53,y)*(1.-smoothstep(.65,.84,y))
			var fold:=Vector2(6*sin(10*x+time*3.8-5*y),3*cos(x*16+time*4-y*6))
			var shift:Vector2=(hem+fold)*lower+displacement[3 if x<.5 else 4]*sleeve
			# No desplazar la mano armada ni el acero.
			if frame in [2,3,4] and x<.45:shift*=smoothstep(.47,.77,y)
			points[idx]=p-pivot+shift*weight
	last_frame=frame
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
