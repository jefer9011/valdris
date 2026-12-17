class_name MapGenerator
extends RefCounted

## Expert procedural generator for roguelike maps.
## Implements "Convergent Paths" (Walker) algorithm with Bottom-to-Top orientation.

const LEVELS = 15     # Vertical columns (now levels)
const MAX_WIDTH = 5   # Horizontal nodes (rows)
const X_SPACING = 320.0 # Aumentado para llenar más pantalla
const Y_SPACING = 240.0
const BOTTOM_MARGIN = 200.0
const TOP_MARGIN = 200.0

const ENEMY_POOL = [
	"res://resources/enemies/el_cosechador.tres",
	"res://resources/enemies/heraldo_menor.tres",
	"res://resources/enemies/susurro_del_rey.tres",
	"res://resources/enemies/los_acolitos_divididos.tres",
	"res://resources/enemies/el_escriba_sin_ojos.tres",
	"res://resources/enemies/la_viuda_del_ladrillo.tres",
	"res://resources/enemies/el_insepulto.tres",
	"res://resources/enemies/oficiante_del_ultimo_coro.tres",
	"res://resources/enemies/custodio_de_las_urnas.tres",
	"res://resources/enemies/penitente_del_bronce.tres",
	"res://resources/enemies/guardia_funeraria.tres",
	"res://resources/enemies/los_dos_insepultos.tres",
	"res://resources/enemies/cortejo_del_ultimo_coro.tres"
]

# Enemigos exclusivos de nodos ELITE (más vida y ciclos más duros)
const ELITE_POOL = [
	"res://resources/enemies/el_guardian_del_umbral.tres",
	"res://resources/enemies/vareth_voz_del_signo.tres"
]

const BOSS_POOL = [
	"res://resources/enemies/la_congregacion.tres"
]

