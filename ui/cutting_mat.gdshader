shader_type canvas_item;

uniform vec4 mat_color : source_color = vec4(0.08235, 0.09020, 0.10196, 1.0); // #15171A
uniform vec4 minor_grid_color : source_color = vec4(0.145, 0.165, 0.195, 0.55);
uniform vec4 major_grid_color : source_color = vec4(0.240, 0.270, 0.320, 0.72);
uniform float minor_step = 24.0;
uniform float major_step = 120.0;
uniform float grain_strength = 0.018;
uniform float vignette_strength = 0.42;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 px = FRAGCOORD.xy;

	// 24px minor grid & 120px major grid
	vec2 minor_mod = mod(px, minor_step);
	float minor_line = step(minor_mod.x, 1.0) + step(minor_mod.y, 1.0);
	minor_line = clamp(minor_line, 0.0, 1.0);

	vec2 major_mod = mod(px, major_step);
	float major_line = step(major_mod.x, 1.5) + step(major_mod.y, 1.5);
	major_line = clamp(major_line, 0.0, 1.0);

	vec3 col = mat_color.rgb;
	col = mix(col, minor_grid_color.rgb, minor_line * minor_grid_color.a);
	col = mix(col, major_grid_color.rgb, major_line * major_grid_color.a);

	// Subtle procedural cutting-mat grain
	float grain = (hash12(floor(px)) - 0.5) * grain_strength;
	col += vec3(grain);

	// Soft vignette
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 1.41421356;
	float vig = smoothstep(0.35, 1.15, dist) * vignette_strength;
	col *= (1.0 - vig);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
