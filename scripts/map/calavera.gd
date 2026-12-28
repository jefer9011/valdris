extends Node3D
## Ejes locales en los cóndilos, apoyo del filo y centro del párpado.
const MATERIAL = preload("res://shaders/ui/hueso.gdshader")
const PARTES = [
	preload("res://art/mapa/carcosa/skull.res"),preload("res://art/mapa/carcosa/jaw.res"),
	preload("res://art/mapa/carcosa/veil.res"),preload("res://art/mapa/carcosa/knife.res"),
	preload("res://art/mapa/carcosa/eye.res"),preload("res://art/mapa/carcosa/iris.res")
]
const BISAGRA = Vector3(0,-.15,.07)
const MORDIDA = Vector3(0,-.517,.879)
const OJO = Vector3(-.955,-.508,.96)
var partes: Array[MeshInstance3D] = []

func _init():
	for i in PARTES.size():
		var pieza := MeshInstance3D.new()
		pieza.mesh = PARTES[i]
		var mat := ShaderMaterial.new()
		mat.shader = MATERIAL
		mat.set_shader_parameter("parte",i)
		pieza.material_override = mat
		add_child(pieza)
		partes.append(pieza)

func pivote(p:Vector3, b:Basis) -> Transform3D:
	return Transform3D(b,p-b*p)

func posar(t:float, edad:float, giro:Vector2, activo:bool):
	var atencion := smoothstep(0.,.44,edad) if activo else 0.
	var abrir := smoothstep(.03,.48,edad)*(1.-smoothstep(.83,1.04,edad))
	var rebote := maxf(edad-1.04,0.)
	var golpe := sin(rebote*26.)*exp(-rebote*10.)
	var inclinar := -.59+atencion*(.32+giro.x*.64)
	basis = Basis(Vector3.RIGHT,.23+atencion*giro.y*.21)*Basis(Vector3.UP,inclinar)*Basis(Vector3.BACK,-.055+.055*atencion)
	position.x = .12-.32*maxf(0.,inclinar)
	var boca := pivote(BISAGRA,Basis(Vector3.RIGHT,.22*abrir+.052*golpe))
	partes[1].transform = boca
	var peso := smoothstep(.13,.67,edad)*(1.-smoothstep(.87,1.13,edad))
	var hoja := boca*pivote(MORDIDA,Basis(Vector3.BACK,-.059+.17*peso-.085*golpe))
	partes[3].transform = hoja
	var parpado := smoothstep(.19,.58,edad)*(1.-smoothstep(3.1,3.43,edad))
	parpado *= smoothstep(.0,.105,absf(edad-1.68))
	var ojo := hoja*pivote(OJO,Basis.from_scale(Vector3(1.,maxf(.012,parpado),1.)))
	partes[4].visible = parpado > .015
	partes[5].visible = parpado > .015
	partes[4].transform = ojo
	partes[5].transform = ojo.translated_local(Vector3(.076*giro.x,.008*sin(t*3.),0.))
	for i in partes.size():
		partes[i].material_override.set_shader_parameter("luz",atencion)
