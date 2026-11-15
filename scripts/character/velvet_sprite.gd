extends AnimatedSprite2D
## The approved drawings, played as frames. No articulated or generated poses.

const STRIDE_DISTANCE := 212.0
var _foot_offset := 0.0

@onready var _actor := get_parent() as CharacterBody2D

func _ready() -> void:
	# Keep the Visual origin at the body center for the existing death effect.
	_foot_offset = 64.0 / scale.y
	frame_changed.connect(_align_frame)
	animation_changed.connect(_align_frame)
	_align_frame()

func _process(_delta: float) -> void:
	# Flip changes can happen without a frame change, including a paused climb.
	_align_frame()
	if _actor == null:
		return
	if _actor.get("is_dead") == true:
		pause()
		return
	if animation == &"walk":
		# Two contacts per 212 pixels, matching the portal's two-step sequence.
		speed_scale = absf(_actor.velocity.x) * 8.0 / (STRIDE_DISTANCE * 12.0)
	elif animation == &"climb":
		speed_scale = absf(_actor.velocity.y) / 100.0
	else:
		speed_scale = 1.0

func _align_frame() -> void:
	if sprite_frames == null or not sprite_frames.has_animation(animation):
		return
	var texture := sprite_frames.get_frame_texture(animation, frame)
	if texture == null:
		return
	var anchor: Vector2 = texture.get_meta("foot_anchor", Vector2(64, 228))
	offset = Vector2(64, 128 + _foot_offset) - anchor
	if flip_h:
		offset.x = -offset.x
