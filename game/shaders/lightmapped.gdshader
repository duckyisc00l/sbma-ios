// Unreal's baked lighting (UE4 high-quality lightmaps) on the rebuilt level, decoded the way UE4's
// LightmapCommon.ush does it: the top half of the lightmap texture holds colour + log luminance, the bottom half
// the directional (SH) part; per-mesh scale/add vectors and the UV scale/bias come from the map's BuiltData.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform bool use_tex = false;
uniform sampler2D lightmap_tex : filter_linear, repeat_disable;
uniform float lm_gain = 1.0;
uniform vec4 lm_sb = vec4(1.0, 1.0, 0.0, 0.0);   // coordinate scale (xy) and bias (zw)
uniform vec4 lm_s0 = vec4(1.0);
uniform vec4 lm_a0 = vec4(0.0);
uniform vec4 lm_s1 = vec4(1.0);
uniform vec4 lm_a1 = vec4(0.0);

void fragment() {
	vec3 base = albedo_color.rgb;
	if (use_tex) base *= texture(albedo_tex, UV).rgb;
	vec2 c = UV2 * lm_sb.xy + lm_sb.zw;
	vec4 l0 = texture(lightmap_tex, vec2(c.x, c.y * 0.5));
	vec4 l1 = texture(lightmap_tex, vec2(c.x, c.y * 0.5 + 0.5));
	float logl = l0.a + l1.a * (1.0 / 255.0) - (0.5 / 255.0);
	logl = logl * lm_s0.w + lm_a0.w;
	vec3 uvw = l0.rgb * l0.rgb * lm_s0.rgb + lm_a0.rgb;
	float lum = exp2(logl) - 0.01858136;
	vec4 sh = l1 * lm_s1 + lm_a1;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dirn = max(0.0, dot(sh, vec4(n.z, n.y, n.x, 1.0)));   // Unreal's world normal .yzx (our Y and Z are swapped)
	vec3 baked = max(vec3(0.0), uvw * lum * dirn) * lm_gain;
	ALBEDO = base;
	EMISSION = base * baked;
}
