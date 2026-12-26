shader_type canvas_item;
// Gentle tube curvature, scanlines and a shadow mask. Works in the Compatibility renderer.

uniform sampler2D screen : hint_screen_texture, filter_nearest;

void fragment() {
	vec2 uv = SCREEN_UV * 2.0 - 1.0;
	uv *= 1.0 + vec2(uv.y * uv.y, uv.x * uv.x) * 0.022;
	vec2 at = uv * 0.5 + 0.5;
	if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec2 px = SCREEN_PIXEL_SIZE;
		vec3 c = texture(screen, at).rgb;
		c = mix(c, (texture(screen, at + vec2(px.x, 0.0)).rgb + texture(screen, at - vec2(px.x, 0.0)).rgb) * 0.5, 0.18);
		c *= 0.82 + 0.22 * abs(sin(at.y * 224.0 * 3.14159));
		c *= 1.08 - 0.12 * dot(uv * 0.6, uv * 0.6);
		COLOR = vec4(c, 1.0);
	}
}
