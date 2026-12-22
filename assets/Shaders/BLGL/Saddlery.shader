// Salt-worn harness. Put the wear and fibre in rest UVs so both follow the stirrups.
shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;

void fragment() {
    vec3 patina=texture(grain,UV*4.2).rgb;
    vec3 pores=texture(grain,UV*vec2(23.,17.)).rgb;
    float rub=smoothstep(.23,.78,patina.g+.16*pores.b-.10*pores.g);
    float scuff=smoothstep(.17,.53,patina.b);
    vec3 hide=mix(vec3(.182,.064,.028),vec3(.419,.173,.074),rub);
    ALBEDO=mix(hide,vec3(.46,.239,.104),.73*scuff)*COLOR.rgb*(.68+.56*pores.g);
    NORMAL_MAP=mix(vec3(.5,.5,1.),texture(relief,UV*12.).rgb,.54);
    ROUGHNESS=clamp(.36-.11*rub+.15*pores.g+.27*scuff,.28,.82);
    AO=patina.r;
    SPECULAR=.33;
}
