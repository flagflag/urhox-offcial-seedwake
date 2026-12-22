// Two-sided cutouts share the opaque skin's instance layout and eyelid arc.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
#include "PetalHair.shaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic;
uniform float lash = 0.;
instance uniform float shutter = 0.;
instance uniform vec2 billow = vec2(0.);
instance uniform vec2 sky_state = vec2(0.);
instance uniform vec4 thread_glow = vec4(0.);

void vertex() {
    float lid=lash*COLOR.g*shutter;
    // Only the distal half of the upper fan folds over the lower lashes.
    float tip=lash*(1.-smoothstep(.016,.215,UV.y));
    VERTEX.y-=.0115*lid+tip*(.0011+.0078*shutter);
    VERTEX.z+=.005*lid*(1.-shutter);
}

void fragment() {
    vec4 base=texture(pigment,UV);
    vec4 detail=texture(detail_tex,UV);
    ALPHA=base.a;
    // Preserve the lash silhouette. Filter the separate, much finer hair cards
    // by their 2048 x 1024 footprint in colour, depth, velocity and shadow.
    vec2 span=fwidth(UV);
    float farMix=smoothstep(3.,19.,length(span*vec2(2048.,1024.)));
    float tip=smoothstep(.62,.98,UV.y);
    float cutoff=mix(.47+.055*tip,.32,farMix);
    ALPHA_SCISSOR_THRESHOLD=mix(cutoff,.56-.13*smoothstep(.002,.023,span.x),lash);
    ALBEDO=base.rgb+lash*vec3(.022,.01,.006);
    SPECULAR=.14;
    ROUGHNESS=.64;
    if (lash<.5) {
        vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
        vec2 xy=detail.rg*2.-1.;
        float value=clamp(3.4*sqrt(base.r)+.31*xy.x,.12,1.);
        value=mix(value,.58,.50*farMix);
        float root=smoothstep(.015,.43,UV.y);
        float density=smoothstep(.26,.97,base.a);
        float cover=(.76+.24*root)*(.84+.16*density);
        // The long UV axis is the comb. Round the card across that axis and
        // preserve the strand slope when the camera sees the reverse side.
        vec3 strand=normalize(BINORMAL);
        float through=smoothstep(.16,.93,-dot(eye,MAIN_LIGHT_DIRECTION));
        NORMAL=lock_normal(NORMAL,strand,eye,.25-.17*through);
        NORMAL_MAP=vec3(detail.rg,.5+.5*sqrt(max(0.,1.-dot(xy,xy))));
        NORMAL_MAP_DEPTH=.45-.26*farMix;
        ALBEDO=base.rgb*cover*vec3(.92,.96,1.);
        SPECULAR=(.143+.075*value)*cover;
        ROUGHNESS=clamp(.494+.34*(detail.b-.47)+.071*(1.-cover)+.069*farMix,.41,.68);
        vec3 glint=lock_light(NORMAL,strand,eye,MAIN_LIGHT_DIRECTION,MAIN_LIGHT_COLOR,value,farMix);
        EMISSION=glint*(.91-.21*sky_state.x)*cover+ALBEDO*(.185+.18*through);
        BACKLIGHT=vec3(.061,.037,.021)*(.47+.58*value)*through*(1.+.51*tip);
    } else {
        EMISSION=vec3(.018,.009,.005)*(1.-.8*sky_state.y);
    }
}
