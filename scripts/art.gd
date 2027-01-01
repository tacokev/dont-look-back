class_name Art
## All pixel art lives here as text. Each character is one pixel, looked up in PAL.
## Sprites whose name is listed in MIRROR only store their left half.

const PAL := {
	"k": "120a1e", "h": "d8433b", "s": "f2c299", "b": "4a82c9", "d": "2b4f86", "o": "7a4a2a",
	"p": "6a3299", "q": "43206a", "l": "9a5cd0", "r": "ff3b3b", "w": "f6f0dc", "m": "35081a",
	"c": "d3c49c", "g": "bdeeff", "G": "7ab4d8", "y": "ffd75e", "Y": "c98a2b", "e": "4fe08a",
	"E": "1f9c62", "t": "4b4560", "T": "2e2940", "i": "7fe3ff", "I": "3a9bd6",
	"W": "ffffff", "x": "c9ccd6", "D": "3a3c44", "n": "26272d",
	"v": "6ad84a", "V": "b8ff8a", "u": "2f8a2c", "a": "5a4a6c", "f": "ffe98a", "z": "8a8d94",
	"Z": "5c5f68", "j": "d8402f", "J": "7a1a1a", "F": "ff7a1c",
}

const MIRROR := ["monster", "eyes", "ghost", "gem", "crown", "goblet", "heart", "frost", "hatch", "stairs",
	"slime", "spider", "watcher", "imp", "fireball", "urn", "barrel", "mushroom", "crystal", "ember", "pile", "tank", "shard"]

