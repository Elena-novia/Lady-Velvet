extends Node2D
## Continuous cutout animation. The controller owns movement; this rig only draws it.
## One articulated visible arm, with a deformable skirt and fixed anatomical pivots.

signal frame_changed

const ATLAS: Texture2D = preload("res://assets/character/velvet_rig/parts.png")
const CLEAN_EDGE: Shader = preload("res://assets/character/velvet_rig/clean_edge.gdshader")
# Stable bounds measured once from the source art, never recentered per pose.
const REGIONS: Array[Rect2] = [
	Rect2(55, 30, 445, 423), Rect2(650, 100, 233, 354),
	Rect2(1060, 33, 426, 463), Rect2(178, 572, 163, 392),
	Rect2(711, 550, 99, 448), Rect2(1175, 653, 214, 259),
]
const CLOTH_COLUMNS := 6
const CLOTH_ROWS := 12
const STRIDE_DISTANCE := 212.0
const UPPER_ARM_LENGTH := 19.0
const FOREARM_LENGTH := 23.0

var animation: StringName = &"idle"
var frame: int = 0
var flip_h: bool = false
var _playing := true
var _phase := 0.0
var _breath := 0.0
var _land_age := 1.0
var _walk_weight := 0.0
var _climb_weight := 0.0
var _air_weight := 0.0
var _rise := 0.0
var _facing := Node2D.new()
var _body := Node2D.new()
var _head := Node2D.new()
var _hair := Polygon2D.new()
var _shoulder := Node2D.new()
var _elbow := Node2D.new()
var _boots: Array[Node2D] = []
var _skirt := Polygon2D.new()
var _cloth_previous := PackedVector2Array()
var _cloth_current := PackedVector2Array()
var _hair_previous := PackedVector2Array()
var _hair_current := PackedVector2Array()
var _edge_material: ShaderMaterial
var _actor: CharacterBody2D


func _ready() -> void:
	_actor = get_parent() as CharacterBody2D
	process_physics_priority = 10
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_edge_material = ShaderMaterial.new()
	_edge_material.shader = CLEAN_EDGE
	add_child(_facing)
	_facing.name = "Facing"
	for index in range(2):
		var boot := Node2D.new()
		_facing.add_child(boot)
		boot.name = "Boot%d" % index
		_add_part(boot, 5, Vector2(12, 15), Vector2(0.38, 1.0))
		if index == 0:
			boot.modulate = Color(0.72, 0.72, 0.76)
		_boots.append(boot)
	_facing.add_child(_body)
	_body.name = "Body"
	_build_skirt()
	_add_part(_body, 1, Vector2(24, 37), Vector2(0.5, 1.0))
	_body.add_child(_head)
	_head.position = Vector2(2, -32)
	_build_head()
	_body.add_child(_shoulder)
	_shoulder.position = Vector2(-7, -27)
	_add_part(_shoulder, 3, Vector2(11, 24), Vector2(0.60, 0.12))
	_shoulder.add_child(_elbow)
	_elbow.position = Vector2(0, UPPER_ARM_LENGTH)
	_add_part(_elbow, 4, Vector2(7.8, 28), Vector2(0.5, 0.10))
	_pose(0.0)
	_cloth_previous = _cloth_current.duplicate()
	_skirt.polygon = _cloth_current
	_hair.polygon = _hair_current
	reset_physics_interpolation()


func _add_part(parent: Node2D, part: int, size: Vector2, pivot: Vector2) -> Sprite2D:
	var texture := AtlasTexture.new()
	texture.atlas = ATLAS
	texture.region = REGIONS[part]
	texture.filter_clip = true
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = size / REGIONS[part].size
	sprite.position = -size * pivot
	sprite.material = _edge_material
	parent.add_child(sprite)
	return sprite


func _build_skirt() -> void:
	_body.add_child(_skirt)
	_skirt.texture = ATLAS
	_skirt.material = _edge_material
	var uv := PackedVector2Array()
	var triangles: Array[PackedInt32Array] = []
	for row in range(CLOTH_ROWS + 1):
		for column in range(CLOTH_COLUMNS + 1):
			var fraction := Vector2(float(column) / CLOTH_COLUMNS, float(row) / CLOTH_ROWS)
			uv.append(REGIONS[2].position + fraction * REGIONS[2].size)
	for row in range(CLOTH_ROWS):
		for column in range(CLOTH_COLUMNS):
			var i := row * (CLOTH_COLUMNS + 1) + column
			var next := i + CLOTH_COLUMNS + 1
			triangles.append(PackedInt32Array([i, i + 1, next + 1]))
			triangles.append(PackedInt32Array([i, next + 1, next]))
	_skirt.uv = uv
	_skirt.polygons = triangles


