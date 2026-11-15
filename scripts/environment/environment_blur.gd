extends Node2D

@export_range(0.0, 4.0, 0.1) var background_blur: float = 2.0:
	set(value):
		background_blur = maxf(value, 0.0)
		_apply_blur($Background/BackgroundImage.material, background_blur)

@export_range(0.0, 4.0, 0.1) var middle_blur: float = 1.5:
	set(value):
		middle_blur = maxf(value, 0.0)
		for child in $AntesDelFondo.get_children():
			if child is CanvasItem:
				_apply_blur(child.material, middle_blur)

@export_range(0.0, 4.0, 0.1) var foreground_blur: float = 1.0:
	set(value):
		foreground_blur = maxf(value, 0.0)
		for child in $Delante.get_children():
			if child is CanvasItem:
				_apply_blur(child.material, foreground_blur)

func _ready() -> void:
	_apply_blur($Background/BackgroundImage.material, background_blur)
	for child in $AntesDelFondo.get_children():
		if child is CanvasItem:
			_apply_blur(child.material, middle_blur)
	for child in $Delante.get_children():
		if child is CanvasItem:
			_apply_blur(child.material, foreground_blur)

func _apply_blur(material: Material, radius: float) -> void:
	var shader_material := material as ShaderMaterial
	if shader_material != null:
		shader_material.set_shader_parameter("blur_px", radius)
