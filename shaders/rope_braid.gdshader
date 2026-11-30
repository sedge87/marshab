shader_type spatial;
render_mode cull_back, diffuse_lambert;

// A climbing rope's woven sheath (docs/pit-prototype.md §13): two crossing
// helices of strands, with a darker tracer twisting along it.
// UV.x is metres along the rope, UV.y goes once round it.
uniform vec3 base : source_color = vec3(.91, .54, .27);
uniform vec3 tracer : source_color = vec3(.22, .13, .09);

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float a = sin((v * 12.0 + u * 160.0) * PI);
	float b = sin((v * 12.0 - u * 160.0) * PI);
	float weave = .5 + .5 * max(a, b);                 // the strands' crowns catch the light
	float line = step(.82, fract(v + u * 2.2));         // the tracer, a slow twist
	float fleck = step(.9, fract(v * 6.0 + u * 23.0)) * step(.5, fract(u * 41.0));
	vec3 col = base * (.68 + .32 * weave);
	col = mix(col, tracer, max(line * .85, fleck * .5));
	ALBEDO = col;
	ROUGHNESS = .86 - .1 * weave;
	SPECULAR = .25;
}
