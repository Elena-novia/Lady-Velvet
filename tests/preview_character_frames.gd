extends SceneTree
## Static render of the real game's sprites and collision bounds, not gameplay.

func _initialize() -> void:
	call_deferred("render_preview")

func render_preview() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1280, 1080)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 1080)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var background := ColorRect.new()
	background.size = Vector2(1280, 1080)
	background.color = Color("606975")
	viewport.add_child(background)
	var source := load("res://main.tscn").instantiate() as Node2D
	var template := source.get_node("Player/Visual") as AnimatedSprite2D
	var states := ["idle", "walk", "jump", "fall", "land", "climb"]
	for row in range(6):
		for column in range(8):
			var actor := CharacterBody2D.new()
			actor.position = Vector2(column * 160 + 80, row * 180 + 96)
			viewport.add_child(actor)
			var sprite := template.duplicate() as AnimatedSprite2D
			actor.add_child(sprite)
			sprite.animation = states[row]
			sprite.frame = column
			sprite.pause()
			sprite.set_process(false)
			sprite._align_frame()
			var outline := Line2D.new()
			outline.points = PackedVector2Array([Vector2(-28, -64), Vector2(28, -64), Vector2(28, 64), Vector2(-28, 64), Vector2(-28, -64)])
			outline.default_color = Color(0.4, 0.95, 0.9, 0.5)
			outline.width = 1.0
			actor.add_child(outline)
			var ground := Line2D.new()
			ground.points = PackedVector2Array([Vector2(-68, 64), Vector2(68, 64)])
			ground.width = 1.0
			ground.default_color = Color.WHITE
			actor.add_child(ground)
			var label := Label.new()
			label.text = "%s / %d" % [states[row], column + 1]
			label.position = Vector2(-64, -94)
			label.add_theme_font_size_override("font_size", 13)
			actor.add_child(label)
	source.free()
	await process_frame
	await RenderingServer.frame_post_draw
	var error := viewport.get_texture().get_image().save_png("res://.godot/verification/character_frames.png")
	root.get_node("MusicManager").stop_music()
	viewport.queue_free()
	await process_frame
	quit(error)