## Main entry point for map generation.
static func generate_map() -> MapData:
	var map_data = MapData.new()
	
	# Temporal grid [level][x_pos]
	var grid: Array[Array] = []
	for l in range(LEVELS):
		var level_array: Array[MapNodeData] = []
		level_array.resize(MAX_WIDTH)
		grid.append(level_array)
	
	var num_paths = randi_range(3, 5)
	var active_paths: Array[int] = []
	
	# 1. Initialize starting nodes (Level 0)
	var start_rows = _get_distributed_rows(num_paths, MAX_WIDTH)
	for row in start_rows:
		active_paths.append(row)
		var node = _create_node(MapNodeData.NodeType.COMBAT)
		node.is_available = true 
		grid[0][row] = node
	
	# 2. Advance paths level by level (Bottom up)
	for level in range(0, LEVELS - 1):
		var next_active_paths: Array[int] = []
		next_active_paths.resize(num_paths)
		
		for path_idx in range(num_paths):
			var current_row = active_paths[path_idx]
			var next_row: int
			
			if level == LEVELS - 2:
				# Converge all paths to the center for the Boss (Level 14)
				next_row = MAX_WIDTH / 2
			else:
				var min_row = max(0, current_row - 1)
				var max_row = min(MAX_WIDTH - 1, current_row + 1)
				
				if path_idx > 0:
					min_row = max(min_row, next_active_paths[path_idx - 1])
				
				next_row = randi_range(min_row, max_row)
			
			next_active_paths[path_idx] = next_row
			
		# PREVENT BOTTLENECKS: Ensure we don't have a single node connecting all paths (unless Boss)
		if level < LEVELS - 2 and num_paths > 1:
			var unique_nodes = []
			for r in next_active_paths:
				if not r in unique_nodes:
					unique_nodes.append(r)
			
			if unique_nodes.size() == 1:
				# Force spread to avoid single path (bottleneck)
				var b_row = unique_nodes[0]
				if b_row > 0:
					next_active_paths[0] = b_row - 1
				if b_row < MAX_WIDTH - 1:
					next_active_paths[num_paths - 1] = b_row + 1
					
		# Now that next_active_paths is finalized, instantiate nodes and connections
		for path_idx in range(num_paths):
			var current_row = active_paths[path_idx]
			var next_row = next_active_paths[path_idx]
			
			var current_node = grid[level][current_row]
			
			if grid[level + 1][next_row] == null:
				var type = _get_random_type(level + 1, current_node.type)
				grid[level + 1][next_row] = _create_node(type)
			
			var target_node = grid[level + 1][next_row]
			
			if not current_node.has_meta("temp_conns"):
				current_node.set_meta("temp_conns", [])
			
			var conns = current_node.get_meta("temp_conns")
			if not target_node in conns:
				conns.append(target_node)
		
		# ENSURE CONNECTIVITY: Each level MUST be reachable.
		# Check if any node in next level is unreachable and connect it to nearest parent.
		for r in range(MAX_WIDTH):
			var node = grid[level+1][r]
			if node == null: continue
			
			var is_reachable = false
			for prev_r in range(MAX_WIDTH):
				var prev_node = grid[level][prev_r]
				if prev_node and prev_node.has_meta("temp_conns"):
					if node in prev_node.get_meta("temp_conns"):
						is_reachable = true
						break
			
			if not is_reachable:
				# Find closest parent node
				var best_parent = null
				var min_dist = 999
				for prev_r in range(MAX_WIDTH):
					if grid[level][prev_r]:
						var dist = abs(r - prev_r)
						if dist < min_dist:
							min_dist = dist
							best_parent = grid[level][prev_r]
				
				if best_parent:
					if not best_parent.has_meta("temp_conns"):
						best_parent.set_meta("temp_conns", [])
					best_parent.get_meta("temp_conns").append(node)
				
		# ENSURE OUTGOING CONNECTIVITY: Each node at current level MUST have a child in next level.
		for r in range(MAX_WIDTH):
			var node = grid[level][r]
			if node == null: continue
			
			if not node.has_meta("temp_conns") or node.get_meta("temp_conns").is_empty():
				# Node was created but has no outgoing connection. Connect to closest child.
				var best_child = null
				var min_dist = 999
				for next_r in range(MAX_WIDTH):
					if grid[level+1][next_r]:
						var dist = abs(r - next_r)
						if dist < min_dist:
							min_dist = dist
							best_child = grid[level+1][next_r]
				
				# If no child exists yet in the grid for this level, create one at same row
				if best_child == null:
					var type = _get_random_type(level + 1, node.type)
					best_child = _create_node(type)
					grid[level + 1][r] = best_child
				
				if not node.has_meta("temp_conns"):
					node.set_meta("temp_conns", [])
				node.get_meta("temp_conns").append(best_child)
				
		active_paths = next_active_paths

	
	# 3. Flatten and resolve indices
	var flattened: Array[MapNodeData] = []
	var total_height = (LEVELS - 1) * Y_SPACING + BOTTOM_MARGIN + TOP_MARGIN
	var center_x = (MAX_WIDTH - 1) * X_SPACING * 0.5

	for l in range(LEVELS):
		# Count nodes in this level for horizontal centering
		var level_nodes = []
		for r in range(MAX_WIDTH):
			if grid[l][r]: level_nodes.append(grid[l][r])
		
		var num_nodes_in_level = level_nodes.size()
		
		for r in range(MAX_WIDTH):
			var node = grid[l][r]
			if node:
				# Vertical: X is width, Y is inverted level
				var x_pos: float
				if l == LEVELS - 1:
					# Force Boss to be exactly at center
					x_pos = 960
				else:
					x_pos = r * X_SPACING + 960 - center_x # Centered around screen mid

				var y_pos = total_height - (l * Y_SPACING + BOTTOM_MARGIN)

				# Carcosa Noise (Chaos)
				var jitter_x = randf_range(-60.0, 60.0)
				var jitter_y = randf_range(-40.0, 40.0)
				if l == 0 or l == LEVELS - 1 or l == LEVELS - 2:
					jitter_x *= 0.1
					jitter_y *= 0.1

				node.column = l
				node.row = r
				node.position = Vector2(x_pos + jitter_x, y_pos + jitter_y)
				flattened.append(node)
	
	# Resolve connections
	for node in flattened:
		if node.has_meta("temp_conns"):
			for target in node.get_meta("temp_conns"):
				var idx = flattened.find(target)
				if idx != -1:
					node.connections.append(idx)
			node.remove_meta("temp_conns")
			
	map_data.nodes = flattened
	assign_varied_encounters(map_data)
	
	# 4. Carcosa Pass: Apply sanity requirements only to non-bottleneck nodes
	# This ensures there's always at least one visible path.
	_apply_sanity_requirements(map_data)
	ensure_open_routes(map_data)
	
	return map_data

