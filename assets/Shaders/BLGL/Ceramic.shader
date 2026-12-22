// Tideforge WearThrough, in the baked UVs so the chips travel with each hinge.
shader_type spatial;
render_mode shading_model_clearcoat, cull_back;
uniform sampler2D glaze : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 slip=vec3(1.);
uniform float brass=0.;
// Only Packet hull instances set a non-zero scale. xy are the measured water slopes.
uniform vec4 packet_plane=vec4(0.);
uniform float packet_speed=0.;
void fragment() {
    vec2 st=UV*mix(3.32,5.2,brass)+vec2(.113,.271);
    vec3 base=texture(glaze,st).rgb;
    vec3 orm=texture(finish,st).rgb;
    vec3 detail=texture(relief,st).rgb;
    float chip=smoothstep(.068,.38,orm.b)*(1.-brass);
    float grit=texture(finish,st*vec2(3.47,19.53)).g;
    // Bare edges share a warm undercoat even where the two paint colours meet.
    float shade=max(COLOR.r,max(COLOR.g,COLOR.b));
    vec3 shell=mix(base*slip*COLOR.rgb,base*vec3(.93,.62,.34)*shade,chip);
    float tarnish=smoothstep(.51,.83,orm.g+.23*(grit-.5));
    vec3 gold=mix(base,vec3(1.,.565,.178),.56+.25*orm.b-.34*tarnish)*COLOR.rgb;
    ALBEDO=mix(shell,gold,brass);
    NORMAL_MAP=mix(vec3(.5,.5,1.),detail,.72);
    ROUGHNESS=clamp(.64*orm.g+.17*grit+.083*chip,.195,.754);
    METALLIC=mix(.035+.73*chip,.37+.46*orm.b,brass);
    CLEARCOAT=mix(.91-.72*chip,.36,brass);
    CLEARCOAT_ROUGHNESS=.087+.129*orm.g+.21*chip;
    SPECULAR=.51;
    if(packet_plane.w>0.) {
        float level=dot(packet_plane.xy,VERTEX.xz)+packet_plane.z;
        float height=(VERTEX.y-level)/packet_plane.w+.136*(grit-.5);
        float wet=1.-smoothstep(.12,.56+.23*packet_speed,height);
        float fresnel=1.-abs(dot(normalize(CAMERA_POSITION_WORLD-VERTEX),NORMAL));
        ALBEDO=ALBEDO*(1.-.29*wet)+vec3(.006,.037,.041)*wet*(.33+fresnel);
        // A low, broken band of water bounce below the hard paint stripe.
        float glint=sin(dot(VERTEX.xz,vec2(3.3,4.6))+.74*TIME+6.*height+grit*2.);
        float film=wet*(.48+.52*fresnel)*(.63+.37*glint);
        EMISSION=vec3(.009,.068,.071)*film*clamp(MAIN_LIGHT_COLOR.g*.2,.08,1.);
        ROUGHNESS=mix(ROUGHNESS,.127+.08*grit,wet);
        CLEARCOAT=mix(CLEARCOAT,1.,wet);
        CLEARCOAT_ROUGHNESS=mix(CLEARCOAT_ROUGHNESS,.057+.044*grit,wet);
    }
    AO=orm.r;
}
