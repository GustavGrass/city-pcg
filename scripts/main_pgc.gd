extends Node3D

var grid_size = 5
var tile_size = 16

var tiles = []
var grid = []

# -------------------------
# Tile definition
# -------------------------
class Tile:
	var scene: PackedScene
	var N: bool
	var E: bool
	var S: bool
	var W: bool

# -------------------------
# Cell for WFC
# -------------------------
class Cell:
	var options = []
	var collapsed = false


# -------------------------
# Add tile
# -------------------------
func add_tile(path, n, e, s, w):
	var t = Tile.new()
	t.scene = load(path)
	t.N = n
	t.E = e
	t.S = s
	t.W = w
	tiles.append(t)


# -------------------------
# Spawn tile
# -------------------------
func spawn_tile(tile: Tile, x, z):
	var instance = tile.scene.instantiate()
	instance.position = Vector3(x * tile_size, 0, z * tile_size)
	add_child(instance)


# -------------------------
# Initialize grid
# -------------------------
func initialize_grid():
	grid.clear()

	for x in range(grid_size):
		grid.append([])

		for z in range(grid_size):

			var cell = Cell.new()
			cell.options = tiles.duplicate()

			# 🔥 APPLY BOUNDARY RULES HERE
			apply_boundary_constraints(cell, x, z)

			grid[x].append(cell)


# -------------------------
# Find lowest entropy cell
# -------------------------
func get_lowest_entropy_cell():

	var best = []
	var lowest = 999999

	for x in range(grid_size):
		for z in range(grid_size):

			var cell = grid[x][z]

			if cell.collapsed:
				continue

			var entropy = cell.options.size()

			if entropy == 0:
				return null # contradiction

			if entropy < lowest:
				lowest = entropy
				best = [[x, z]]

			elif entropy == lowest:
				best.append([x, z])

	if best.size() > 0:
		return best.pick_random()

	return null


# -------------------------
# Collapse cell
# -------------------------
func collapse_cell(pos):
	var cell = grid[pos[0]][pos[1]]

	var tile = cell.options.pick_random()

	cell.options = [tile]
	cell.collapsed = true


# -------------------------
# Neighbor lookup
# -------------------------
func get_neighbors(x, z):

	var n = []

	if x > 0:
		n.append([x-1, z, "W"])

	if x < grid_size - 1:
		n.append([x+1, z, "E"])

	if z > 0:
		n.append([x, z-1, "N"])

	if z < grid_size - 1:
		n.append([x, z+1, "S"])

	return n

func apply_boundary_constraints(cell: Cell, x, z):

	var valid = []

	for tile in cell.options:

		# LEFT EDGE → no west connection
		if x == 0 and tile.W:
			continue

		# RIGHT EDGE → no east connection
		if x == grid_size - 1 and tile.E:
			continue

		# TOP EDGE → no north connection
		if z == 0 and tile.N:
			continue

		# BOTTOM EDGE → no south connection
		if z == grid_size - 1 and tile.S:
			continue

		valid.append(tile)

	cell.options = valid

# -------------------------
# Compatibility check
# -------------------------
func tiles_compatible(a: Tile, b: Tile, dir):

	if dir == "E": return a.E == b.W
	if dir == "W": return a.W == b.E
	if dir == "N": return a.N == b.S
	if dir == "S": return a.S == b.N

	return false


# -------------------------
# Propagation
# -------------------------
func propagate(start_pos):

	var stack = [start_pos]

	while stack.size() > 0:

		var pos = stack.pop_back()
		var x = pos[0]
		var z = pos[1]

		var cell = grid[x][z]

		for n in get_neighbors(x, z):

			var nx = n[0]
			var nz = n[1]
			var dir = n[2]

			var neighbor = grid[nx][nz]

			var new_options = []

			for option in neighbor.options:

				var valid = false

				for source in cell.options:

					if tiles_compatible(source, option, dir):
						valid = true
						break

				if valid:
					new_options.append(option)

			# if changed → update + continue propagation
			if new_options.size() != neighbor.options.size():

				neighbor.options = new_options

				# 🚨 contradiction check
				if new_options.size() == 0:
					print("Contradiction at: ", nx, nz)
					return false

				stack.append([nx, nz])

	return true


# -------------------------
# Run WFC
# -------------------------
func run_wfc():

	while true:

		initialize_grid()

		var failed = false

		while true:

			var pos = get_lowest_entropy_cell()

			# finished successfully
			if pos == null:
				break

			collapse_cell(pos)

			if !propagate(pos):
				failed = true
				break

		if !failed:
			break  # success → exit loop

		print("Restarting...")

	# spawn result AFTER success
	for x in range(grid_size):
		for z in range(grid_size):

			var cell = grid[x][z]
			spawn_tile(cell.options[0], x, z)


# -------------------------
# Entry point
# -------------------------
func _ready():

	add_tile("res://assets/TownE.blend", false, true, false, false)
	add_tile("res://assets/TownESW.blend", false, true, true, true)
	add_tile("res://assets/TownEW.blend", false, true, false, true)
	add_tile("res://assets/TownN.blend", true, false, false, false)
	add_tile("res://assets/TownNE.blend", true, true, false, false)
	add_tile("res://assets/TownNESW.blend", true, true, true, true)
	add_tile("res://assets/TownNEW.blend", true, true, false, true)
	add_tile("res://assets/TownNS.blend", true, false, true, false)
	add_tile("res://assets/TownNSE.blend", true, true, true, false)
	add_tile("res://assets/TownNSW.blend", true, false, true, true)
	#add_tile("res://assets/TownNull.blend", false, false, false, false)
	add_tile("res://assets/TownNW.blend", true, false, false, true)
	add_tile("res://assets/TownS.blend", false, false, true, false)
	add_tile("res://assets/TownSE.blend", false, true, true, false)
	add_tile("res://assets/TownW.blend", false, false, false, true)
	add_tile("res://assets/TownWS.blend", false, false, true, true)

	run_wfc()
