extends SceneTree
const SpriteScript = preload("res://scripts/character/velvet_sprite.gd")
var failures: Array[String] = []

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures.append(description)
		push_error(description)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	AudioServer.set_bus_mute(0, true)
	var source := load("res://main.tscn").instantiate() as Node2D
	var player := source.get_node("Player") as CharacterBody2D
	source.remove_child(player)
	source.free()
	root.add_child(player)
	player.set_physics_process(false)
	var sprite := player.get_node("Visual") as AnimatedSprite2D
	check(sprite != null and sprite.get_script() == SpriteScript, "Main scene uses the approved sprite sheet")
	check(sprite.get_child_count() == 0, "No articulated body parts remain in the player")
	var sheet := load("res://assets/character/renewed/approved_animations.png") as Texture2D
	var pixels := sheet.get_image()
	var collider := player.get_node("CollisionShape2D") as CollisionShape2D
	var original_collision_size: Vector2 = collider.shape.size
	for state in ["idle", "walk", "jump", "fall", "land", "climb"]:
		check(sprite.sprite_frames.get_frame_count(state) == 8, "Eight approved frames: " + state)
		sprite.play(state)
		sprite.pause()
		var aligned := true
		for index in range(8):
			sprite.frame = index
			var texture := sprite.sprite_frames.get_frame_texture(state, index) as AtlasTexture
			var bottom := 0
			for y in range(256):
				for x in range(128):
					if pixels.get_pixelv(Vector2i(texture.region.position) + Vector2i(x, y)).a >= 0.5:
						bottom = maxi(bottom, y + 1)
			for mirrored in [false, true]:
				sprite.flip_h = mirrored
				sprite._align_frame()
				var drawn_bottom: float = sprite.position.y + (bottom - 128 + sprite.offset.y) * sprite.scale.y
				aligned = aligned and absf(drawn_bottom - 64.0) < 0.01
		check(aligned, "All frames rest on the collider bottom in both directions: " + state)
	check(collider.shape.size == original_collision_size, "Animation never changes the physical collider")
	sprite.play("climb")
	sprite.set_frame_and_progress(3, 0.4)
	sprite.pause()
	await create_timer(0.06).timeout
	check(sprite.frame == 3 and is_equal_approx(sprite.frame_progress, 0.4), "Climb hold preserves its drawing")
	player.velocity.y = -100.0
	sprite.play("climb")
	sprite._process(0.0)
	check(sprite.frame == 3 and sprite.is_playing(), "Climb resumes without resetting frame")
	sprite.play("land")
	sprite._process(0.0)
	await create_timer(0.45).timeout
	check(not sprite.is_playing() and sprite.frame == 7, "Landing completes once and holds its last drawing")
	sprite.play("walk")
	player.velocity = Vector2.ZERO
	sprite._process(0.0)
	check(is_zero_approx(sprite.speed_scale), "Blocked walking does not slide through a walk cycle")
	player.velocity.x = 320.0
	sprite._process(0.0)
	check(sprite.speed_scale > 1.0, "Walk timing follows real movement")
	player.is_dead = true
	sprite._process(0.0)
	check(not sprite.is_playing(), "Death freezes the current drawing")
	player.is_dead = false
	# Isolated collision fixture using the actual scaled stone and actual player collider.
	var stone := load("res://scenes/objects/PiedraEscalable.tscn").instantiate() as Node2D
	stone.scale = Vector2.ONE * 0.35
	root.add_child(stone)
	await physics_frame
	await physics_frame
	var half_height: float = player._get_player_half_extent(Vector2.DOWN)
	var top_limit: float = stone.get_climb_top_limit(half_height / 0.35)
	var top_world := stone.to_global(Vector2(0, -1122.0)).y
	var center_world := stone.to_global(Vector2(0, top_limit)).y
	check(center_world + half_height <= top_world - 1.9, "Feet clear the stone top before exiting climb")
	player.global_position = stone.to_global(Vector2(-650, -500))
	player.reset_physics_interpolation()
	await physics_frame
	var hit := player.move_and_collide(Vector2(500, 0))
	check(hit != null and player.global_position.x + 28.0 <= -376.5 * 0.35 + 1.0, "Wall sweep stops the full player collider")
	player.global_position = stone.to_global(Vector2(stone.get_node("LeftClimbAnchor").position.x, top_limit))
	player.reset_physics_interpolation()
	await physics_frame
	var across := player.move_and_collide(Vector2(70, 0))
	check(across == null, "Player can cross onto the top without embedding in its corner")
	var landed := player.move_and_collide(Vector2(0, 10))
	check(landed != null and landed.get_normal().dot(Vector2.UP) > 0.99, "Stone top supports the same flat-bottom collider")
	# Exercise the actual climb entry from below the lower anchor, on both sides.
	for side in ["Left", "Right"]:
		var area := stone.get_node("InteractionArea" + side) as Area2D
		var anchor := stone.get_node(side + "ClimbAnchor") as Marker2D
		var bottom_limit: float = stone.get_node("BottomAnchor").position.y - half_height / 0.35
		player.global_position = stone.to_global(Vector2(anchor.position.x, bottom_limit + 60.0))
		await physics_frame
		player._begin_climbing(area)
		var before: Vector2 = player.global_position
		player._process_climbing(1.0 / 60.0)
		check(before.distance_to(player.global_position) <= 100.0 / 60.0 + 0.01, "Climb entry never teleports: " + side)
		player._end_climbing()
	# A floor above the lower marker must allow sideways approach and detach on descent.
	var floor_body := StaticBody2D.new()
	var floor_collision := CollisionShape2D.new()
	var floor_shape := RectangleShape2D.new()
	floor_shape.size = Vector2(600, 20)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	floor_body.position = Vector2(0, -20)
	root.add_child(floor_body)
	player.global_position = Vector2(-190, -94.1)
	await physics_frame
	await physics_frame
	player._begin_climbing(stone.get_node("InteractionAreaLeft"))
	Input.action_press("climb_down")
	player._process_climbing(1.0 / 60.0)
	Input.action_release("climb_down")
	check(not player.is_climbing and player.global_position.y + 64.0 <= -30.0, "Descending onto a floor detaches without sinking")
	check(player.global_position.x > -185.0, "Floor collision preserves sideways approach")
	floor_body.queue_free()
	# A scaled bat's thin one-way platform must still support the collider from above.
	var bat := load("res://scenes/objects/BatPlatform.tscn").instantiate() as AnimatableBody2D
	bat.scale = Vector2.ONE * 0.35
	bat.position = Vector2(800, 0)
	root.add_child(bat)
	bat.set_physics_process(false)
	bat.set_process(false)
	player.global_position = Vector2(802, -140)
	player.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	var bat_hit := player.move_and_collide(Vector2(0, 90))
	check(bat_hit != null and bat_hit.get_collider() == bat, "Scaled bat platform catches a descending player")
	root.get_node("MusicManager").stop_music()
	bat.get_node("AmbienceSFX").stop()
	bat.get_node("WingSFX").stop()
	player.queue_free()
	stone.queue_free()
	bat.queue_free()
	await create_timer(0.15).timeout
	print("VALIDATION COMPLETE: ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
