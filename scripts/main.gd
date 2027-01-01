extends Node3D
## Game flow, player, monsters and pickups. Tuning numbers are at the top.
## The rules run on a flat 2D floor plan (16 units per tile); to_3d() places it in the world.

enum State { TITLE, PLAY, PAUSE, CLEAR, OVER }

const WALK := 68.0
const SPRINT := 104.0
const STAMINA_DRAIN := 0.42 # per second, out of 1
const STAMINA_REGEN := 0.24
const MAX_HEARTS := 3
const BODY := 4.0 # half the player's collision box
const RELICS := ["gem", "crown", "goblet"]
const SAVE := "user://best.cfg"


const CAMERA_BACK := 3.0
const LOOK_SPEED := 0.003
const HINTS := {
	"ghost": "GHOSTS DRIFT THROUGH WALLS",
	"slime": "SLIMES ARE FAST IN WATER",
	"spider": "SPIDERS SPRINT, THEN REST",
	"watcher": "WATCHERS FREEZE WHEN YOU LOOK",
	"imp": "IMPS THROW FIREBALLS",
}


class Monster:
	var kind: String
	var node: Node3D
	var pos: Vector2
	var mode := "chase" # chase, windup, lunge, stun
	var timer := 0.0
	var cooldown := 3.0
	var dir := Vector2.DOWN
	var step: Vector2
	var repath := 0.0
	var clock := 0.0
	var moving := false


var state := State.TITLE
var state_time := 0.0
var level := 1
var score := 0
var best := 0
var hearts := MAX_HEARTS
var stamina := 1.0
var tired := false
var boots_time := 0.0
var frost_time := 0.0
var safe_time := 0.0
var level_time := 0.0
var relics_left := 0
var relics_total := 0
var exit_open := false
var exit_pos: Vector2
var player_pos: Vector2
var danger := 0.0 # 0 calm, 1 right behind you
var message := ""
var message_time := 0.0
var hint := ""
var yaw := 0.0 # where the camera looks, 0 is up on the floor plan

var maze: Maze
var monsters: Array[Monster] = []
var items: Array[Dictionary] = []
var touch_move := Vector2.ZERO
var touch_sprint := false

var _rng := RandomNumberGenerator.new()
var _theme: Dictionary
var _seen_kinds := {}
var _fireballs: Array[Dictionary] = []
var _velocity := Vector2.ZERO
var _facing := Vector2.UP
var _pitch := 0.0
var _camera_back := CAMERA_BACK
var _look_time := 0.0 # above 0 while the player steers the camera
var _was_locked := false
var _environment := Environment.new()
var _water: StandardMaterial3D
var _world: Node3D
var _player: Node3D
var _player_light: OmniLight3D
var _hatch: MeshInstance3D
var _hatch_light: OmniLight3D
var _torches: Array[OmniLight3D] = []
var _walk_time := 0.0
var _beat := 0.0
var _shake := 0.0

@onready var camera := Camera3D.new()
@onready var sfx := Sfx.new()
@onready var hud := Hud.new()


func _ready() -> void:
	_rng.randomize()
	_bind("left", [KEY_A, KEY_LEFT], JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1)
	_bind("right", [KEY_D, KEY_RIGHT], JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1)
	_bind("up", [KEY_W, KEY_UP], JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1)
	_bind("down", [KEY_S, KEY_DOWN], JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1)
	_bind("look_left", [KEY_Q], JOY_BUTTON_LEFT_SHOULDER, JOY_AXIS_RIGHT_X, -1)
	_bind("look_right", [KEY_E], JOY_BUTTON_RIGHT_SHOULDER, JOY_AXIS_RIGHT_X, 1)
	_bind("sprint", [KEY_SHIFT, KEY_SPACE], JOY_BUTTON_A)
	_bind("start", [KEY_ENTER, KEY_SPACE], JOY_BUTTON_START)
	_bind("pause", [KEY_P, KEY_ESCAPE], JOY_BUTTON_BACK)
	_bind("mute", [KEY_M], JOY_BUTTON_Y)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = cfg.get_value("score", "best", 0)
	camera.fov = 70.0
	camera.near = 0.05
	camera.far = 40.0
	add_child(camera)
	camera.make_current()
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.fog_enabled = true
	var sky := WorldEnvironment.new()
	sky.environment = _environment
	add_child(sky)
	add_child(sfx)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)


