extends Node
const U=preload("res://scripts/ui/ritual/umbral.gd")
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	_probar_fondos()
	var v=U.Visitas.new()
	# Encontrar un acierto reproducible y repetirlo justo antes de ambos límites.
	v.azar.seed=377
	var estado:int=v.azar.state
	while v.azar.randi_range(1,U.Visitas.FRECUENCIA)!=1:
		estado=v.azar.state
	v.azar.state=estado
	assert(v.elegir("mapa",1000))
	var intervalo=U.Visitas.new()
	intervalo.azar.state=estado
	assert(intervalo.elegir("mapa",1000))
	intervalo.azar.state=estado
	for i in U.Visitas.INTERVALO:
		assert(not v.elegir("puerta",1001+i))
		assert(not intervalo.elegir("combate",100000+i))
	assert(intervalo.elegir("combate",100999))
	v.azar.state=estado
	assert(not v.elegir("puerta",1000+U.Visitas.SILENCIO_MS-1))
	assert(not v.elegir("mapa",1000+U.Visitas.SILENCIO_MS))
	assert(v.elegir("puerta",1000+U.Visitas.SILENCIO_MS))
	v=U.Visitas.new()
	v.azar.seed=599
	var total:=0
	var previo:=-99
	var ultimo:=""
	var cuenta:={}
	for i in 120000:
		var tipo:String=["mapa","combate","mapa","augurio","mapa","puerta"][i%6]
		if v.elegir(tipo,3500*i):
			assert(i-previo>U.Visitas.INTERVALO and (i-previo)*3500>=U.Visitas.SILENCIO_MS)
			assert(ultimo!=tipo)
			ultimo=tipo
			previo=i
			total+=1
			cuenta[tipo]=cuenta.get(tipo,0)+1
		assert(not v.elegir("inicio",i*3500))
		assert(not v.elegir("retorno",i*3500))
	assert(cuenta.size()==4)
	print("VISITAS ",total," / 120000  ",cuenta)
	get_tree().quit()

func _probar_fondos():
	var v=U.Visitas.new()
	v.azar.seed=401
	for lugar in ["segador","segador","jauria","capitan","bailarin"]:
		var estado:int=v.azar.state
		while v.azar.randi_range(1,5 if lugar=="segador" else 12)!=1:
			estado=v.azar.state
		v.azar.state=estado
		var inicio:int=v.hasta
		assert(not v.fondo("otro",inicio))
		assert(v.fondo(lugar,inicio))
		assert(v.anterior==lugar and v.hasta==inicio+U.Visitas.SILENCIO_MS)
		v.azar.state=estado
		assert(not v.fondo(lugar,v.hasta))
		for i in U.Visitas.INTERVALO:
			assert(not v.elegir("mapa",v.hasta))
		assert(not v.fondo(lugar,v.hasta-1))
		assert(v.azar.state==estado)
