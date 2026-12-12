shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float radius = 36.0;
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
	float n = noise2(world_xz*0.45 + vec2(TIME*0.13,-TIME*0.07));
	float dist = length(world_xz);
	float inner = smoothstep(radius-8.0+n*2.3,radius+0.7,dist);
	ALBEDO = mix(vec3(0.50,0.57,0.56),vec3(0.79,0.83,0.79),n);
	ALPHA = inner * (0.38 + 0.30*n);
}
