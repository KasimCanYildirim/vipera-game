shader_type canvas_item;

uniform float intensity : hint_range(0.0, 2.0) = 0.45;
uniform float softness : hint_range(0.05, 1.0) = 0.45;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv);
	float vig = smoothstep(softness, softness - 0.35, dist);
	float alpha = (1.0 - vig) * intensity;
	COLOR = vec4(vignette_color.rgb, clamp(alpha, 0.0, 0.92));
}