extends RefCounted
static func symbol(canvas:CanvasItem,p:Vector2,key:String,col:Color,unit:=1.):
	var lines:Array
	match key:
		"crown":
			lines=[[-14,7,-16,-10,-7,-2,0,-15,7,-2,16,-10,14,7,-14,7],[-12,12,12,12],[0,-4,3,1,0,4,-3,1,0,-4]]
		"wound":
			lines=[[-8,-11,-2,-15,-7,-1,-2,-4,-11,13,-9,2,-13,5,-8,-11],[6,-10,12,-14,6,1,11,-3,1,14,4,1,0,4,6,-10]]
		"mirror":
			lines=[[0,-16,10,-10,10,10,0,16,-10,10,-10,-10,0,-16],[-5,2,3,-6],[-2,6,5,-1]]
		"guard":
			lines=[[0,-16,13,-11,11,4,7,11,0,16,-7,11,-11,4,-13,-11,0,-16],[0,-12,0,11],[-8,-6,8,-6]]
		"eye":
			lines=[[-17,0,-8,-7,0,-9,8,-7,17,0,8,7,0,9,-8,7,-17,0],[0,-6,3,0,0,6,-3,0,0,-6],[0,-18,0,-13],[0,13,0,18]]
		"star":
			lines=[[0,-16,4,-4,14,0,4,4,0,16,-4,4,-14,0,-4,-4,0,-16]]
		"curse":
			lines=[[-12,-11,0,1,12,-11],[-12,0,0,12,12,0],[0,-16,0,-7]]
		"pierce":
			# Escudo partido por una espada en diagonal: ataque que rompe el bloqueo.
			lines=[[0,-16,13,-11,12,-3],[-12,-3,-13,-11,0,-16],[-9,6,-7,11,0,16,7,11,10,6],[16,-17,-9,8],[-13,4,-5,12],[-9,8,-15,15]]
		_:
			lines=[[-8,4,7,-12,15,-15,12,-6,-4,9],[-13,0,0,13],[-7,7,-14,14],[-16,12,-12,16],[-4,5,10,-10]]
	for line in lines:
		var points:=PackedVector2Array()
		for i in range(0,line.size(),2):points.append(p+Vector2(line[i],line[i+1])*unit)
		canvas.draw_polyline(points,col,2.35*unit,true)
