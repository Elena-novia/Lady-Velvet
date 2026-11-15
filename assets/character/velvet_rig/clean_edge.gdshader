shader_type canvas_item;

void fragment() {
	// Suppress only nearly transparent pencil dust; keep the opaque white costume.
	COLOR.a *= smoothstep(0.025, 0.075, texture(TEXTURE, UV).a);
}
