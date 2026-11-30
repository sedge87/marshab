shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled;

// Dust over the geology library's rocks (assets/terrain_library), drawn as a
// material overlay so their own grey basalt textures show through: Martian
// rock is dark under a coat of iron-oxide dust that settles on upward faces,
// thins on the sides, and banks up round the foot. Fresh rockfall and ejecta
// carry less (strength). World-space noise, as shaders/ground_rock.gdshader,
// so the coat reads the same on every face.

uniform vec3 dust_colour : source_color = vec3(0.72, 0.42, 0.27);
uniform vec3 ground_colour : source_color = vec3(0.66, 0.38, 0.24);
uniform float strength = 1.0;
uniform float foot_height = 0.25;   // metres of banked dust at the foot, for a rock of 1 m

varying vec3 world_pos;
varying vec3 world_normal;
varying float base_y;
varying float rock_scale;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	base_y = MODEL_MATRIX[3].y;
	rock_scale = length(MODEL_MATRIX[1].xyz);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), u.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), u.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

void fragment() {
	float patchy = noise3(world_pos * 2.2) * 0.65 + noise3(world_pos * 7.0) * 0.35;
	// A thin film everywhere, heavier on tops, ragged at its edges.
	float cover = 0.12 + smoothstep(0.35 + 0.25 * patchy, 0.9, world_normal.y) * 0.68;
	cover *= strength;
	// Banked at the foot, from the rock's own origin (placed on the ground).
	float above = world_pos.y - base_y;
	float foot = foot_height * max(rock_scale, 0.2) * (0.7 + 0.6 * noise3(world_pos * 3.0));
	float banked = (1.0 - smoothstep(foot * 0.4, foot, above)) * 0.85;
	vec3 colour = mix(dust_colour * mix(0.88, 1.08, patchy), ground_colour, banked);
	ALBEDO = colour;
	ALPHA = clamp(max(cover, banked), 0.0, 0.92);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