const SPRITES := {
	"player": [
		"..kkkkkkkk..",
		"..kWWWWWWk..",
		"..kWWWWWWk..",
		"..kWWWWWWk..",
		"..kWWWWWWk..",
		"..kWWWWWWk..",
		"..kWWWWWxk..",
		"..kxxxxxxk..",
		"..kkkkkkkk..",
		".kDDDDDDDDk.",
		"kDDDDDDDDDDk",
		"kDDDDDDDDDDk",
		"knkDDDDDDknk",
		".kknnnnnnkk.",
		"..knnkknnk..",
		"..kkkkkkkk..",
	],
	"monster": [
		"..kk........", ".kck........", ".kcck.......", ".kccck.kkkkk", "..kcckklllll", "...kkplppppp",
		"...kpllppppp", "..kpplpppppp", "..kppkkkpppp", "..kpkrrrkppp", "..kpkrrwkppp", "..kppkkkpppp",
		".kpppppppppp", ".kppkkkkkkkk", "kpppkwmwmwmw", "kppqkmmmmmmm", "kppqkmmmmmmm", "kpqqkmwmwmwm",
		"kpqqqkkkkkkk", "kpkqqqqqqqqq", "kwkqqqqqqqqq", ".kkkqqqqqqqq", "...kqqqkkkkk", "...kwqwk....", "....kkkk....",
	],
	"eyes": [
		"............", "............", "............", "............", "............", "............",
		"............", "............", "............", ".....rrr....", ".....rrw....", "............",
		"............", "............", "............", "............", "............", "............",
		"............", "............", "............", "............", "............", "............", "............",
	],
	"slime": ["......kkkk", "....kkvvvv", "...kvvvvvv", "..kvVvvvvv", "..kvvvvvvv", ".kvvvffkvv", ".kvvvfkkvv", ".kvvvffkvv", "kvvvvvvvvv", "kvvvvvvkkk", "kvvuvvvvvv", "kvuuuvvvvv", "kuuuuuuuuu", ".kkkkkkkkk"],
	"spider": [".a..........", "a.a.....kkkk", "a..a...kaaaa", "..a.a.kaaarr", ".a.a.akaaaar", "a...a.kaaarr", "a.aa.akaaaaa", ".a..a.kkaaaa", "a..a.a.kkkkk", "a.a..akaaaaa", "..a.a.karara", ".a...a.kaaaa", ".a......kaka"],
	"watcher": ["....kkkkk", "...kzzzzz", "...kzzzzz", "...kzkkzz", "...kzffzz", "...kzzzzz", "...kZzzkk", "k...kZZZZ", "kk.kkzzzz", "kzkzzzzzz", "kzkzzzzzz", "kZkzkzzzz", "kzkzkzzkk", "kZkzzkkzz", "kZkZzzzzz", ".kkZzzzzz", "..kZzzzzz", "..kZZzzzz", "..kZZZzzz", ".kkkkkkkk", ".kZZZZZZZ", ".kkkkkkkk"],
	"imp": ["...k.....", "..kk.....", "..kjk.kkk", "...kjkjjj", "....kjjjj", "k...kjffj", "kk..kjfkj", "kJk.kjjjj", "kJJkkjkkk", "kJJJkkjjj", "kJkJJkjjj", ".k.kkkjjj", ".....kjjj", "....kjjkk", "....kJk..", "....kkk.."],
	"fireball": ["...F", "..FF", ".FFy", ".Fyy", ".Fyw", ".Fyy", "..FF", "...F"],
	"urn": ["..kkk", "..koo", "...ko", ".kkoo", "koooo", "koooo", "koooo", ".kooo", "..kkk"],
	"barrel": [".kkkk", "kEEEE", "kyyyy", "kEEEE", "kEEEE", "kyyyy", "kEEEE", ".kkkk"],
	"mushroom": ["..kkk", ".kjjj", "kjwjj", "kjjjw", "kkkkk", "...kw", "...kw", "...kk"],
	"crystal": ["....k", "...ki", "...ki", ".k.ki", "kikkg", "kiikg", "kIiig", "kIIii", ".kkkk"],
	"ember": ["...kk", "..kFF", ".kFyy", "kJFFF", "kJJJJ", ".kkkk"],
	"pile": ["kkkkk", "kbbbb", "kkkkk", "kjjjj", "kkkkk", "keeee", "kkkkk"],
	"tank": [".kkkk", "kzzzz", "kegee", "keeee", "keege", "keeee", "keeee", "kzzzz", "kkkkk"],
	"shard": ["....k", "...kl", "..kll", ".kllw", ".kpll", "..kpl", "...kp", "....k"],
	"ghost": [
		"....kkkk", "..kkgggg", ".kgggggg", ".kggkkgg", "kgggkkgg", "kggggggg", "kgggggkk", "kgggggkk",
		"kGggggkk", "kGgggggg", "kGgggggg", "kGGggggg", "kGGGgggg", "kGkGGkGG", "kk.kk.kk",
	],
	"gem": ["..kkk", ".keee", "kewee", "kewee", "keeEE", ".keEE", "..kEE", "...kE", "....k"],
	"crown": ["k...k", "yk.ky", "ykkyy", "yyyyy", "yryyr", "yyyyy", "YYYYY", "kkkkk"],
	"goblet": ["kkkkk", "kyyyy", "kywyy", "kyyyy", ".kYyy", "..kYy", "...ky", "..kYy", ".kYYY", ".kkkk"],
	"heart": [".kk..", "krrk.", "krwrk", "krrrr", "krrrr", ".krrr", "..krr", "...kr", "....k"],
	"frost": ["..kkk", "..kcc", "..kkk", "...ki", "..kii", ".kiwi", "kiiii", "kIIII", "kIIII", ".kkkk"],
	"boots": ["kkkkk.....", "kyyyk.....", "kYyyk.....", "kYyyk.....", "kYyykkkk..", "kYyyyyyyk.", "kYYyyyyyyk", "kwwwwwwwwk", "kkkkkkkkkk"],
	"hatch": ["kkkkkkkk", "kttttttt", "ktTTTTTT", "ktTkTTkT", "ktTkTTkT", "ktTkTTkT", "ktTkTTkT", "ktTTTTTT", "ktTTTTTT", "ktTkTTkT", "ktTkTTkT", "ktTkTTkT", "ktTkTTkT", "ktTTTTTT", "kttttttt", "kkkkkkkk"],
	"stairs": ["kkkkkkkk", "kyyyyyyy", "kywwwwww", "kywwwwww", "kyyyyyyy", "kkyyyyyy", "kkyyyyyy", "kkkkkkkk", "kkkYYYYY", "kkkYYYYY", "kkkkkkkk", "kkkkoooo", "kkkkoooo", "kkkkkkkk", "kkkkkkkk", "kkkkkkkk"],
}

static var _cache := {}


static func tex(id: String) -> Texture2D:
	if not _cache.has(id):
		_cache[id] = ImageTexture.create_from_image(image(id))
	return _cache[id]