static func _apply_sanity_requirements(map: MapData) -> void:
	for node in map.nodes:
		# Never hide first level, last levels or nodes with only 1 outgoing path (potential bottleneck)
		if node.column == 0 or node.column >= LEVELS - 2: continue
		
		# If this node is the ONLY child of its parents, don't hide it
		var is_exclusive_child = false
		for p_idx in range(map.nodes.size()):
			var parent = map.nodes[p_idx]
			if parent.connections.size() == 1 and parent.connections[0] == map.nodes.find(node):
				is_exclusive_child = true
				break
		if is_exclusive_child: continue

		var roll = randf()
		if roll < 0.12: # 12% chance for a special node
			if randf() < 0.6: # 60% Carcosa
				node.sanity_requirement_max = 25
				node.visual_symbol = "𒈙"
			else: # 40% Conviction
				node.sanity_requirement_min = 75
				node.visual_symbol = "☀️"

static func _create_node(type: MapNodeData.NodeType) -> MapNodeData:
	var node = MapNodeData.new()
	node.type = type
	
	# Asignar símbolo visual (Lenguaje de Carcosa / Iconos)
	match type:
		MapNodeData.NodeType.COMBAT: node.visual_symbol = "⚔"
		MapNodeData.NodeType.EVENT:  node.visual_symbol = "兆"
		MapNodeData.NodeType.REST:   node.visual_symbol = "⛺"
		MapNodeData.NodeType.BOSS:   node.visual_symbol = "👑"
		MapNodeData.NodeType.ELITE:  node.visual_symbol = "✦"
	
	if type == MapNodeData.NodeType.BOSS:
		node.target_enemy = "res://resources/umbral/bailarin.tres" if RunState.letania else BOSS_POOL.pick_random()
	elif type == MapNodeData.NodeType.ELITE:
		node.target_enemy = ELITE_POOL.pick_random()
	elif type == MapNodeData.NodeType.COMBAT:
		node.target_enemy = ENEMY_POOL.pick_random()
	
	return node

static func _get_random_type(level: int, parent_type: MapNodeData.NodeType = MapNodeData.NodeType.COMBAT) -> MapNodeData.NodeType:
	if level == LEVELS - 1: return MapNodeData.NodeType.BOSS
	if level == LEVELS - 2: return MapNodeData.NodeType.REST
	
	var roll = randf()
	var selected_type: MapNodeData.NodeType
	
	# 50% Combat, 25% Event, 15% Rest, 10% Elite
	if roll < 0.50: selected_type = MapNodeData.NodeType.COMBAT
	elif roll < 0.75: selected_type = MapNodeData.NodeType.EVENT
	elif roll < 0.90: selected_type = MapNodeData.NodeType.REST
	else: selected_type = MapNodeData.NodeType.ELITE
	
	# Prevent two rest nodes in a row
	if selected_type == MapNodeData.NodeType.REST and parent_type == MapNodeData.NodeType.REST:
		return MapNodeData.NodeType.COMBAT
	
	# Prevent two elite nodes in a row (balance)
	if selected_type == MapNodeData.NodeType.ELITE and parent_type == MapNodeData.NodeType.ELITE:
		return MapNodeData.NodeType.COMBAT
		
	return selected_type

static func _get_distributed_rows(count: int, max_range: int) -> Array[int]:
	var rows: Array[int] = []
	if count <= 1:
		rows.append(max_range / 2)
		return rows
	for i in range(count):
		rows.append(int(round(float(i) * (max_range - 1) / (count - 1))))
	return rows

## Garantía por padre: al menos una salida visible para cualquier cordura.
static func ensure_open_routes(map: MapData) -> void:
	for parent in map.nodes:
		if parent.connections.is_empty():
			continue
		var has_open_route := false
		for index in parent.connections:
			var child: MapNodeData = map.nodes[index]
			if child.sanity_requirement_min <= 0 and child.sanity_requirement_max >= 100:
				has_open_route = true
				break
		if not has_open_route:
			var child: MapNodeData = map.nodes[parent.connections[0]]
			child.sanity_requirement_min = 0
			child.sanity_requirement_max = 100
			match child.type:
				MapNodeData.NodeType.COMBAT: child.visual_symbol = "⚔"
				MapNodeData.NodeType.EVENT: child.visual_symbol = "兆"
				MapNodeData.NodeType.REST: child.visual_symbol = "⛺"
				MapNodeData.NodeType.BOSS: child.visual_symbol = "👑"
				MapNodeData.NodeType.ELITE: child.visual_symbol = "✦"