func _build_head() -> void:
	_head.add_child(_hair)
	_hair.texture = ATLAS
	_hair.material = _edge_material
	var uv := PackedVector2Array()
	var triangles: Array[PackedInt32Array] = []
	for row in range(9):
		for column in range(11):
			uv.append(REGIONS[0].position + Vector2(column / 10.0, row / 8.0) * REGIONS[0].size)
	for row in range(8):
		for column in range(10):
			var i := row * 11 + column
			triangles.append(PackedInt32Array([i, i + 1, i + 12]))
			triangles.append(PackedInt32Array([i, i + 12, i + 11]))
	_hair.uv = uv
	_hair.polygons = triangles


func play(next_animation: StringName) -> void:
	if next_animation == &"land" and animation != &"land":
		_land_age = 0.0
	animation = next_animation
	_playing = true
	# Preserve phase across transitions and pauses: no cycle restart or pose pop.


func pause() -> void:
	_playing = false


func is_playing() -> bool:
	return _playing and (animation != &"land" or _land_age < 0.25)


func _physics_process(delta: float) -> void:
	if _actor != null and _actor.get("is_dead") == true:
		return
	_pose(delta)


func _process(_delta: float) -> void:
	if _cloth_current.is_empty():
		return
	var fraction := Engine.get_physics_interpolation_fraction()
	if not ProjectSettings.get_setting("physics/common/physics_interpolation", false):
		fraction = 1.0
	_skirt.polygon = _interpolate_mesh(_cloth_previous, _cloth_current, fraction)
	_hair.polygon = _interpolate_mesh(_hair_previous, _hair_current, fraction)