func _bind(action: String, keys: Array, button: int, axis := -1, axis_dir := 0) -> void:
	InputMap.add_action(action, 0.3)
	for k: Key in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	var b := InputEventJoypadButton.new()
	b.button_index = button as JoyButton
	InputMap.action_add_event(action, b)
	if axis >= 0:
		var m := InputEventJoypadMotion.new()
		m.axis = axis as JoyAxis
		m.axis_value = axis_dir
		InputMap.action_add_event(action, m)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAY:
		_set_state(State.PAUSE)


func to_3d(p: Vector2, height := 0.0) -> Vector3:
	return Vector3(p.x / Maze.TILE, height, p.y / Maze.TILE)


func player_on_screen() -> Vector2:
	return camera.unproject_position(to_3d(player_pos, 0.5))


func look(amount: Vector2) -> void:
	yaw = wrapf(yaw + amount.x, -PI, PI)
	_pitch = clampf(_pitch + amount.y * 0.6, -0.7, 0.6)
	_look_time = 1.0


func _unhandled_input(event: InputEvent) -> void:
	var clicked: bool = event is InputEventMouseButton and event.pressed
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.screen_relative * LOOK_SPEED)
	elif event.is_action_pressed("mute"):
		sfx.toggle_mute()
	elif event.is_action_pressed("pause") and state == State.PLAY:
		_set_state(State.PAUSE)
	elif event.is_action_pressed("start") or event.is_action_pressed("pause") or clicked:
		advance()
		# Touches also arrive as fake mouse clicks; those must not grab the pointer.
		if state == State.PLAY and event.device != InputEvent.DEVICE_ID_EMULATION:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The one "continue" button: starts, resumes or retries, depending on the screen.
func advance() -> void:
	match state:
		State.TITLE:
			new_game()
		State.PAUSE:
			_set_state(State.PLAY)
		State.OVER:
			if state_time > 0.8:
				new_game()


func pause() -> void:
	if state == State.PLAY:
		_set_state(State.PAUSE)


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0
	_was_locked = false
	if s == State.PAUSE or s == State.OVER:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sfx.music(s == State.PLAY or s == State.CLEAR)


func new_game() -> void:
	level = 1
	score = 0
	hearts = MAX_HEARTS
	_seen_kinds.clear()
	sfx.play("start")
	start_level()


func say(text: String, seconds := 2.0) -> void:
	message = text
	message_time = seconds


