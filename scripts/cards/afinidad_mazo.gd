extends RefCounted

# La afinidad visual por sí sola no confiere ninguna bonificación.
static func efecto(a:CardData,b:CardData)->String:
	match b.id:
		"bv_juicio":
			if a.id in ["bv_plegaria","bv_voto","bv_absolucion","bv_cera"]:
				return "Cada una aporta 1 de Luz. Juicio suma 5 de daño por carga, hasta +15."
		"bv_golpe":
			if a.id=="bv_cera":return "Prepara Fe para sumar 4 de daño al golpe."
		"bv_avanzar":
			if a.id=="bv_bronce":return "Prepara Martirio para infligir 5 de daño adicional."
		"bv_diezmo":
			if a.id=="bv_cilicio":return "Cada punto de vida que pagues con Cilicio añade 1 de daño a Diezmo."
			if a.self_damage>0:return "Diezmo suma 1 de daño por vida perdida, hasta +6."
		"bv_pira":
			if a.id=="bv_cilicio":return "Al agotarse, Cilicio añade 3 de daño a Pira, hasta un máximo de +9."
			if a.is_exhaust() or a.id=="bv_rito":return "Pira suma 3 de daño por carta agotada, hasta +9."
		"bv_egida":
			if a.id=="bv_cilicio":return "Si pagas 2 de vida, los 8 de Bloqueo de Cilicio pueden sumar 8 de daño a Égida."
			if a.id in ["bv_cenizas","bv_ofrenda","bv_rito"]:return "Activa Herejía para sumar 5 de daño a Égida." if a.id!="bv_rito" else "Agota otra carta con Rito para sumar 5 de daño a Égida."
			if a.block>0 or a.id in ["bv_hilo","bv_bronce"]:return "Égida consume tu Bloqueo y suma hasta 12 de daño."
		"bv_voz":
			if a.sanity_loss>0 or a.id in ["bv_hilo","bv_ofrenda","bv_cenizas"]:
				return "Si bajas a 25–49 de Cordura, Voz hace 8 de daño. Con 1–24 hace 10."
	if a.block_per_sacred_play>0 and b.is_sacred():return "Ganas %d de Bloqueo al jugar una carta sagrada."%a.block_per_sacred_play
	if a.block_per_sacred_card>0 and b.is_sacred():return "Conserva la carta sagrada en mano para ganar Bloqueo al empezar el turno."
	if a.strength_on_sanity_loss>0 and b.sanity_loss>0:return "Perder Cordura activa la ganancia de Fuerza."
	if a.vulnerable_apply>0 and b.bonus_damage_vulnerable>0:return "Vulnerable permite infligir %d de daño adicional."%b.bonus_damage_vulnerable
	if a.next_attack_multiplier>1 and b.damage>0:return "Multiplica por %d el daño del próximo ataque."%a.next_attack_multiplier
	if a.sanity_restore>0 and b.bonus_block_high_sanity>0:return "Recuperar Cordura ayuda a alcanzar el umbral de Bloqueo adicional."
	return ""

const DESCRIPCIONES=[
	"Acumula Luz o prepara Fe para reforzar tus ataques.",
	"Convierte el sacrificio y las Heridas en defensa o daño.",
	"Aprovecha las cartas agotadas y los efectos de Herejía.",
	"Gestiona la Cordura para aprovechar sus distintos umbrales."
]
