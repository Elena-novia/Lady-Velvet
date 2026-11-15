@tool
extends SceneTree
## Rebuild resources from the approved sheet, without modifying its pixels.

const SOURCE := "res://assets/character/renewed/approved_animations.png"
const NAMES := ["idle", "walk", "jump", "fall", "land", "climb"]
const RATES := [5.0, 12.0, 12.0, 12.0, 24.0, 8.0]

func _initialize() -> void:
	var atlas := load(SOURCE) as Texture2D
	var image := atlas.get_image()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in range(6):
		frames.add_animation(NAMES[row])
		frames.set_animation_speed(NAMES[row], RATES[row])
		frames.set_animation_loop(NAMES[row], row in [0, 1, 5])
		for column in range(8):
			var origin := Vector2i(column * 128, row * 256)
			var bottom := 0
			for y in range(256):
				for x in range(128):
					if image.get_pixelv(origin + Vector2i(x, y)).a >= 0.5:
						bottom = maxi(bottom, y)
			var left := 128
			var right := 0
			for y in range(bottom - 8, bottom + 1):
				for x in range(128):
					if image.get_pixelv(origin + Vector2i(x, y)).a >= 0.5:
						left = mini(left, x)
						right = maxi(right, x)
			var frame := AtlasTexture.new()
			frame.atlas = atlas
			frame.region = Rect2(Vector2(origin), Vector2(128, 256))
			frame.filter_clip = true
			# Anchor the hem rather than the cell: source poses contain vertical drift.
			frame.set_meta("foot_anchor", Vector2((left + right + 1) * 0.5, bottom + 1))
			frames.add_frame(NAMES[row], frame)
	var error := ResourceSaver.save(frames, "res://assets/character/renewed/character_frames.tres")
	root.get_node("MusicManager").stop_music()
	quit(error)
