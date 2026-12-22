// The same flax as the A17 sails, tensioned over fixed ribs instead of flapping.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D canvas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
    vec4 fabric=texture(canvas,UV);
    float weave=.54+1.17*min(fabric.r,.61)+.25*(fabric.a-.5);
    float ear=1.-step(.24,COLOR.a);
    float wing=1.-step(.74,COLOR.a);
    float ridge=abs(UV.y-.52+.12*sin(3.1*UV.x)+.0018*weave);
    float width=smoothstep(.025,.57,UV.x)*mix(.145,.107,UV.x);
    vec3 dye=mix(vec3(.019,.208,.222),vec3(.533,.048,.021),max(ear,wing*(1.-smoothstep(width,width+.008,ridge))));
    float band=mix(.021*smoothstep(.25,.58,UV.x),.064,ear);
    float chalk=wing*(1.-smoothstep(band,band+.004,ridge))*(.74+.23*fabric.a);
    vec2 hem=min(UV,1.-UV);
    float selvedge=smoothstep(.005,.066,min(hem.x,hem.y));
    ALBEDO=mix(dye,vec3(.91,.78,.564),chalk)*weave*mix(.51,1.,selvedge)*COLOR.rgb;
    vec3 facing=NORMAL*sign(dot(NORMAL,VIEW));
    NORMAL=normalize(facing+(.022*sin(UV.x*144.+UV.y*26.)+.032*(weave-1.))*TANGENT);
    BACKLIGHT=ALBEDO*(.12+.84*fabric.a)*selvedge;
    ROUGHNESS=.64+.21*fabric.a;
    SPECULAR=.32;
}
