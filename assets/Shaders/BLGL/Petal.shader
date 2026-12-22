// Opaque suit, face and lamps. RGB + occlusion; tangent XY + roughness + metal.
shader_type spatial;
render_mode shading_model_clearcoat, cull_back;
#include "PetalHair.shaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic;
uniform float portrait = 0.;
uniform float iris = 0.;
uniform float gear = 0.;
uniform float inlay = 0.;
uniform float braid = 0.;
instance uniform float shutter = 0.;
instance uniform vec2 billow = vec2(0.);
instance uniform vec2 sky_state = vec2(0.);
instance uniform vec4 thread_glow = vec4(0.);
varying vec3 rest;

void vertex() {
    rest=VERTEX;
    float lid=portrait*COLOR.g*shutter;
    VERTEX.y-=.0108*lid;
    VERTEX.z+=.005*lid*(1.-shutter)-.004*iris*smoothstep(.35,1.,shutter);
    // The embroidery, lining and piping follow the same seam as the sail.
    float loose=gear*COLOR.g+inlay*UV.y;
    float wave=sin(11.*(1.166-VERTEX.y)-billow.x+13.*VERTEX.x);
    VERTEX.z-=max(1.166-VERTEX.y,0.)*loose*(.009+.039*billow.y)*wave;
}

// The current face uses one continuous face island. The ears and the neck are separate.
float face_zone(vec2 p,vec2 center,vec2 radius) {
    vec2 d=(p-center)/radius;
    return 1.-smoothstep(.12,1.,dot(d,d));
}

