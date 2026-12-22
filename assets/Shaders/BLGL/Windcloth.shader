// Four bias-cut gores. The pockets, luff and clews stay on the spars.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D canvas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
    float loft=sin(UV.y*12.56637);
    float wind=sin(UV.x*15.-TIME*5.7+UV.y*3.)+.37*sin(UV.x*27.-TIME*8.1-UV.y*9.);
    VERTEX.x+=.034*wind*loft*loft*sin(3.14159*UV.x);
}

void fragment() {
    // Alpha is light transmission, not coverage. The hems are opaque in shadow.
    vec4 cloth=texture(canvas,UV);
    float crease=sin(74.*UV.x-19.*UV.y)+.58*sin(123.*UV.x+23.*UV.y);
    vec3 linen=mix(cloth.rgb,sqrt(cloth.rgb),.27)*vec3(.85,1.,1.)+vec3(.026,.094,.091)*cloth.r;
    float chalk=smoothstep(.056,.46,cloth.g);
    ALBEDO=mix(linen,cloth.rgb*vec3(.72,.84,1.),chalk);
    NORMAL=normalize(NORMAL+(.015*crease+.023*(cloth.a-.45))*TANGENT);
    BACKLIGHT=mix(ALBEDO,sqrt(ALBEDO),.07)*(.048+.76*cloth.a*cloth.a);
    ROUGHNESS=.69+.13*cloth.a;
    SPECULAR=.27;
}