static func image(id: String) -> Image:
	if id.ends_with("_walk1") or id.ends_with("_walk2"):
		return _walk_frame(id)
	if id.ends_with("_eyes"):
		return _only_eyes(id.trim_suffix("_eyes"))
	var rows: Array = SPRITES[id]
	var mirrored := id in MIRROR
	var half: int = rows[0].length()
	var img := Image.create_empty(half * 2 if mirrored else half, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in half:
			var ch: String = rows[y][x]
			if ch == ".":
				continue
			var c := Color(PAL[ch])
			img.set_pixel(x, y, c)
			if mirrored:
				img.set_pixel(half * 2 - 1 - x, y, c)
	return img


## Lifts one foot by a pixel or two to get a walk cycle from the standing sprite.
static func _walk_frame(id: String) -> Image:
	var img := image(id.left(-6))
	var w := img.get_width()
	var h := img.get_height()
	var from := w / 2 if id.ends_with("1") else 0
	for x in range(from, from + w / 2):
		img.set_pixel(x, h - 3, img.get_pixel(x, h - 2))
		img.set_pixel(x, h - 2, img.get_pixel(x, h - 1))
		img.set_pixel(x, h - 1, Color.TRANSPARENT)
	return img


## Just the glowing pixels of a sprite, drawn on top so they show in the dark.
static func _only_eyes(id: String) -> Image:
	var img := image(id)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if not (c.is_equal_approx(Color(PAL["r"])) or c.is_equal_approx(Color(PAL["f"]))):
				img.set_pixel(x, y, Color.TRANSPARENT)
	return img


## Round light with hard steps, so the glow looks pixelated too.
static func light_tex(radius: int, steps: int) -> Texture2D:
	var key := "light%d_%d" % [radius, steps]
	if not _cache.has(key):
		var img := Image.create_empty(radius * 2, radius * 2, false, Image.FORMAT_RGBA8)
		for y in radius * 2:
			for x in radius * 2:
				var d := Vector2(x + 0.5 - radius, y + 0.5 - radius).length() / radius
				# A checkerboard nudge dithers the edge between two steps.
				d += 0.025 if (x + y) % 2 == 0 else 0.0
				var v := ceilf(clampf(1.0 - d, 0.0, 1.0) * steps) / steps
				img.set_pixel(x, y, Color(v, v, v, 1.0))
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## Brings a colour to a set brightness, so every map style reads well under the same light.
static func _level(c: Color, value: float, reference: Color) -> Color:
	var k := minf(value / maxf(reference.v, 0.01), 1.6)
	return Color(c.r * k, c.g * k, c.b * k).clamp()


## Paints a whole map into one image, using the textures and colours of its theme.
static func paint_map(maze: Maze, rng: RandomNumberGenerator, theme: Dictionary) -> Image:
	var T := Maze.TILE
	var img := Image.create_empty(maze.w * T, maze.h * T, false, Image.FORMAT_RGBA8)
	var a := Color(str(theme.a))
	var b := Color(str(theme.b))
	var f := Color(str(theme.f))
	var wall_kind: String = theme.wall
	var floor_kind: String = theme.floor
	var wall_a := _level(a, 0.62, a)
	var top := _level(a, 0.22, a)
	var floors: Array[Image] = []
	var faces: Array[Image] = []
	var pools: Array[Image] = []
	for i in 4:
		floors.append(Themes.paint(floor_kind, _level(f, 0.42, f), _level(b, 0.6, b), i))
		faces.append(Themes.paint(wall_kind, wall_a, _level(b, 0.5, b) if wall_kind == "brick" else b, i))
		pools.append(Themes.paint("water", Color("4a8a34"), b, i))
	var whole := Rect2i(0, 0, T, T)
	for ty in maze.h:
		for tx in maze.w:
			var o := Vector2i(tx, ty) * T
			var pick := rng.randi() % 4
			if not maze.is_wall(tx, ty):
				img.blit_rect(pools[0] if maze.is_wet(Vector2i(tx, ty)) else floors[pick], whole, o)
				if maze.is_wall(tx, ty - 1): # shadow under walls
					for y in 3:
						for x in T:
							var p := o + Vector2i(x, y)
							img.set_pixelv(p, img.get_pixelv(p).darkened(0.5))
				continue
			img.fill_rect(Rect2i(o, Vector2i(T, T)), top)
			for i in (40 if wall_kind == "hedge" else 6):
				img.set_pixelv(o + Vector2i(rng.randi_range(0, 15), rng.randi_range(0, 15)), top.lightened(0.1))
			if ty + 1 < maze.h and not maze.is_wall(tx, ty + 1):
				img.blit_rect(faces[pick], Rect2i(0, 0, T, 13), o + Vector2i(0, 3))
				img.fill_rect(Rect2i(o + Vector2i(0, 2), Vector2i(T, 1)), wall_a.lightened(0.2))
				if wall_kind == "sewer":
					_paint_pipe(img, o, pick)
	return img


static func _paint_pipe(img: Image, o: Vector2i, pick: int) -> void:
	img.fill_rect(Rect2i(o + Vector2i(0, 5), Vector2i(16, 4)), Color("8a5a3a"))
	img.fill_rect(Rect2i(o + Vector2i(0, 5), Vector2i(16, 1)), Color("c08a5a"))
	img.fill_rect(Rect2i(o + Vector2i(0, 9), Vector2i(16, 1)), Color("2e2018"))
	if pick == 0: # a joint that leaks slime
		img.fill_rect(Rect2i(o + Vector2i(6, 4), Vector2i(4, 6)), Color("5a3a2a"))
		img.fill_rect(Rect2i(o + Vector2i(7, 10), Vector2i(2, 6)), Color("7ae04a"))
