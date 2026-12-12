shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform float radius = 36.0;
uniform vec4 fog_color : source_color = vec4(0.69,0.73,0.69,1.0);
uniform float layer_density = 0.55;
uniform float layer_phase = 0.0;
uniform float thickness = 8.5;
varying vec2 world_xz;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise2(vec2 p) {
	vec2 i=floor(p); vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 drift = vec2(TIME*0.095,-TIME*0.051);
	float broad = noise2(world_xz*0.16 + drift + layer_phase);
	float detail = noise2(world_xz*0.60 - drift*0.65 + layer_phase*1.9);
	float n = broad*0.72 + detail*0.28;
	float dist = length(world_xz);
	float edge = smoothstep(radius-thickness+(n-0.5)*3.5,radius+0.9,dist);
	float outside = smoothstep(radius-1.0,radius+5.0,dist);
	float shade = mix(0.72,1.13,n);
	ALBEDO = fog_color.rgb*shade;
	ALPHA = clamp(edge*layer_density*mix(0.60,1.0,n)+outside*0.22,0.0,0.96);
}