## Distribución determinista y equilibrada. Respeta siempre los nodos ya visitados.
static func assign_varied_encounters(map: MapData) -> void:
	if map == null or map.encounter_distribution_version >= 2: return
	var rng := RandomNumberGenerator.new()
	var signature := "valdris-encounters-v2"
	for node in map.nodes: signature += "|%d,%d,%s" % [node.column,node.row,str(node.position)]
	rng.seed = hash(signature)
	var parents: Array[Array] = []
	parents.resize(map.nodes.size())
	for i in parents.size(): parents[i] = []
	for i in map.nodes.size():
		for child in map.nodes[i].connections:
			if child >= 0 and child < parents.size(): parents[child].append(i)
	var indices := range(map.nodes.size())
	indices.sort_custom(func(a,b): return map.nodes[a].column < map.nodes[b].column if map.nodes[a].column != map.nodes[b].column else map.nodes[a].row < map.nodes[b].row)
	var usage := {}
	for index in indices:
		var node: MapNodeData = map.nodes[index]
		if node.type not in [MapNodeData.NodeType.COMBAT,MapNodeData.NodeType.ELITE]: continue
		if node.is_visited:
			usage[node.target_enemy] = int(usage.get(node.target_enemy,0))+1
			continue
		var pool: Array = ELITE_POOL.duplicate() if node.type == MapNodeData.NodeType.ELITE else ENEMY_POOL.duplicate()
		if RunState.letania and node.type == MapNodeData.NodeType.ELITE:
			pool.append("res://resources/umbral/interprete.tres")
		if RunState.letania and node.type == MapNodeData.NodeType.ELITE and node.column >= 7:
			pool.append("res://resources/umbral/testigo.tres")
			pool.append("res://resources/umbral/capitan.tres")
		if node.type == MapNodeData.NodeType.COMBAT and node.column < 3:
			pool = [ENEMY_POOL[0],ENEMY_POOL[3],ENEMY_POOL[4]]
		elif node.type == MapNodeData.NodeType.COMBAT:
			# Enseñar los rasgos antes de combinarlos: parejas desde 5, trío desde 9.
			pool = pool.filter(func(path): return (node.column >= 5 or path not in ["res://resources/enemies/penitente_del_bronce.tres","res://resources/enemies/guardia_funeraria.tres","res://resources/enemies/los_dos_insepultos.tres"]) and (node.column >= 9 or path != "res://resources/enemies/cortejo_del_ultimo_coro.tres"))
		if RunState.letania and node.type == MapNodeData.NodeType.COMBAT:
			pool.erase(ENEMY_POOL[0])
			pool.append("res://resources/umbral/cosechador.tres")
			pool.append_array(["res://resources/umbral/palido.tres","res://resources/umbral/jauria.tres"])
		var excluded := _previous_encounters(index,map,parents,node.type,2)
		var available: Array = pool.filter(func(path): return path not in excluded)
		if available.is_empty():
			excluded = _previous_encounters(index,map,parents,node.type,1)
			available = pool.filter(func(path): return path not in excluded)
		if available.is_empty(): available = pool
		var least := 2147483647
		for path in available: least = mini(least,int(usage.get(path,0)))
		var balanced: Array = available.filter(func(path): return int(usage.get(path,0)) == least)
		node.target_enemy = balanced[rng.randi_range(0,balanced.size()-1)]
		usage[node.target_enemy] = int(usage.get(node.target_enemy,0))+1
	map.encounter_distribution_version = 2

static func _previous_encounters(index: int,map: MapData,parents: Array[Array],kind: int,depth: int) -> Array[String]:
	var result: Array[String] = []
	var pending: Array = []
	for parent in parents[index]: pending.append([parent,depth])
	var seen := {}
	while not pending.is_empty():
		var entry: Array = pending.pop_back()
		var key := "%d:%d" % [entry[0],entry[1]]
		if seen.has(key): continue
		seen[key] = true
		var node: MapNodeData = map.nodes[entry[0]]
		var remaining: int = entry[1]
		if node.type == kind:
			if node.target_enemy not in result: result.append(node.target_enemy)
			remaining -= 1
		if remaining > 0:
			for parent in parents[entry[0]]: pending.append([parent,remaining])
	return result