func _interpolate_mesh(previous: PackedVector2Array, current: PackedVector2Array, fraction: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	points.resize(current.size())
	for index in range(points.size()):
		points[index] = previous[index].lerp(current[index], fraction)
	return points


func _pose(delta: float) -> void:
	var motion := _actor.velocity if _actor != null else Vector2.ZERO
	var walking := animation == &"walk"
	var climbing := animation == &"climb"
	var airborne := animation == &"jump" or animation == &"fall"
	var blend := 1.0 - exp(-18.0 * delta)
	_walk_weight = lerpf(_walk_weight, 1.0 if walking else 0.0, blend)
	_climb_weight = lerpf(_climb_weight, 1.0 if climbing else 0.0, blend)
	_air_weight = lerpf(_air_weight, 1.0 if airborne else 0.0, blend)
	_rise = lerpf(_rise, clampf(-motion.y / 600.0, -1.0, 1.0), blend)
	_breath = fposmod(_breath + delta * TAU / 3.5, TAU)
	_land_age += delta
	var old_phase := _phase
	if _playing:
		if walking:
			_phase += absf(motion.x) / STRIDE_DISTANCE * delta * TAU
		elif climbing:
			_phase += absf(motion.y) / 112.0 * delta * TAU
	# Virtual contact frames keep the existing footstep triggers in sync.
	if walking and _phase > old_phase:
		var first := int(floor(old_phase / TAU * 8.0)) + 1
		var last := int(floor(_phase / TAU * 8.0))
		for contact in range(first, last + 1):
			frame = contact % 8
			frame_changed.emit()
	_phase = fposmod(_phase, TAU)
	var wave := sin(_phase)
	var stride := sin(_phase * 2.0)
	var landing := sin(clampf(_land_age / 0.25, 0.0, 1.0) * PI) * exp(-_land_age * 6.0)
	var bob := -1.1 * (1.0 - cos(_phase * 2.0)) * _walk_weight
	bob += sin(_breath) * 0.45 * (1.0 - _walk_weight) * (1.0 - _climb_weight)
	bob += landing * 4.0
	var facing_sign := -1.0 if flip_h else 1.0
	var changed_direction := _facing.scale.x != facing_sign
	_facing.scale.x = facing_sign
	_body.position = Vector2(_climb_weight * 3.0, bob)
	_body.rotation = _walk_weight * (0.035 + stride * 0.009) + _air_weight * _rise * 0.045
	_head.rotation = -_body.rotation * 0.65 + sin(_breath - 0.3) * 0.013
	_head.position.y = -32.0 + _air_weight * 0.5
	# Solve shoulder/elbow/hand as one chain. The jacket never contains a spare arm.
	var hand := Vector2(-8.0 - wave * 10.0 * _walk_weight, 11.5 - absf(wave) * 2.0 * _walk_weight)
	hand = hand.lerp(Vector2(8.0, 3.0 + _rise * 5.0), _air_weight)
	var climb_hand := Vector2(26.0 + sin(_phase) * 1.0, -47.0 + cos(_phase) * 9.0)
	hand = hand.lerp(climb_hand, _climb_weight)
	_pose_arm(hand)
	for index in range(2):
		var leg_phase := _phase + PI * index - PI * 0.25
		var swing := sin(leg_phase)
		var lift := maxf(0.0, cos(leg_phase)) * 4.0
		_boots[index].position = Vector2(swing * 12.0 * _walk_weight, 64.0 - lift * _walk_weight)
		_boots[index].position += Vector2(5.0, -6.0 - index * 2.0) * _air_weight
		_boots[index].position += Vector2(13.0, -9.0 + sin(_phase + PI * index) * 9.0) * _climb_weight
		_boots[index].rotation = swing * 0.12 * _walk_weight - 0.15 * _air_weight
	_update_cloth(bob, wave, stride)
	_update_hair(wave)
	if changed_direction:
		# Mirroring is discrete; interpolating +1 to -1 would squash the whole figure.
		_facing.reset_physics_interpolation()


func _pose_arm(hand: Vector2) -> void:
	var offset := hand - _shoulder.position
	var distance := clampf(offset.length(), 1.0, UPPER_ARM_LENGTH + FOREARM_LENGTH - 0.1)
	var shoulder_angle := offset.angle() + acos(clampf(
		(UPPER_ARM_LENGTH * UPPER_ARM_LENGTH + distance * distance - FOREARM_LENGTH * FOREARM_LENGTH)
		/ (2.0 * UPPER_ARM_LENGTH * distance), -1.0, 1.0))
	var elbow_position := _shoulder.position + Vector2.from_angle(shoulder_angle) * UPPER_ARM_LENGTH
	_shoulder.rotation = shoulder_angle - PI * 0.5
	_elbow.rotation = (hand - elbow_position).angle() - shoulder_angle


func _update_cloth(bob: float, wave: float, stride: float) -> void:
	_cloth_previous = _cloth_current.duplicate()
	_cloth_current.clear()
	for row in range(CLOTH_ROWS + 1):
		var v := float(row) / CLOTH_ROWS
		var drape := v * v
		for column in range(CLOTH_COLUMNS + 1):
			var u := float(column) / CLOTH_COLUMNS
			var x := (u - 0.5) * 53.0
			var y := -2.0 + v * 64.0
			# The hem stays above the sole; upper-body breathing never moves the feet.
			y -= bob * drape
			x += drape * (-2.0 * _walk_weight + wave * 2.4 * _walk_weight)
			x += drape * (-4.0 * _air_weight + sin(_breath * 2.0 + v * 2.0) * _air_weight)
			x += drape * (-3.0 + wave * 1.5) * _climb_weight
			x += sin(v * PI) * (wave * 1.6 + (u - 0.5) * stride * 2.4) * _walk_weight
			y -= drape * (sin(u * PI) * (1.5 + stride) * _walk_weight + _air_weight * 3.0)
			_cloth_current.append(Vector2(x, y))
	if _cloth_previous.size() != _cloth_current.size():
		_cloth_previous = _cloth_current.duplicate()


func _update_hair(wave: float) -> void:
	_hair_previous = _hair_current.duplicate()
	_hair_current.clear()
	for row in range(9):
		for column in range(11):
			var u := column / 10.0
			var v := row / 8.0
			var point := (Vector2(u, v) - Vector2(0.62, 0.96)) * Vector2(48, 45)
			# Mask and neck stay rigid; only the swept-back hair tips follow through.
			var tip := (1.0 - smoothstep(0.15, 0.62, u)) * (1.0 - smoothstep(0.60, 0.95, v))
			point.x -= tip * (_walk_weight * 0.7 + _air_weight * 1.2)
			point.y += tip * (sin(_breath - v) * 0.35 + wave * _walk_weight * 0.9 + _rise * _air_weight * 1.5)
			_hair_current.append(point)
	if _hair_previous.size() != _hair_current.size():
		_hair_previous = _hair_current.duplicate()
