class_name Themes
## One entry per map style. Floors use them in order, then start over.
## roster: which monsters live there, in the order they are added as floors get harder.

const LIST: Array[Dictionary] = [
	{"name": "CRYPT", "wall": "brick", "floor": "slabs", "a": "6b5a8c", "b": "3c3054", "f": "554a6e", "fog": "0c0816",
		"ambient": "6a5a9a", "torch": "ff8a3c", "height": 2.0, "roof": false, "rooms": 1, "loops": 0.14, "prop": "urn", "roster": ["brute", "ghost"]},
	{"name": "SEWER", "wall": "sewer", "floor": "slabs", "a": "6f7f5a", "b": "36442f", "f": "4f5a45", "fog": "0a140c",
		"ambient": "5f8a62", "torch": "b8ff6a", "height": 2.6, "roof": true, "rooms": 1, "loops": 0.25, "prop": "barrel", "wet": true, "roster": ["slime", "brute"]},
	{"name": "GARDEN", "wall": "hedge", "floor": "grass", "a": "3f8a48", "b": "1d4a2c", "f": "3a5c34", "fog": "0b1830",
		"ambient": "6c86c0", "torch": "ffe08a", "height": 1.8, "roof": false, "rooms": 3, "loops": 0.3, "prop": "mushroom", "roster": ["spider", "ghost"]},
	{"name": "ICE CAVE", "wall": "ice", "floor": "ice", "a": "9fdcf5", "b": "4a86b8", "f": "86b8d8", "fog": "10283c",
		"ambient": "7fa8cc", "torch": "8ae8ff", "height": 2.2, "roof": false, "rooms": 2, "loops": 0.2, "prop": "crystal", "slippery": true, "roster": ["watcher", "ghost"]},
	{"name": "FORGE", "wall": "lava", "floor": "lava", "a": "4a3030", "b": "ff7a1c", "f": "3a2828", "fog": "220a04",
		"ambient": "a05a40", "torch": "ff5a1c", "height": 2.6, "roof": true, "rooms": 2, "loops": 0.2, "prop": "ember", "roster": ["imp", "brute", "spider"]},
	{"name": "LIBRARY", "wall": "books", "floor": "planks", "a": "7a4a2a", "b": "3c2214", "f": "7a5232", "fog": "120a06",
		"ambient": "8a6a50", "torch": "ffc86a", "height": 2.6, "roof": true, "rooms": 1, "loops": 0.1, "prop": "books", "roster": ["watcher", "ghost", "spider"]},
	{"name": "LAB", "wall": "panel", "floor": "tiles", "a": "b8c4cc", "b": "5a6a78", "f": "94a2ac", "fog": "0a1418",
		"ambient": "7a95a0", "torch": "7affc8", "height": 2.4, "roof": true, "rooms": 3, "loops": 0.15, "prop": "tank", "roster": ["slime", "imp", "spider", "brute"]},
	{"name": "THE VOID", "wall": "void", "floor": "void", "a": "2a1450", "b": "e05aff", "f": "1c0e38", "fog": "08020f",
		"ambient": "8a4ac0", "torch": "e05aff", "height": 1.4, "roof": false, "rooms": 4, "loops": 0.35, "prop": "shard", "roster": ["watcher", "imp", "ghost", "brute", "spider"]},
]

const SIZE := 16

static var _cache := {}


static func for_level(level: int) -> Dictionary:
	return LIST[(level - 1) % LIST.size()]


static func texture(kind: String, a: Color, b: Color) -> Texture2D:
	var key := kind + a.to_html() + b.to_html()
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_paint(kind, a, b))
	return _cache[key]


## Paints one 16x16 tile. a is the main colour, b the second one.
static func _paint(kind: String, a: Color, b: Color) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var c := a
			var noise := rng.randf_range(-0.06, 0.06)
			match kind:
				"brick", "sewer":
					var row := y / 4
					var shift := 4 if row % 2 == 1 else 0
					if y % 4 == 3 or (x + shift) % 8 == 7:
						c = b
					elif y % 4 == 0:
						c = a.lightened(0.12)
					if kind == "sewer" and y > 9 and rng.randf() < 0.35:
						c = Color("4f8a3a")
				"slabs":
					c = a.darkened(0.4) if x == 15 or y == 15 or (y == 7 and x < 8) else a
				"hedge", "grass":
					var r := rng.randf()
					c = a if r < 0.5 else a.lightened(0.12) if r < 0.65 else a.lerp(b, 0.6 if kind == "hedge" else 0.3)
					if kind == "hedge" and rng.randf() < 0.015:
						c = Color("ff8ac0")
				"ice":
					var band := (x + y * 2) % 16
					c = a.lightened(0.35) if band == 0 else a.lerp(b, 0.35) if band > 10 else a
				"lava":
					var crack := absi((x * 3 + int(sin(y * 0.9) * 4.0) + 64) % 16 - 8)
					c = b if crack == 0 else a.lightened(0.08) if y % 8 == 0 else a
				"books":
					var spines: Array[String] = ["a83a3a", "3a6aa8", "3a8a5a", "c09a3a", "7a4a9a"]
					if y % 8 == 7:
						c = a
					elif y % 8 == 0:
						c = b.darkened(0.4)
					else:
						c = Color(spines[(x / 2 * 7 + y / 8 * 3) % 5])
						if x % 2 == 1:
							c = c.darkened(0.25)
				"planks":
					c = b if y % 5 == 4 or (x == 5 and y < 5) or (x == 12 and y > 9) else a
				"panel":
					c = b if x == 0 or y == 0 else a
					if y == 8 and x > 2 and x < 13:
						c = Color("4affc0")
				"tiles":
					c = a.darkened(0.35) if x % 8 == 0 or y % 8 == 0 else a
				"void":
					c = b if x == 0 or y == 0 else a
					if rng.randf() < 0.03:
						c = Color.WHITE
				"water":
					var wave := int(sin(x * TAU / 16.0) * 1.5 + 32.0) + y
					c = a.lightened(0.3) if wave % 8 == 0 else a
			img.set_pixel(x, y, Color(c.r + noise, c.g + noise, c.b + noise, 1.0).clamp())
	return img


## Glow map for the styles whose second colour shines.
static func glow_texture(kind: String) -> Texture2D:
	var key := "glow_" + kind
	if not _cache.has(key):
		var img := _paint(kind, Color.BLACK, Color.WHITE)
		for y in SIZE:
			for x in SIZE:
				var v := 1.0 if img.get_pixel(x, y).v > 0.7 else 0.0
				img.set_pixel(x, y, Color(v, v, v))
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]
