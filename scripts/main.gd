extends Node2D
## Game flow, player, monsters and pickups. Tuning numbers are at the top.

enum State { TITLE, PLAY, PAUSE, CLEAR, OVER }

const WALK := 68.0
const SPRINT := 104.0
const STAMINA_DRAIN := 0.42 # per second, out of 1
const STAMINA_REGEN := 0.24
const MAX_HEARTS := 3
const BODY := 4.0 # half the player's collision box
const RELICS := ["gem", "crown", "goblet"]
const SAVE := "user://best.cfg"


const HINTS := {
	"ghost": "GHOSTS DRIFT THROUGH WALLS",
	"slime": "SLIMES ARE FAST IN WATER",
	"spider": "SPIDERS SPRINT, THEN REST",
	"watcher": "WATCHERS FREEZE WHEN YOU FACE THEM",
	"imp": "IMPS THROW FIREBALLS",
}


class Monster:
	var kind: String
	var node: Node2D
	var sprite: Sprite2D
	var pos: Vector2
	var mode := "chase" # chase, windup, lunge, stun
	var timer := 0.0
	var cooldown := 3.0
	var dir := Vector2.ZERO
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

var maze: Maze
var monsters: Array[Monster] = []
var items: Array[Dictionary] = []
var touch_move := Vector2.ZERO
var touch_sprint := false

var _rng := RandomNumberGenerator.new()
var _world: Node2D
var _player: Sprite2D
var _player_light: PointLight2D
var _hatch: Sprite2D
var _hatch_light: PointLight2D
var _torches: Array[PointLight2D] = []
var _unshaded := CanvasItemMaterial.new()
var _walk_time := 0.0
var _theme: Dictionary
var _seen_kinds := {}
var _fireballs: Array[Dictionary] = []
var _velocity := Vector2.ZERO
var _facing := Vector2.DOWN
var _beat := 0.0
var _shake := 0.0

@onready var camera := Camera2D.new()
@onready var sfx := Sfx.new()
@onready var hud := Hud.new()


