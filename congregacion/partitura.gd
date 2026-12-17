extends RefCounted
## Reordena las acciones, sin multiplicar los ataques ni consumirlos en la vista previa.
const R = preload("res://congregacion/liturgia.gd")
var turns: Array[int] = []
var pending: Array[int] = []
var movements: Dictionary = {}
var cycle: Array[int] = []
var executed := 0
var displaced := 0
var interrupted := 0
var foreign := 0

func reset_phase(data: EnemyData, phase_two: bool):
	# Las herederas siguen esperando. La nueva fase sustituye el patrón ordinario.
	cycle.clear()
	movements.clear()
	for action in (data.intentions if phase_two else data.phase_two_intentions):
		movements[R.MASCARA[action.name]] = action
	for action in (data.phase_two_intentions if phase_two else data.intentions):
		var face: int = R.MASCARA[action.name]
		movements[face] = action
		cycle.append(face)
	turns.assign(cycle)

func inherit_voice(broken: int, heir: int):
	if pending.has(broken):
		interrupted += 1
		pending.erase(broken)
	if heir >= 0:
		pending.erase(heir)
		pending.push_front(heir)

func next_face() -> int:
	return pending.front() if not pending.is_empty() else turns.front()

func preview() -> Dictionary:
	return movements[next_face()]

func advance():
	var face := next_face()
	if not pending.is_empty():
		pending.pop_front()
		executed += 1
		if face != turns.front(): displaced += 1
	# Si ya pasó su puesto, se toma la siguiente aparición del ciclo siguiente.
	# Una voz ajena al patrón tiene una sola intervención extraordinaria.
	if not cycle.has(face):
		foreign += 1
		return
	if not turns.has(face):
		turns.append_array(cycle)
	turns.erase(face)
	if turns.is_empty(): turns.assign(cycle)
