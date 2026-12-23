extends RefCounted
## El último nudo. El saldo de la partida viaja con run_metrics.listener.
## Solo se traslada al perfil al archivar la expedición.
static func iniciar(estado: Dictionary, memoria: Dictionary, ensayo: bool) -> void:
	if ensayo or estado.has("reves") or int(memoria.get("final146", 0)) != 2:
		return
	estado.reves = {
		"deuda": clampi(int(memoria.get("debt149", 0)), 0, 3),
		"roto": false, "nueva": false, "diferido": false, "resto": false,
		"agua": false, "soltado": false, "precio": -1
	}

static func cobrar(r: Dictionary, opcion: int, combate) -> int:
	if r.is_empty() or r.diferido or r.deuda <= 0 or opcion not in [0, 1, 2]:
		return 0
	var pago := mini(2, r.deuda)
	r.deuda -= pago
	r.resto = r.deuda == 1
	r.nueva = false
	r.diferido = true
	if opcion == 0:
		combate.player_max_health = maxi(1, combate.player_max_health - 2)
		RunState.player_max_health = combate.player_max_health
		combate.player_current_health = mini(combate.player_max_health, combate.player_current_health)
	else:
		r.precio = opcion
	return pago

static func entrar(r: Dictionary, combate) -> void:
	if r.is_empty(): return
	var precio: int = r.precio
	r.precio = -1
	match precio:
		1: combate.sanity_manager.change_sanity(-3)
		2: combate.player_block += 3

static func rescatar(r: Dictionary, vista: bool, golpe: Dictionary, vida: int) -> bool:
	if r.is_empty() or r.roto or vida <= 0 or golpe.health > 0:
		return false
	r.roto = true
	r.nueva = r.deuda < 3
	r.deuda = mini(3, r.deuda + 1)
	if vista: r.diferido = true
	golpe.lost = vida - 1
	golpe.health = 1
	return true

static func cisterna(r: Dictionary) -> bool:
	if r.is_empty() or r.agua: return false
	r.agua = true
	if not r.resto: return false
	r.resto = false
	r.deuda -= 1
	r.soltado = true
	return true

static func forma(r: Dictionary) -> Vector3:
	# Lino antiguo, pliegues superpuestos, cicatriz del rescate reciente.
	var viejo := int(r.deuda) - int(r.nueva)
	return Vector3(float(viejo > 0), clampf((viejo - 1) * 0.5, 0., 1.), float(r.nueva))