func _ready() -> void:
	_rng.randomize()
	_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_bind("left", [KEY_A, KEY_LEFT], JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1)
	_bind("right", [KEY_D, KEY_RIGHT], JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1)
	_bind("up", [KEY_W, KEY_UP], JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1)
	_bind("down", [KEY_S, KEY_DOWN], JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1)
	_bind("sprint", [KEY_SHIFT, KEY_SPACE], JOY_BUTTON_A)
	_bind("start", [KEY_ENTER, KEY_SPACE], JOY_BUTTON_START)
	_bind("pause", [KEY_P, KEY_ESCAPE], JOY_BUTTON_BACK)
	_bind("mute", [KEY_M], JOY_BUTTON_Y)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = cfg.get_value("score", "best", 0)
	add_child(camera)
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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		sfx.toggle_mute()
	elif event.is_action_pressed("pause") and state == State.PLAY:
		_set_state(State.PAUSE)
	elif event.is_action_pressed("start") or event.is_action_pressed("pause") \
			or (event is InputEventMouseButton and event.pressed):
		advance()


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
	_world = Node2D.new()
	add_child(_world)
	monsters.clear()
	items.clear()
	_torches.clear()
	_fireballs.clear()
	_velocity = Vector2.ZERO
	stamina = 1.0
	tired = false
	boots_time = 0.0
	frost_time = 0.0
	safe_time = 1.5
	level_time = 0.0
	exit_open = false
	_theme = Themes.for_level(level)
	var rooms: int = _theme.rooms
	var loops: float = _theme.loops
	maze = Maze.new(mini(6 + level, 13), mini(5 + level / 2, 9), _rng, rooms, loops, _theme.has("wet"))

	var dark := CanvasModulate.new()
	dark.color = Color(str(_theme.ambient)).darkened(0.5)
	_world.add_child(dark)
	_build_map()

	var cells: Array[Vector2i] = []
	for y in maze.rows:
		for x in maze.cols:
			cells.append(Vector2i(x, y))
	_shuffle(cells)
	var home: Vector2i = cells.pop_back()
	player_pos = maze.cell_center(home)
	# Farthest cells last, so monsters can take the far end of the crypt.
	var by_distance := cells.duplicate()
	by_distance.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(home) < b.distance_squared_to(home))

	var exit_cell: Vector2i = cells.pop_back()
	exit_pos = maze.cell_center(exit_cell)
	_hatch = _sprite("hatch", exit_pos)
	_hatch_light = _light(exit_pos, 56, Color("ffd75e"), 0.0)

	relics_total = mini(5 + level, 14)
	relics_left = relics_total
	for i in relics_total:
		_add_item(RELICS[i % RELICS.size()], cells.pop_back())
	_add_item("boots", cells.pop_back())
	_add_item("frost", cells.pop_back())
	if hearts < MAX_HEARTS:
		_add_item("heart", cells.pop_back())

	_player = _sprite("player", player_pos)
	_player.z_index = 2
	_player_light = _light(player_pos, 104, Color("ffdca8"), 1.15)
	hint = ""
	var roster: Array = _theme.roster
	for i in mini(1 + level / 2, 5):
		var kind: String = roster[i % roster.size()]
		_spawn_monster(by_distance[-1 - i], kind)
		if not _seen_kinds.has(kind):
			_seen_kinds[kind] = true
			if hint == "" and HINTS.has(kind):
				hint = HINTS[kind]

	camera.position = player_pos.round()
	say("FLOOR %d: %s" % [level, _theme.name], 3.0)
	_set_state(State.PLAY)


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func _sprite(id: String, at: Vector2, glow := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Art.tex(id)
	s.position = at
	if glow:
		s.material = _unshaded
	_world.add_child(s)
	return s


func _light(at: Vector2, radius: int, color: Color, energy: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = Art.light_tex(radius, 7)
	l.position = at
	l.color = color
	l.energy = energy
	_world.add_child(l)
	return l


func _build_map() -> void:
	var tex := ImageTexture.create_from_image(Art.paint_map(maze, _rng, _theme))
	# Split in chunks: the renderer only allows a handful of lights per sprite.
	var chunk := 128
	for y in range(0, maze.h * Maze.TILE, chunk):
		for x in range(0, maze.w * Maze.TILE, chunk):
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.region_enabled = true
			s.region_rect = Rect2(x, y, chunk, chunk).intersection(Rect2(Vector2.ZERO, tex.get_size()))
			s.position = Vector2(x, y)
			_world.add_child(s)
	var torch := Color(str(_theme.torch))
	var prop: String = _theme.prop
	for cy in maze.rows:
		for cx in maze.cols:
			if _rng.randf() < 0.4:
				_sprite(prop, maze.cell_center(Vector2i(cx, cy)) + Vector2(-10, -9))
			var t := Vector2i(cx * Maze.PITCH + 1, cy * Maze.PITCH)
			if maze.is_wall(t.x, t.y) and (cx * 2 + cy * 3) % 5 == 0:
				var at := Vector2(t * Maze.TILE) + Vector2(16, 9)
				_torches.append(_light(at, 48, torch, 0.9))
				var flame := ColorRect.new()
				flame.color = Color("7a4a2a")
				flame.size = Vector2(2, 5)
				flame.position = at + Vector2(-1, 1)
				_world.add_child(flame)
				for layer: Array in [[4, 5, torch], [2, 3, torch.lightened(0.6)]]:
					var f := ColorRect.new()
					f.color = layer[2]
					f.size = Vector2(layer[0], layer[1])
					f.position = at + Vector2(-layer[0] / 2.0, 1 - layer[1])
					f.material = _unshaded
					_world.add_child(f)


func _add_item(id: String, cell: Vector2i) -> void:
	var at := maze.cell_center(cell) + Vector2(_rng.randi_range(-7, 7), _rng.randi_range(-7, 7))
	items.append({"id": id, "pos": at, "node": _sprite(id, at, true)})


func _spawn_monster(cell: Vector2i, kind: String) -> void:
	var m := Monster.new()
	m.kind = kind
	m.pos = maze.cell_center(cell)
	m.step = m.pos
	m.node = Node2D.new()
	m.node.z_index = 3
	_world.add_child(m.node)
	m.sprite = Sprite2D.new()
	m.sprite.texture = Art.tex("monster" if kind == "brute" else kind)
	m.node.add_child(m.sprite)
	if kind == "ghost":
		m.sprite.modulate.a = 0.75
		m.sprite.material = _unshaded
	else:
		var eyes := Sprite2D.new() # glow in the dark
		eyes.texture = Art.tex("eyes" if kind == "brute" else kind + "_eyes")
		eyes.material = _unshaded
		m.sprite.add_child(eyes)
	m.node.position = m.pos
	monsters.append(m)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	state_time += delta
	message_time = maxf(0.0, message_time - delta)
	if state == State.PLAY:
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
		if d < (14.0 if m.kind == "brute" else 11.0) and not harmless and safe_time <= 0.0 and frost_time <= 0.0:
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
		_walk_time += delta * (13.0 if sprinting else 8.0)
		_facing = dir
		if absf(dir.x) > 0.1:
			_player.flip_h = dir.x < 0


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
					_hatch.texture = Art.tex("stairs")
					_hatch.material = _unshaded
					_hatch_light.energy = 1.2
					say("EXIT OPEN! RUN!", 2.5)
					sfx.play("open")


func _move_monster(m: Monster, delta: float) -> void:
	var to_player := player_pos - m.pos
	var progress := 1.0 - float(relics_left) / relics_total
	var speed := minf(44.0 + level * 4.0 + progress * 10.0, 80.0)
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


## True while the player faces the watcher with nothing in the way.
func _is_watched(m: Monster) -> bool:
	var to := m.pos - player_pos
	return to.length() < 180.0 and to.normalized().dot(_facing) > 0.5 and maze.can_see(player_pos, m.pos)


func _throw_fireball(m: Monster) -> void:
	var node := _sprite("fireball", m.pos, true)
	node.z_index = 4
	_fireballs.append({"pos": m.pos, "dir": m.dir, "node": node})


func _move_fireballs(delta: float) -> void:
	if frost_time > 0.0:
		return
	for f: Dictionary in _fireballs.duplicate():
		var at: Vector2 = f.pos
		var dir: Vector2 = f.dir
		var node: Node2D = f.node
		at += dir * 92.0 * delta
		f.pos = at
		node.position = at.round()
		node.rotation = dir.angle() + PI / 2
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
	var p := CPUParticles2D.new()
	p.position = at
	p.color = color
	p.amount = 14
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.gravity = Vector2(0, 60)
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 70.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.material = _unshaded
	p.z_index = 5
	_world.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _animate(delta: float) -> void:
	if state == State.PAUSE:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var frame := ["", "_walk1", "", "_walk2"][int(_walk_time) % 4] as String
	_player.texture = Art.tex("player" + frame)
	_player.position = player_pos.round() + Vector2(0, -4)
	_player.visible = state != State.CLEAR and (safe_time <= 0.0 or state == State.OVER or int(now * 12) % 2 == 0)
	_player.rotation = PI / 2 if state == State.OVER else 0.0
	_player_light.position = player_pos
	_player_light.energy = 1.15 + 0.05 * sin(now * 9.0)
	for i in _torches.size():
		_torches[i].energy = 0.85 + 0.15 * sin(now * 7.0 + i * 2.1) * sin(now * 3.1 + i)
	for it in items:
		it.node.position = it.pos + Vector2(0, roundf(sin(now * 4.0 + it.pos.x) * 1.5))
	for m in monsters:
		_animate_monster(m, now)
	_shake = maxf(0.0, _shake - delta * 2.5)
	camera.position = camera.position.lerp(player_pos, 1.0 - exp(-delta * 9.0))
	camera.offset = Vector2(randf_range(-5, 5), randf_range(-5, 5)).round() * _shake


func _animate_monster(m: Monster, now: float) -> void:
	# Feet stand on m.pos, so taller sprites are lifted more.
	var lift := m.sprite.texture.get_height() / 2.0 - 5.0
	if frost_time <= 0.0 and m.mode != "stun":
		match m.kind:
			"ghost":
				lift += 2.0 + absf(sin(now * 4.0)) * 2.0
			"imp":
				lift += 4.0 + sin(now * 8.0) * 2.0
			"slime":
				var hop := maxf(0.0, sin(m.clock * 6.0))
				lift += hop * 6.0
				m.sprite.scale = Vector2(1.1 - hop * 0.2, 0.85 + hop * 0.3)
			"brute", "spider":
				if m.moving:
					lift += absf(sin(now * (20.0 if m.kind == "spider" else 10.0))) * 2.0
	m.node.position = (m.pos - Vector2(0, lift)).round()
	if m.mode == "windup":
		m.node.position.x += 1 if int(now * 30) % 2 == 0 else -1
	if absf(m.dir.x) > 0.1:
		m.sprite.flip_h = m.dir.x < 0
	var tint := Color.WHITE
	if frost_time > 0.0:
		tint = Color(0.5, 0.9, 1.6)
	elif m.mode in ["windup", "lunge"]:
		tint = Color(1.5, 0.8, 0.8)
	m.sprite.modulate = Color(tint, m.sprite.modulate.a)
