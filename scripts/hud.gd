class_name Hud
extends Control
## Everything drawn on top of the crypt: title, score, meters, messages, touch controls.

const WHITE := Color("f6f0dc")
const GOLD := Color("ffd75e")
const RED := Color("ff3b3b")
const DIM := Color("9a90b8")
const INK := Color("0a0712")

var game: Node
var _font: FontFile = preload("res://fonts/PressStart2P.ttf")
var _touch_seen := false
var _stick_id := -1
var _stick_from: Vector2
var _stick_to: Vector2
var _sprint_id := -1
var _look_id := -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_font.hinting = TextServer.HINTING_NONE
	_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED


func _pause_button() -> Rect2:
	return Rect2(size.x / 2 - 14, 2, 28, 22)


func _run_button() -> Rect2:
	return Rect2(size.x - 62, size.y - 62, 56, 56)


## Left half of the screen is a floating joystick. On the right, drag to look around
## or hold the RUN button.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch_seen = true
		if event.pressed:
			if game.state != game.State.PLAY:
				return
			if _pause_button().has_point(event.position):
				game.pause()
				get_viewport().set_input_as_handled()
			elif event.position.x < size.x / 2 and _stick_id < 0:
				_stick_id = event.index
				_stick_from = event.position
				_stick_to = event.position
			elif _run_button().has_point(event.position):
				_sprint_id = event.index
			elif _look_id < 0:
				_look_id = event.index
		elif event.index == _stick_id:
			_stick_id = -1
		elif event.index == _sprint_id:
			_sprint_id = -1
		elif event.index == _look_id:
			_look_id = -1
	elif event is InputEventScreenDrag and event.index == _look_id:
		game.look(event.relative * 0.012)
	elif event is InputEventScreenDrag and event.index == _stick_id:
		_stick_to = event.position
	var pull := _stick_to - _stick_from
	game.touch_move = pull if _stick_id >= 0 and pull.length() > 5.0 else Vector2.ZERO
	game.touch_sprint = _sprint_id >= 0


func _text(s: String, pos: Vector2, color := WHITE, px := 8) -> void:
	pos = pos.round()
	draw_string(_font, pos + Vector2(px / 8, px / 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)
	draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _centered(s: String, y: float, color := WHITE, px := 8) -> void:
	_text(s, Vector2((size.x - s.length() * px) / 2, y), color, px)


func _draw() -> void:
	match game.state:
		game.State.TITLE:
			_draw_title()
		game.State.OVER:
			_draw_play()
			draw_rect(Rect2(Vector2.ZERO, size), Color(INK, minf(game.state_time, 0.75)))
			var y := size.y / 2
			_centered("IT GOT YOU", y - 34, RED, 16)
			_centered("FLOOR %d" % game.level, y - 12)
			_centered("SCORE %d" % game.score, y + 2, GOLD)
			_centered("NEW BEST!" if game.score >= game.best and game.score > 0 else "BEST %d" % game.best, y + 16, DIM)
			if game.state_time > 0.8:
				_prompt("TAP TO RETRY" if _touch_seen else "PRESS ENTER TO RETRY", y + 42)
		game.State.PAUSE:
			_draw_play()
			draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.7))
			_centered("PAUSED", size.y / 2, WHITE, 16)
			_prompt("TAP TO RESUME" if _touch_seen else "PRESS ENTER TO RESUME", size.y / 2 + 24)
		_:
			_draw_play()


func _prompt(s: String, y: float) -> void:
	if int(Time.get_ticks_msec() / 450.0) % 3 != 0:
		_centered(s, y, GOLD)


func _draw_title() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var mid := size.y / 2
	# Brick wall lit from the middle, and a floor to run along.
	var floor_y := roundf(mid + 36)
	for row in range(0, int(floor_y / 8) + 1):
		for col in range(-1, int(size.x / 16) + 1):
			var r := Rect2(col * 16 + (8 if row % 2 else 0), floor_y - (row + 1) * 8, 15, 7)
			var d := Vector2(r.get_center().x - size.x / 2, (r.get_center().y - mid) * 1.5).length()
			var v := roundf(clampf(1.0 - d / 210.0, 0.0, 1.0) * 6.0) / 6.0
			draw_rect(r, Color("171028").lerp(Color("3d2a5c"), v))
	draw_rect(Rect2(0, floor_y, size.x, 3), Color("5d4580"))
	draw_rect(Rect2(0, floor_y + 3, size.x, size.y), Color("120b20"))

	# The chase.
	var span := size.x + 140
	var x := fmod(now * 62.0, span) - 40
	var step := ["", "_walk1", "", "_walk2"][int(now * 10) % 4] as String
	draw_texture(Art.tex("player" + step), Vector2(x, floor_y - 15).round())
	draw_texture(Art.tex("monster"), Vector2(x - 54 + sin(now * 2.0) * 5.0, floor_y - 24 - absf(sin(now * 9.0)) * 4.0).round())
	for i in 9:
		var gx := 24 + i * (size.x - 48) / 8.0
		if gx > x + 4:
			var id: String = ["gem", "crown", "goblet"][i % 3]
			draw_texture(Art.tex(id), Vector2(gx - 5, floor_y - 12 + sin(now * 4.0 + i) * 1.5).round())

	_centered("DON'T", mid - 52, WHITE, 16)
	_centered("LOOK BACK", mid - 24, RED, 24)
	_prompt("TAP TO START" if _touch_seen else "PRESS ENTER OR CLICK", mid + 2)
	_centered("GRAB THE RELICS, FIND THE EXIT", floor_y + 16)
	_centered("LEFT: MOVE  RIGHT: LOOK" if _touch_seen else "WASD: MOVE  MOUSE: LOOK  SHIFT: RUN", floor_y + 30, DIM)
	_centered("BEST %d" % game.best if game.best > 0 else "P: PAUSE  M: MUTE", floor_y + 44, DIM)


