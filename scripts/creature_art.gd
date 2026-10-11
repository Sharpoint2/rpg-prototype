class_name CreatureArt
extends RefCounted

# Species -> creature texture, resolved by filename.
#
# Every wilds species shares one art directory and one naming rule:
#   res://sprites/creatures/<species id>.png
# so a spawned encounter only has to hand over its species StringName (see
# ProcGen.SPECIES and EncounterTrigger.enemy_data) and the view resolves the art.
# An empty or unknown species falls back to the baseline Meadow Slime instead of
# rendering nothing, which is what the hand-placed encounters rely on.

const DIR: String = "res://sprites/creatures/"
const DEFAULT_SPECIES: StringName = &"meadow_slime"

## species id -> Texture2D (null only when even the fallback file is missing).
static var _textures: Dictionary = {}
## texture instance id -> visible-content Rect2, measured once per texture.
static var _content_rects: Dictionary = {}

static func texture_for(species: StringName) -> Texture2D:
	var id: StringName = species if species != &"" else DEFAULT_SPECIES
	if _textures.has(id):
		return _textures[id] as Texture2D
	var tex: Texture2D = _load(String(id))
	_textures[id] = tex
	return tex

static func _load(id: String) -> Texture2D:
	var path: String = DIR + id + ".png"
	if not ResourceLoader.exists(path):
		push_warning("CreatureArt: no art for species '%s'; using %s" % [id, DEFAULT_SPECIES])
		path = DIR + String(DEFAULT_SPECIES) + ".png"
		if not ResourceLoader.exists(path):
			return null
	return load(path) as Texture2D

## Tight bounds of the visible (non-transparent) pixels, so a sprite can be
## scaled and centred on the creature itself instead of on transparent padding.
static func content_rect(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2()
	var key: int = tex.get_instance_id()
	if _content_rects.has(key):
		return _content_rects[key]
	var rect: Rect2 = _measure(tex)
	_content_rects[key] = rect
	return rect

static func _measure(tex: Texture2D) -> Rect2:
	var img: Image = tex.get_image()
	if img == null:
		return Rect2(Vector2.ZERO, Vector2(tex.get_width(), tex.get_height()))
	if img.is_compressed():
		img = img.duplicate() as Image
		img.decompress()
	var w: int = img.get_width()
	var h: int = img.get_height()
	# Every 4th pixel: still finds the silhouette to within a few source pixels
	# (a fraction of a screen pixel once scaled) and keeps the one-off first-sight
	# cost low. The result is cached per texture, so this runs once per species.
	const STEP: int = 4
	var min_x: int = w
	var min_y: int = h
	var max_x: int = -1
	var max_y: int = -1
	var y: int = 0
	while y < h:
		var x: int = 0
		while x < w:
			if img.get_pixel(x, y).a > 0.06:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
			x += STEP
		y += STEP
	if max_x < 0:
		return Rect2(Vector2.ZERO, Vector2(w, h))
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x + 1, max_y - min_y + 1))
