class_name Art
## All pixel art lives here as text. Each character is one pixel, looked up in PAL.
## Sprites whose name is listed in MIRROR only store their left half.

const PAL := {
	"k": "120a1e", "h": "d8433b", "s": "f2c299", "b": "4a82c9", "d": "2b4f86", "o": "7a4a2a",
	"p": "6a3299", "q": "43206a", "l": "9a5cd0", "r": "ff3b3b", "w": "f6f0dc", "m": "35081a",
	"c": "d3c49c", "g": "bdeeff", "G": "7ab4d8", "y": "ffd75e", "Y": "c98a2b", "e": "4fe08a",
	"E": "1f9c62", "t": "4b4560", "T": "2e2940", "i": "7fe3ff", "I": "3a9bd6",
	"W": "ffffff", "x": "c9ccd6", "D": "3a3c44", "n": "26272d",
}

const MIRROR := ["monster", "eyes", "ghost", "gem", "crown", "goblet", "heart", "frost", "hatch", "stairs"]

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