func _draw_play() -> void:
	# Red edges when the monster is close.
	if game.danger > 0.35 and game.state == game.State.PLAY:
		var pulse: float = (game.danger - 0.35) * (0.24 + 0.1 * sin(Time.get_ticks_msec() / 90.0))
		for i in 4:
			draw_rect(Rect2(Vector2(i, i) * 4 + Vector2(2, 2), size - Vector2(i, i) * 8 - Vector2(4, 4)), Color(RED, pulse * (4 - i) / 2.0), false, 4.0)
	if game.frost_time > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.4, 0.8, 1.0, 0.1))

	for i in game.MAX_HEARTS:
		draw_texture(Art.tex("heart"), Vector2(6 + i * 12, 6), Color.WHITE if i < game.hearts else Color(0.2, 0.16, 0.3))
	draw_texture(Art.tex("gem"), Vector2(6, 19))
	_text("%d/%d" % [game.relics_total - game.relics_left, game.relics_total], Vector2(20, 28))
	var s := "%d" % game.score
	_text(s, Vector2(size.x - 6 - s.length() * 8, 15), GOLD)
	var f := "FLOOR %d" % game.level
	_text(f, Vector2(size.x - 6 - f.length() * 8, 28), DIM)
	if game.sfx.muted:
		_text("MUTED", Vector2(size.x - 46, 41), DIM)

	# Stamina, and boots timer while it lasts.
	var bar := Rect2(6, size.y - 13, 64, 7)
	draw_rect(bar.grow(1), INK)
	var fill: float = game.boots_time / 5.0 if game.boots_time > 0.0 else game.stamina
	var color := GOLD if game.boots_time > 0.0 else RED if game.tired else Color("4fe08a")
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * fill), bar.size.y)), color)
	_text("BOOTS" if game.boots_time > 0.0 else "TIRED" if game.tired else "RUN", Vector2(74, size.y - 5), color)

	if game.state == game.State.PLAY:
		_draw_compass()
	if game.message_time > 0.0:
		_centered(game.message, size.y / 2 - 38, GOLD if game.exit_open else WHITE, 16 if game.message.length() * 16 < size.x - 8 else 8)
		if game.hint != "":
			_centered(game.hint, size.y / 2 - 24, DIM)
	if _touch_seen and game.state == game.State.PLAY:
		_draw_touch()


## Arrows around the player: green for the closest relic, gold for the exit,
## red for a monster that is close, which matters most when it is behind you.
func _draw_compass() -> void:
	var target: Vector2 = game.exit_pos
	if not game.exit_open:
		var closest := INF
		for it: Dictionary in game.items:
			var at: Vector2 = it.pos
			if it.id in game.RELICS and game.player_pos.distance_to(at) < closest:
				closest = game.player_pos.distance_to(at)
				target = at
	_arrow(target, GOLD if game.exit_open else Color("4fe08a"), 40.0)
	for m in game.monsters:
		if game.player_pos.distance_to(m.pos) < 110.0:
			_arrow(m.pos, RED, 52.0)


func _arrow(target: Vector2, color: Color, reach: float) -> void:
	var to: Vector2 = target - game.player_pos
	if to.length() < 24.0:
		return
	var dir := to.normalized().rotated(-game.yaw)
	var middle: Vector2 = game.player_on_screen()
	# Squashed, so the ring looks like it lies on the ground.
	var at := middle + dir * Vector2(reach, reach * 0.55)
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([at + dir * 6, at + side * 4 - dir * 3, at - side * 4 - dir * 3]), Color(color, 0.9))


func _draw_touch() -> void:
	var soft := Color(1, 1, 1, 0.16)
	var base := _stick_from if _stick_id >= 0 else Vector2(44, size.y - 52)
	var knob := base + ((_stick_to - _stick_from).limit_length(16) if _stick_id >= 0 else Vector2.ZERO)
	draw_rect(Rect2(base - Vector2(20, 20), Vector2(40, 40)), soft)
	draw_rect(Rect2(knob - Vector2(8, 8), Vector2(16, 16)), Color(1, 1, 1, 0.35))
	var b := _run_button().get_center()
	draw_rect(_run_button(), Color(GOLD, 0.45 if _sprint_id >= 0 else 0.2))
	_text("RUN", b + Vector2(-12, 4))
	var p := _pause_button()
	draw_rect(Rect2(p.position + Vector2(9, 5), Vector2(4, 12)), Color(1, 1, 1, 0.5))
	draw_rect(Rect2(p.position + Vector2(16, 5), Vector2(4, 12)), Color(1, 1, 1, 0.5))
