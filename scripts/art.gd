class_name Art
## All pixel art lives here as text. Each character is one pixel, looked up in PAL.
## Sprites whose name is listed in MIRROR only store their left half.

const PAL := {
	"k": "120a1e", "h": "d8433b", "s": "f2c299", "b": "4a82c9", "d": "2b4f86", "o": "7a4a2a",
	"p": "6a3299", "q": "43206a", "l": "9a5cd0", "r": "ff3b3b", "w": "f6f0dc", "m": "35081a",
	"c": "d3c49c", "g": "bdeeff", "G": "7ab4d8", "y": "ffd75e", "Y": "c98a2b", "e": "4fe08a",
	"E": "1f9c62", "t": "4b4560", "T": "2e2940", "i": "7fe3ff", "I": "3a9bd6",
}

const MIRROR := ["monster", "eyes", "ghost", "gem", "crown", "goblet", "heart", "frost", "hatch", "stairs"]

const SPRITES := {
	"player": [
		"...kkkkkk...", "..khhhhhhk..", ".khhhhhhhhk.", ".khhsssshhk.", ".khsssssshk.",
		".khsksskshk.", ".khsssssshk.", "..khsssshk..", ".kbhhhhhhbk.", "kbbbhhhhbbbk",
		"kbbbbbbbbbbk", "kskbbbbbbksk", ".kkddddddkk.", "..kddkkddk..", "..kookkook..", "..kkkkkkkk..",
	],
	"player_back": [
		"...kkkkkk...", "..khhhhhhk..", ".khhhhhhhhk.", ".khhhhhhhhk.", ".khhhhhhhhk.",
		".khhhhhhhhk.", ".khhhhhhhhk.", "..khhhhhhk..", ".kbhhhhhhbk.", "kbbbbhhbbbbk",
		"kbbbbhhbbbbk", "kskbbbbbbksk", ".kkddddddkk.", "..kddkkddk..", "..kookkook..", "..kkkkkkkk..",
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


## Paints the whole crypt into one image: flagstone floor, wall tops and brick faces.
static func paint_map(maze: Maze, rng: RandomNumberGenerator, hue: float) -> Image:
	var T := Maze.TILE
	var img := Image.create_empty(maze.w * T, maze.h * T, false, Image.FORMAT_RGBA8)
	var tint := func(s: float, v: float) -> Color: return Color.from_hsv(hue, s, v)
	for ty in maze.h:
		for tx in maze.w:
			var o := Vector2i(tx, ty) * T
			if not maze.is_wall(tx, ty):
				var base := rng.randf_range(0.34, 0.42)
				img.fill_rect(Rect2i(o, Vector2i(T, T)), tint.call(0.28, 0.24))
				if rng.randf() < 0.5:
					img.fill_rect(Rect2i(o, Vector2i(15, 15)), tint.call(0.25, base))
					img.fill_rect(Rect2i(o, Vector2i(15, 1)), tint.call(0.22, base + 0.07))
				else:
					for half in 2:
						var v := base + half * 0.03
						img.fill_rect(Rect2i(o + Vector2i(0, half * 8), Vector2i(15, 7)), tint.call(0.25, v))
						img.fill_rect(Rect2i(o + Vector2i(0, half * 8), Vector2i(15, 1)), tint.call(0.22, v + 0.07))
				for i in rng.randi_range(0, 5):
					img.set_pixelv(o + Vector2i(rng.randi_range(1, 13), rng.randi_range(1, 13)), tint.call(0.3, 0.27))
				if rng.randf() < 0.1: # moss
					for i in 14:
						var m := Vector2i(rng.randi_range(1, 9), rng.randi_range(1, 9)) + Vector2i(rng.randi_range(0, 4), rng.randi_range(0, 4))
						img.set_pixelv(o + m, Color("3f6b45"))
				if maze.is_wall(tx, ty - 1): # shadow under walls
					img.fill_rect(Rect2i(o, Vector2i(T, 3)), tint.call(0.35, 0.17))
			else:
				img.fill_rect(Rect2i(o, Vector2i(T, T)), tint.call(0.45, 0.2))
				for i in 5:
					img.set_pixelv(o + Vector2i(rng.randi_range(1, 14), rng.randi_range(1, 14)), tint.call(0.42, 0.26))
				if ty + 1 < maze.h and not maze.is_wall(tx, ty + 1):
					img.fill_rect(Rect2i(o + Vector2i(0, 3), Vector2i(T, 13)), tint.call(0.5, 0.24))
					for row in 3:
						for b in range(-1, 2):
							var x0 := b * 8 + (4 if row % 2 else 0)
							var r := Rect2i(x0, 4 + row * 4, 7, 3).intersection(Rect2i(0, 0, T, T))
							if r.size.x > 0:
								var v := rng.randf_range(0.46, 0.58)
								img.fill_rect(Rect2i(o + r.position, r.size), tint.call(0.36, v))
								img.fill_rect(Rect2i(o + r.position, Vector2i(r.size.x, 1)), tint.call(0.3, v + 0.1))
					img.fill_rect(Rect2i(o + Vector2i(0, 2), Vector2i(T, 1)), tint.call(0.3, 0.62))
	return img
