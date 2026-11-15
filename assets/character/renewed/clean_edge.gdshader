shader_type canvas_item;

void fragment() {
	// Ignore faint pencil dust in transparent margins; preserve opaque costume.
	COLOR.a *= smoothstep(0.025, 0.075, texture(TEXTURE, UV).a);
}