func start_level() -> void:
	if _world:
		_world.queue_free()
	_world = Node3D.new()
	add_child(_world)
	monsters.clear()
	items.clear()
	_torches.clear()
	_fireballs.clear()
	stamina = 1.0
	tired = false
	boots_time = 0.0
	frost_time = 0.0
	safe_time = 1.5
	level_time = 0.0
	exit_open = false
	_velocity = Vector2.ZERO
	_theme = Themes.for_level(level)
	var rooms: int = _theme.rooms
	var loops: float = _theme.loops
	maze = Maze.new(mini(6 + level, 13), mini(5 + level / 2, 9), _rng, rooms, loops, _theme.has("wet"))

	var fog := Color(str(_theme.fog))
	_environment.background_color = fog
	_environment.fog_light_color = fog
	_environment.fog_density = 0.07
	_environment.ambient_light_color = Color(str(_theme.ambient))
	_environment.ambient_light_energy = 0.55
	_build_map()

	var cells: Array[Vector2i] = []
	for y in maze.rows:
		for x in maze.cols:
			cells.append(Vector2i(x, y))
	_shuffle(cells)
	var home: Vector2i = cells.pop_back()
	player_pos = maze.cell_center(home)
	# Farthest cells last, so monsters can take the far end of the map.
	var by_distance := cells.duplicate()
	by_distance.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(home) < b.distance_squared_to(home))

	var exit_cell: Vector2i = cells.pop_back()
	exit_pos = maze.cell_center(exit_cell)
	_hatch = MeshInstance3D.new()
	_hatch.mesh = Models.voxels("hatch", 0.07)
	_hatch.position = to_3d(exit_pos, 0.03)
	_hatch.rotation.x = -PI / 2
	_world.add_child(_hatch)
	_hatch_light = _light(exit_pos, 1.0, 5.0, Color("ffd75e"), 0.0)

	relics_total = mini(5 + level, 14)
	relics_left = relics_total
	for i in relics_total:
		_add_item(RELICS[i % RELICS.size()], cells.pop_back())
	_add_item("boots", cells.pop_back())
	_add_item("frost", cells.pop_back())
	if hearts < MAX_HEARTS:
		_add_item("heart", cells.pop_back())

	_player = Models.player()
	_world.add_child(_player)
	_player_light = _light(player_pos, 1.8, 7.0, Color("ffe8c8"), 1.6)

	hint = ""
	var roster: Array = _theme.roster
	for i in mini(1 + level / 2, 5):
		var kind: String = roster[i % roster.size()]
		_spawn_monster(by_distance[-1 - i], kind)
		if not _seen_kinds.has(kind):
			_seen_kinds[kind] = true
			if hint == "" and HINTS.has(kind):
				hint = HINTS[kind]

	# Start out looking down an open corridor.
	for d: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		if maze.can_see(player_pos, player_pos + d * 40.0):
			yaw = Vector2.UP.angle_to(d)
			_facing = d
			break
	_pitch = 0.0
	_camera_back = 1.0
	say("FLOOR %d: %s" % [level, _theme.name], 3.0)
	_set_state(State.PLAY)


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func _light(at: Vector2, height: float, reach: float, color: Color, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = to_3d(at, height)
	l.omni_range = reach
	l.light_color = color
	l.light_energy = energy
	l.light_specular = 0.0
	_world.add_child(l)
	return l


func _map_material(kind: String, a: Color, b: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Themes.texture(kind, a, b)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 1.0
	if kind in ["lava", "void"]:
		m.emission_enabled = true
		m.emission = b
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = Themes.glow_texture(kind)
	return m


func _build_map() -> void:
	var wall_kind: String = _theme.wall
	var floor_kind: String = _theme.floor
	var a := Color(str(_theme.a))
	var b := Color(str(_theme.b))
	var wall := _map_material(wall_kind, a, b)
	var ground := _map_material(floor_kind, Color(str(_theme.f)), b)
	_water = _map_material("water", Color("5a9a3a"), b)
	_water.albedo_color = Color(1, 1, 1, 0.75)
	_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Split in chunks: the renderer only allows 8 lights per mesh.
	var chunk := 6
	for y in range(0, maze.h, chunk):
		for x in range(0, maze.w, chunk):
			_build_chunk(Rect2i(x, y, chunk, chunk).intersection(Rect2i(0, 0, maze.w, maze.h)), wall, ground)

	var torch := Color(str(_theme.torch))
	var prop: String = _theme.prop
	for cy in maze.rows:
		for cx in maze.cols:
			var t := Vector2i(cx * Maze.PITCH + 1, cy * Maze.PITCH)
			var corner := Vector3(t.x + 0.25, 0, t.y + 1.25)
			if maze.is_wall(t.x, t.y):
				if (cx * 2 + cy * 3) % 5 == 0:
					_add_torch(Vector2(t.x + 1, t.y + 1) * Maze.TILE, torch)
				elif wall_kind == "sewer":
					# Pipes along the wall, with a drip of slime.
					Models.box(_world, Vector3(2, 0.2, 0.2), Vector3(t.x + 1, 1.9, t.y + 1.12), Color("8a5a3a"))
					Models.box(_world, Vector3(0.12, 0.28, 0.28), Vector3(t.x + 0.6, 1.9, t.y + 1.13), Color("5a3a2a"))
					Models.box(_world, Vector3(0.1, 0.9, 0.02), Vector3(t.x + 0.6, 1.4, t.y + 1.02), Color("6ac83a"), true)
			if _rng.randf() < 0.4:
				var p := Models.prop(prop)
				p.position = corner
				p.rotation.y = _rng.randf_range(-0.6, 0.6)
				_world.add_child(p)


func _add_torch(at: Vector2, color: Color) -> void:
	var spot := to_3d(at, 1.25)
	Models.box(_world, Vector3(0.08, 0.3, 0.08), spot + Vector3(0, -0.1, 0.06), Color("4a3424"))
	Models.box(_world, Vector3(0.18, 0.18, 0.12), spot + Vector3(0, 0.12, 0.08), color, true)
	Models.box(_world, Vector3(0.09, 0.1, 0.14), spot + Vector3(0, 0.11, 0.09), color.lightened(0.6), true)
	_torches.append(_light(at + Vector2(0, 8), 1.5, 4.5, color, 1.3))


func _build_chunk(area: Rect2i, wall: Material, ground: Material) -> void:
	var height: float = _theme.height
	var roof: bool = _theme.roof
	var walls := SurfaceTool.new()
	var floors := SurfaceTool.new()
	var pools := SurfaceTool.new()
	for st: SurfaceTool in [walls, floors, pools]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_floor := false
	var has_wall := false
	var has_pool := false
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var o := Vector3(x, 0, y)
			if not maze.is_wall(x, y):
				has_floor = true
				_flat(floors, o, Vector3.UP)
				if roof:
					has_wall = true
					_flat(walls, o + Vector3(0, height, 0), Vector3.DOWN)
				if maze.is_wet(Vector2i(x, y)):
					has_pool = true
					_flat(pools, o + Vector3(0, 0.1, 0), Vector3.UP)
				continue
			if not roof:
				has_wall = true
				_flat(walls, o + Vector3(0, height, 0), Vector3.UP)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if maze.is_wall(x + d.x, y + d.y):
					continue
				has_wall = true
				var n := Vector3(d.x, 0, d.y)
				var side := Vector3(d.y, 0, -d.x) * 0.5
				var foot := o + Vector3(0.5, 0, 0.5) + n * 0.5
				var up := Vector3(0, height, 0)
				Models.quad(walls, [foot - side, foot + side, foot + side + up, foot - side + up], n, Vector2(1, height))
	for part: Array in [[walls, wall, has_wall], [floors, ground, has_floor], [pools, _water, has_pool]]:
		if part[2]:
			var node := MeshInstance3D.new()
			var st: SurfaceTool = part[0]
			st.set_material(part[1])
			node.mesh = st.commit()
			_world.add_child(node)


func _flat(st: SurfaceTool, o: Vector3, n: Vector3) -> void:
	Models.quad(st, [o + Vector3(0, 0, 1), o + Vector3(1, 0, 1), o + Vector3(1, 0, 0), o], n)


func _add_item(id: String, cell: Vector2i) -> void:
	var at := maze.cell_center(cell) + Vector2(_rng.randi_range(-7, 7), _rng.randi_range(-7, 7))
	var node := MeshInstance3D.new()
	node.mesh = Models.voxels(id)
	node.position = to_3d(at, 0.5)
	_world.add_child(node)
	items.append({"id": id, "pos": at, "node": node})


func _spawn_monster(cell: Vector2i, kind: String) -> void:
	var m := Monster.new()
	m.kind = kind
	m.pos = maze.cell_center(cell)
	m.step = m.pos
	m.node = Models.monster(kind)
	m.node.position = to_3d(m.pos)
	_world.add_child(m.node)
	monsters.append(m)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	state_time += delta
	message_time = maxf(0.0, message_time - delta)
	if state == State.PLAY:
		# In a browser, Esc frees the pointer without telling us: treat that as pause.
		var locked := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if _was_locked and not locked:
			_set_state(State.PAUSE)
			return
		_was_locked = locked
		_play(delta)
	elif state == State.CLEAR and state_time > 1.5:
		level += 1
		start_level()
	if _world:
		_animate(delta)
	hud.queue_redraw()


func _play(delta: float) -> void:
	level_time += delta
	boots_time = maxf(0.0, boots_time - delta)
	frost_time = maxf(0.0, frost_time - delta)
	safe_time = maxf(0.0, safe_time - delta)
	_move_player(delta)
	_collect()
	var nearest := 9999.0
	for m in monsters:
		if frost_time <= 0.0:
			_move_monster(m, delta)
		var d := m.pos.distance_to(player_pos)
		nearest = minf(nearest, d)
		# A watcher that is being watched is only a statue.
		var harmless := m.kind == "watcher" and not m.moving
		if d < 12.0 and not harmless and safe_time <= 0.0 and frost_time <= 0.0:
			_hurt()
			if state != State.PLAY:
				return
	_move_fireballs(delta)
	if state != State.PLAY:
		return
	danger = clampf(1.0 - (nearest - 24.0) / 130.0, 0.0, 1.0)
	_beat -= delta
	if danger > 0.05 and _beat <= 0.0:
		_beat = lerpf(1.0, 0.32, danger)
		sfx.play("beat", lerpf(-16.0, 0.0, danger))
	if exit_open and player_pos.distance_to(exit_pos) < 11.0:
		score += 50 * level + maxi(0, 60 - int(level_time)) * 2
		_store_best()
		sfx.play("clear")
		say("ESCAPED!", 1.5)
		_set_state(State.CLEAR)


func _move_player(delta: float) -> void:
	var dir := Input.get_vector("left", "right", "up", "down")
	if touch_move != Vector2.ZERO:
		dir = touch_move
	if dir.length() > 0.2:
		dir = dir.normalized()
	else:
		dir = Vector2.ZERO
	# Sideways steps slowly turn the camera too, unless the player is steering it.
	var turn := Input.get_axis("look_left", "look_right")
	if turn != 0.0:
		look(Vector2(turn * 2.6 * delta, 0))
	_look_time = maxf(0.0, _look_time - delta)
	if _look_time <= 0.0:
		yaw = wrapf(yaw + dir.x * 1.5 * delta, -PI, PI)
	dir = dir.rotated(yaw)
	var wants := (Input.is_action_pressed("sprint") or touch_sprint) and dir != Vector2.ZERO
	var sprinting := wants and not tired
	if boots_time > 0.0:
		sprinting = true
	elif sprinting:
		stamina -= STAMINA_DRAIN * delta
		if stamina <= 0.0:
			stamina = 0.0
			tired = true
	if not sprinting or boots_time > 0.0:
		stamina = minf(1.0, stamina + STAMINA_REGEN * delta)
		if stamina > 0.3:
			tired = false
	var speed := SPRINT if sprinting else WALK
	if maze.is_wet(maze.tile_at(player_pos)) and boots_time <= 0.0:
		speed *= 0.78
	var grip := 3.5 if _theme.has("slippery") else 20.0
	_velocity = _velocity.lerp(dir * speed, 1.0 - exp(-delta * grip))
	player_pos = maze.slide(player_pos, _velocity * delta, BODY)
	if dir == Vector2.ZERO:
		_walk_time = 0.0
	else:
		_walk_time += delta * (15.0 if sprinting else 10.0)
		_facing = dir


func _collect() -> void:
	for it in items.duplicate():
		if player_pos.distance_to(it.pos) > 13.0:
			continue
		items.erase(it)
		it.node.queue_free()
		match it.id:
			"boots":
				boots_time = 5.0
				say("SWIFT BOOTS!")
				sfx.play("power")
				_burst(it.pos, Color("ffd75e"))
			"frost":
				frost_time = 4.0
				say("MONSTERS FROZEN!")
				sfx.play("power", -4.0, 1.3)
				_burst(it.pos, Color("7fe3ff"))
			"heart":
				hearts = mini(MAX_HEARTS, hearts + 1)
				sfx.play("power", -4.0, 0.8)
				_burst(it.pos, Color("ff3b3b"))
			_:
				relics_left -= 1
				score += 10 * level
				_burst(it.pos, Color("ffe98a"))
				sfx.play("pickup", -4.0, 1.0 + 0.5 * (1.0 - float(relics_left) / relics_total))
				if relics_left == 0:
					exit_open = true
					_hatch.mesh = Models.voxels("stairs", 0.07)
					_hatch_light.light_energy = 3.0
					Models.box(_world, Vector3(0.5, 5, 0.5), to_3d(exit_pos, 2.5), Color(1.0, 0.85, 0.4, 0.22), true)
					say("EXIT OPEN! RUN!", 2.5)
					sfx.play("open")


func _move_monster(m: Monster, delta: float) -> void:
	var to_player := player_pos - m.pos
	var progress := 1.0 - float(relics_left) / relics_total
	var speed := minf(40.0 + level * 3.0 + progress * 10.0, 74.0)
	m.timer -= delta
	m.cooldown -= delta
	m.clock += delta
	m.moving = false
	if m.mode == "stun":
		if m.timer <= 0.0:
			m.mode = "chase"
			m.repath = 0.0
			m.cooldown = maxf(4.0 - level * 0.2, 2.2)
		return
	match m.kind:
		"ghost":
			# Straight through the walls, slowly.
			m.moving = true
			m.dir = to_player.normalized()
			m.pos += m.dir * minf(24.0 + level * 1.5, 42.0) * delta
		"slime":
			var boost := 1.5 if maze.is_wet(maze.tile_at(m.pos)) else 1.0
			_follow(m, speed * boost * 1.4 * maxf(0.0, sin(m.clock * 6.0)), delta)
		"spider":
			if fmod(m.clock, 2.0) < 1.0:
				_follow(m, speed * 1.9, delta)
		"watcher":
			if not _is_watched(m):
				_follow(m, minf(64.0 + level * 2.0, 90.0), delta)
		"imp":
			if m.mode == "windup":
				m.dir = to_player.normalized()
				if m.timer <= 0.0:
					_throw_fireball(m)
					m.mode = "stun"
					m.timer = 0.6
			elif m.cooldown <= 0.0 and to_player.length() < 120.0 and maze.can_see(m.pos, player_pos):
				m.mode = "windup"
				m.timer = 0.6
				sfx.play("roar", -8.0, 1.8)
			else:
				_follow(m, speed * 0.8, delta)
		_:
			_move_brute(m, to_player, speed, delta)


func _move_brute(m: Monster, to_player: Vector2, speed: float, delta: float) -> void:
	match m.mode:
		"chase":
			_follow(m, speed, delta)
			if m.cooldown <= 0.0 and to_player.length() < 84.0 and maze.can_see(m.pos, player_pos):
				m.mode = "windup"
				m.timer = 0.45
				sfx.play("roar", -2.0, randf_range(0.9, 1.1))
		"windup":
			m.dir = to_player.normalized()
			if m.timer <= 0.0:
				m.mode = "lunge"
				m.timer = 0.6
		"lunge":
			m.moving = true
			m.pos = maze.slide(m.pos, m.dir * minf(130.0 + level * 4.0, 160.0) * delta, 6.0)
			if m.timer <= 0.0:
				m.mode = "stun"
				m.timer = 0.5


## Walks the shortest path to the player.
func _follow(m: Monster, speed: float, delta: float) -> void:
	m.moving = true
	m.repath -= delta
	if m.repath <= 0.0 or m.pos.distance_to(m.step) < 1.0:
		m.repath = 0.25
		var path := maze.path(m.pos, player_pos)
		m.step = maze.tile_center(path[1]) if path.size() > 2 else player_pos
	if m.pos.distance_to(m.step) > 0.5:
		m.dir = (m.step - m.pos).normalized()
	m.pos = m.pos.move_toward(m.step, speed * delta)


## True while the watcher is on screen with nothing in the way.
func _is_watched(m: Monster) -> bool:
	var to := m.pos - player_pos
	if to.length() > 200.0:
		return false
	var ahead := Vector2.UP.rotated(yaw)
	var from_camera := to + ahead * _camera_back * Maze.TILE
	return from_camera.normalized().dot(ahead) > 0.68 and maze.can_see(player_pos, m.pos)


func _throw_fireball(m: Monster) -> void:
	var node := Node3D.new()
	Models.box(node, Vector3(0.26, 0.26, 0.26), Vector3.ZERO, Color("ff7a1c"), true)
	Models.box(node, Vector3(0.14, 0.34, 0.14), Vector3.ZERO, Color("ffe98a"), true)
	node.position = to_3d(m.pos, 0.7)
	_world.add_child(node)
	_fireballs.append({"pos": m.pos, "dir": m.dir, "node": node})


func _move_fireballs(delta: float) -> void:
	if frost_time > 0.0:
		return
	for f: Dictionary in _fireballs.duplicate():
		var at: Vector2 = f.pos
		var dir: Vector2 = f.dir
		var node: Node3D = f.node
		at += dir * 92.0 * delta
		f.pos = at
		node.position = to_3d(at, 0.7)
		node.rotation += Vector3(7, 9, 0) * delta
		var hit := at.distance_to(player_pos) < 8.0 and safe_time <= 0.0
		if hit or maze.box_hits(at, 2.0):
			_burst(at, Color("ff7a1c"))
			node.queue_free()
			_fireballs.erase(f)
			if hit:
				_hurt()
				return


func _hurt() -> void:
	hearts -= 1
	safe_time = 2.5
	_shake = 1.0
	_burst(player_pos, Color("ff3b3b"))
	for m in monsters:
		m.mode = "stun"
		m.timer = 1.6
	if hearts <= 0:
		sfx.play("dead")
		_store_best()
		_set_state(State.OVER)
	else:
		sfx.play("hurt")


func _store_best() -> void:
	if score <= best:
		return
	best = score
	var cfg := ConfigFile.new()
	cfg.set_value("score", "best", best)
	cfg.save(SAVE)


func _burst(at: Vector2, color: Color) -> void:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.07
	mesh.material = Models.material(color, true)
	p.mesh = mesh
	p.position = to_3d(at, 0.6)
	p.amount = 16
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector3(0, -6, 0)
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	_world.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _animate(delta: float) -> void:
	if state == State.PAUSE:
		return
	var now := Time.get_ticks_msec() / 1000.0
	_player.position = to_3d(player_pos)
	_player.rotation.y = lerp_angle(_player.rotation.y, _heading(_facing), 1.0 - exp(-delta * 14.0))
	_player.rotation.x = PI / 2 if state == State.OVER else 0.0
	_player.visible = state != State.CLEAR and (safe_time <= 0.0 or state == State.OVER or int(now * 12) % 2 == 0)
	_swing(_player, sin(_walk_time) * 0.8)
	_player_light.position = to_3d(player_pos, 1.8)
	if _water:
		_water.uv1_offset = Vector3(snappedf(now * 0.15, 1.0 / 16.0), 0, 0)
	for i in _torches.size():
		_torches[i].light_energy = 1.2 + 0.25 * sin(now * 7.0 + i * 2.1) * sin(now * 3.1 + i)
	for it: Dictionary in items:
		var node: Node3D = it.node
		var at: Vector2 = it.pos
		node.position.y = 0.5 + sin(now * 3.0 + at.x) * 0.07
		node.rotation.y = now * 2.0
	for m in monsters:
		_animate_monster(m, now, delta)
	_shake = maxf(0.0, _shake - delta * 2.5)
	_move_camera(delta)


## Turns a direction on the floor plan into a rotation for a model that faces -Z.
func _heading(dir: Vector2) -> float:
	return -(dir.angle() + PI / 2)


func _swing(model: Node3D, amount: float) -> void:
	for part in model.get_children():
		var id := String(part.name)
		if id.begins_with("LegL") or id.begins_with("ArmR"):
			part.rotation.x = amount
		elif id.begins_with("LegR") or id.begins_with("ArmL"):
			part.rotation.x = -amount


func _animate_monster(m: Monster, now: float, delta: float) -> void:
	var at := to_3d(m.pos)
	var frozen := frost_time > 0.0
	if not frozen:
		m.node.rotation.y = lerp_angle(m.node.rotation.y, _heading(m.dir), 1.0 - exp(-delta * 10.0))
		match m.kind:
			"ghost":
				at.y = 0.15 + sin(now * 3.0) * 0.12
			"imp":
				at.y = 0.25 + sin(now * 8.0) * 0.08
			"slime":
				var hop := maxf(0.0, sin(m.clock * 6.0)) if m.mode == "chase" else 0.0
				at.y = hop * 0.35
				m.node.scale = Vector3(1.1 - hop * 0.2, 0.85 + hop * 0.3, 1.1 - hop * 0.2)
			"spider", "brute":
				_swing(m.node, sin(now * (22.0 if m.kind == "spider" else 9.0)) * 0.6 if m.moving else 0.0)
		if m.mode == "windup":
			at.x += 0.05 if int(now * 30) % 2 == 0 else -0.05
	m.node.position = at


## Sits behind the player and slides closer when a wall is in the way.
func _move_camera(delta: float) -> void:
	var ahead := Vector2.UP.rotated(yaw)
	var free := 0.0
	while free < CAMERA_BACK and not maze.box_hits(player_pos - ahead * (free + 0.1) * Maze.TILE, 3.0):
		free += 0.1
	_camera_back = free if free < _camera_back else move_toward(_camera_back, free, delta * 4.0)
	var height := lerpf(2.0, 1.7, _camera_back / CAMERA_BACK) + _pitch * 0.55
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.12
	camera.position = to_3d(player_pos, height) - to_3d(ahead) * Maze.TILE * _camera_back + jolt
	camera.look_at(to_3d(player_pos, 0.95 - _pitch * 0.5) + to_3d(ahead) * Maze.TILE * 1.2)