void fragment() {
    vec4 base=texture(pigment,UV);
    vec4 detail=texture(detail_tex,UV);
    if (inlay>.5) {
        base=vec4(pow(COLOR.rgb,vec3(2.2)),1.);
        detail=vec4(.5,.5,COLOR.a,UV.x);
    }
    if (iris>.5) detail=vec4(.5,.5,.263,0.);
    vec2 xy=detail.rg*2.-1.;
    NORMAL_MAP=vec3(detail.rg,.5+.5*sqrt(max(0.,1.-dot(xy,xy))));
    NORMAL_MAP_DEPTH=.82;
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float rim=1.-clamp(dot(eye,NORMAL),0.,1.);
    float sun=dot(NORMAL,MAIN_LIGHT_DIRECTION);
    float back=smoothstep(-.1,.82,-dot(eye,MAIN_LIGHT_DIRECTION));
    float lamp=gear*COLOR.b;
    float hair=max(braid,(1.-inlay)*COLOR.r);
    float throat=(1.-smoothstep(1.416,1.49,rest.y))*portrait;
    ALBEDO=base.rgb;
    AO=mix(.45,1.,base.a)*(1.-.42*throat);
    METALLIC=detail.a;
    ROUGHNESS=clamp(detail.b,.15,.9);
    SPECULAR=.31;
    CLEARCOAT=.16*METALLIC+.39*iris+.4*lamp;
    CLEARCOAT_ROUGHNESS=.118;
    float guard=0.;
    float tissue=0.;
    float moist=0.;
    float cheek=0.;
    if (portrait>.5) {
        vec2 p=vec2(abs(UV.x-.5),UV.y);
        float lid=face_zone(p,vec2(.081,.343),vec2(.068,.039));
        float nostril=face_zone(p,vec2(.021,.414),vec2(.031,.015));
        float lip=face_zone(p,vec2(0.,.454),vec2(.064,.033));
        lip*=smoothstep(.39,.66,1.-base.g/max(.01,base.r));
        float nose=face_zone(p,vec2(0.,.386),vec2(.042,.061));
        float brow=face_zone(p,vec2(0.,.261),vec2(.108,.053));
        cheek=face_zone(p,vec2(.093,.394),vec2(.083,.067));
        float hairline=smoothstep(1.588,1.646,rest.y+.38*abs(rest.x));
        float ear=smoothstep(.064,.081,abs(rest.x))*(1.-smoothstep(.028,.066,rest.z));
        // Avoid tinting the baked eyeliner and keep the dry lip border intact.
        guard=max(max(lid,nostril),max(lip,1.-smoothstep(.09,.34,base.r)));
        tissue=max(ear,.16*nose+.077*cheek);
        float oil=max(nose,.56*brow)*(1.-guard);
        moist=lip*(1.-smoothstep(.32,.55,detail.b));
        float shelter=hairline*(1.-ear);
        ALBEDO*=vec3(.804,.822,1.104)*(1.-.35*shelter);
        ALBEDO*=vec3(1.)+cheek*vec3(.054,-.012,-.015);
        AO*=1.-.115*lid-.21*nostril-.14*shelter;
        NORMAL_MAP_DEPTH=.36+.14*guard+.10*smoothstep(.09,.55,abs(sun));
        float profile=.528+.275*(detail.b-.49)+.031*cheek-.043*oil;
        ROUGHNESS=clamp(profile-.064*moist+.093*back*rim+.065*shelter,.398,.72);
        SPECULAR=(.253+.047*oil+.063*moist)*(1.-.52*shelter);
        CLEARCOAT=.048*moist;
        CLEARCOAT_ROUGHNESS=.267;
    }
    float sea=smoothstep(.1,2.6,-VERTEX.y)*(1.-smoothstep(81.,103.,VERTEX.z));
    float clear=(1.-sky_state.x)*(1.-sky_state.y)*(1.-sea);
    float sky=clamp(.65+.47*NORMAL.y-.21*sun*clear,.12,1.);
    sky*=1.-clear*smoothstep(-.3,.61,sun);
    vec3 bounce=mix(vec3(.31,.319,.344),vec3(.28,.291,.325),sky_state.x);
    bounce=mix(bounce,vec3(.227,.287,.341),sea);
    bounce=mix(bounce,vec3(.145,.133,.154),sky_state.y);
    // Keep the skylight in the shade peach-toned under the blue bay probes.
    bounce*=mix(vec3(1.),vec3(1.26,1.18,.785),portrait);
    EMISSION=ALBEDO*bounce*sky*AO*AO*(1.-.8*METALLIC)*(1.+.38*portrait)*smoothstep(.02,.89,rest.y);
    if (portrait>.5) {
        // Local scatter approximation. Keep the wide red lobe away from
        // eye and mouth creases, the collar shadow and the underside of the jaw.
        float exposed=mix(smoothstep(-.84,-.12,NORMAL.y),1.,tissue);
        float scatter=exposed*AO*(1.-.83*guard)*(1.-throat);
        float d=(sun+.08)*(sun+.08);
        vec3 wrap=vec3(.253,.128,.092)*exp(-vec3(5.9,9.,14.)*d);
        float through=tissue*back*smoothstep(-.31,.55,-sun);
        vec3 light=clamp(.16*MAIN_LIGHT_COLOR,vec3(0.),vec3(1.));
        EMISSION+=ALBEDO*light*(wrap+vec3(.39,.148,.072)*through)*scatter*clear;
        vec3 micro=normalize(NORMAL+.38*(TANGENT*xy.x+BINORMAL*xy.y));
        float sheen=smoothstep(-.07,.77,reflect(-eye,micro).y);
        EMISSION+=bounce*AO*(.105*rim*rim*rim*scatter+sky*sheen*(.036*cheek+.106*moist));
    }
    // Evaluate derivatives before the vertex-colour mask selects the scalp
    // from the suit atlas. The long braid uses a separate repeating texture.
    float pixels=length(fwidth(UV))*mix(4096.,512.,braid);
    if (hair>.5) {
        float farMix=smoothstep(3.,16.,pixels);
        float value=clamp(3.4*sqrt(base.r)+.26*xy.x,.12,1.);
        value=mix(value,.55,.52*farMix);
        vec3 strand=normalize(mix(TANGENT,BINORMAL,braid));
        NORMAL=lock_normal(NORMAL,strand,eye,.19);
        NORMAL_MAP_DEPTH=.57-.30*farMix;
        vec3 shine=lock_light(NORMAL,strand,eye,MAIN_LIGHT_DIRECTION,MAIN_LIGHT_COLOR,value,farMix);
        SPECULAR=.146+.063*value;
        ROUGHNESS=clamp(.51+.26*(detail.b-.47)+.057*(1.-value)+.06*farMix,.43,.68);
        EMISSION+=shine*(.64+.26*clear)*AO;
    }
    if (iris>.5) {
        // The two corneas share a mirrored UV island, but the light is on one side.
        vec2 gleam=vec2(.5-.041*sign(rest.x),.486);
        float catchlight=1.-smoothstep(.007,.024,length(UV-gleam));
        EMISSION+=(vec3(.86,.91,1.)*catchlight*(.23+.83*clear)+ALBEDO*.18)*(1.-shutter);
    }
    if (lamp>.5) {
        ALBEDO=vec3(.21,.066,.008);
        EMISSION=base.rgb*vec3(5.6,4.2,2.6);
    }
    if (thread_glow.w>0.) {
        vec3 delta=thread_glow.xyz-VERTEX;
        float d2=dot(delta,delta);
        float wrap=clamp(.31+.69*dot(NORMAL,delta)*inversesqrt(d2+.009),0.,1.);
        EMISSION+=ALBEDO*vec3(.313,.155,.048)*thread_glow.w*wrap*(1.-smoothstep(.035,.52,d2));
    }
}
