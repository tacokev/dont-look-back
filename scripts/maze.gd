class_name Maze
## A random maze: two-tile-wide corridors, some open rooms, no dead ends, always fully connected.

const TILE := 16
const PITCH := 3 # two floor tiles plus one wall tile

var cols: int
var rows: int
var w: int
var h: int
var grid := AStarGrid2D.new()
var _wall: PackedByteArray
var _rng: RandomNumberGenerator
var _wet := {}


func _init(c: int, r: int, rng: RandomNumberGenerator, rooms := 0, loops := 0.14, wet := false) -> void:
	cols = c
	rows = r
	_rng = rng
	w = cols * PITCH + 1
	h = rows * PITCH + 1
	_wall.resize(w * h)
	_wall.fill(1)
	for y in rows:
		for x in cols:
			for i in 4:
				_wall[(1 + y * PITCH + i / 2) * w + 1 + x * PITCH + i % 2] = 0
	_carve()
	_open_dead_ends(loops)
	for i in rooms:
		_clear_room(Vector2i(rng.randi_range(0, cols - 2), rng.randi_range(0, rows - 2)))
	if wet:
		for y in rows:
			for x in cols:
				if rng.randf() < 0.6:
					_wet[Vector2i(x, y)] = true
	grid.region = Rect2i(0, 0, w, h)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in h:
		for x in w:
			grid.set_point_solid(Vector2i(x, y), is_wall(x, y))


func is_wall(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= w or y >= h or _wall[y * w + x] == 1


func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c * PITCH + Vector2i(2, 2)) * TILE


func tile_at(p: Vector2) -> Vector2i:
	return Vector2i((p / TILE).floor())


func tile_center(t: Vector2i) -> Vector2:
	return (Vector2(t) + Vector2(0.5, 0.5)) * TILE


func path(from: Vector2, to: Vector2) -> Array[Vector2i]:
	return grid.get_id_path(tile_at(from), tile_at(to))


func box_hits(p: Vector2, half: float) -> bool:
	var a := tile_at(p - Vector2(half, half))
	var b := tile_at(p + Vector2(half - 0.01, half - 0.01))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if is_wall(x, y):
				return true
	return false


## Moves a square body, sliding along walls.
func slide(p: Vector2, motion: Vector2, half: float) -> Vector2:
	var steps := ceili(motion.length() / 4.0)
	for i in steps:
		var m := motion / steps
		if not box_hits(p + Vector2(m.x, 0), half):
			p.x += m.x
		if not box_hits(p + Vector2(0, m.y), half):
			p.y += m.y
	return p


func can_see(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 4.0)
	for i in n:
		if box_hits(a.lerp(b, float(i) / n), 3.0):
			return false
	return true


func _open(a: Vector2i, dir: Vector2i) -> void:
	var base := a * PITCH + Vector2i(1, 1)
	for i in 2:
		var t := base + Vector2i(i, i) * Vector2i(absi(dir.y), absi(dir.x))
		t += Vector2i(2 if dir.x > 0 else -1 if dir.x < 0 else 0, 2 if dir.y > 0 else -1 if dir.y < 0 else 0)
		_wall[t.y * w + t.x] = 0


func _is_open(a: Vector2i, dir: Vector2i) -> bool:
	var t := a * PITCH + Vector2i(1, 1)
	t += Vector2i(2 if dir.x > 0 else -1 if dir.x < 0 else 0, 2 if dir.y > 0 else -1 if dir.y < 0 else 0)
	return not is_wall(t.x, t.y)


func _neighbours(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if Rect2i(0, 0, cols, rows).has_point(c + d):
			out.append(d)
	return out


func _carve() -> void:
	var seen := {Vector2i.ZERO: true}
	var stack: Array[Vector2i] = [Vector2i.ZERO]
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var options := _neighbours(c).filter(func(d: Vector2i) -> bool: return not seen.has(c + d))
		if options.is_empty():
			stack.pop_back()
			continue
		var d: Vector2i = options[_rng.randi() % options.size()]
		_open(c, d)
		seen[c + d] = true
		stack.append(c + d)


## Knocks out every wall inside a block of 2x2 cells.
func _clear_room(c: Vector2i) -> void:
	for y in PITCH * 2 - 1:
		for x in PITCH * 2 - 1:
			_wall[(c.y * PITCH + 1 + y) * w + c.x * PITCH + 1 + x] = 0


func is_wet(t: Vector2i) -> bool:
	return _wet.has((t - Vector2i.ONE) / PITCH) and _wet.has(t / PITCH) and not is_wall(t.x, t.y)


func _open_dead_ends(loops: float) -> void:
	for y in rows:
		for x in cols:
			var c := Vector2i(x, y)
			var closed := _neighbours(c).filter(func(d: Vector2i) -> bool: return not _is_open(c, d))
			var exits := _neighbours(c).size() - closed.size()
			if not closed.is_empty() and (exits < 2 or _rng.randf() < loops):
				_open(c, closed[_rng.randi() % closed.size()])
