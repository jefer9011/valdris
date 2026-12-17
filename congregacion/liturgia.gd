extends RefCounted
const JEFE=preload("res://resources/enemies/la_congregacion.tres")
const PUNO=preload("res://resources/enemies/minion_golpeador.tres")
const LLANTO=preload("res://resources/enemies/minion_susurrador.tres")
const EMOCIONES=["Júbilo","Furia","Inquietud","Pena","Silencio","Espanto","Desprecio"]
const MASCARA={"Rogar":2,"Aplastar":1,"Congregarse":0,"Gritar al Cielo":5,"Sepultar":4,"El Coro Desatado":0,"Manos del Coro":6,"El Último Cántico":3}
const RUEDA=[0,2,1,4,3,6,5]
const BONUS=4
const GRIETA=10
var memorias:=[[],[],[],[],[],[],[]]
var rotas:=[false,false,false,false,false,false,false]

func receptora(i:int)->int:
	if i<0 or i>=7 or rotas[i]:return -1
	for n in range(1,7):
		var vecina:int=RUEDA[(RUEDA.find(i)+n)%7]
		if not rotas[vecina]:return vecina
	return -1

func romper(i:int)->bool:
	if i<0 or i>=7 or rotas[i]:return false
	var dest:=receptora(i)
	rotas[i]=true
	if dest>=0:
		memorias[dest].append(i)
		memorias[dest].append_array(memorias[i])
	memorias[i].clear()
	return true
