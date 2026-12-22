// Sun-bleached flax with a madder border. The family emblem stays in sail space.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D salt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float canvas_wind=7.6;
varying vec3 cut;
varying vec2 billow;

void vertex() {
    cut=VERTEX;
    float u=UV.x;
    float phase=TIME*0.314159265;
    float pleat=sin(UV.y*21.99115);
    float loose=sin(u*3.14159)*pleat*pleat;
    float flutter=sin(12.*u+VERTEX.y*1.16-14.*phase);
    float gust=(.71+.29*sin(4.*phase+cut.y*.48))*clamp(canvas_wind/7.6,.45,1.54);
    float crease=sin(31.*u-2.7*TIME+UV.y*8.+flutter*.31);
    billow=vec2(loose*gust,flutter+.46*crease);
    // The pennant has a free tip. Both sail panels remain pinned at all eight battens.
    VERTEX.x+=cut.y>14.83 && cut.z> -3.65 ? .33*u*flutter : billow.x*(.094*flutter+.047*crease);
}

void fragment() {
    vec2 p=cut.zy;
    vec3 flecks=texture(salt,p*vec2(.281,.74)).rgb;
    float band=abs(fract(UV.y*7.)-.5);
    float seam=smoothstep(.428,.49,band);
    float fold=sin(42.*UV.x+1.6*sin(14.*UV.y))+.51*sin(91.*UV.x+8.*UV.y);
    float fringe=1.-smoothstep(.012,.038,min(UV.x,1.-UV.x));
    float stripe=1.-smoothstep(.313,.354,abs(p.y-6.186-.085*p.x));
    stripe+=1.-smoothstep(.036,.064,abs(p.y-5.63-.085*p.x));
    // The family mark: the sun coming out of three ripples, on the mainsail only.
    vec2 a=p-vec2(-2.83,9.71);
    float sun=1.-smoothstep(1.32,1.36,length(a));
    float wave=a.y-.13*cos(3.56*a.x);
    float ripples=(1.-smoothstep(.068,.108,abs(fract(wave*2.42)-.5)))*(1.-smoothstep(1.93,2.,abs(a.x)));
    float crest=wave>.0 ? sun : ripples*smoothstep(-1.32,-1.14,wave);
    // Narrow sewn widths of flax. Warp the woven joins in the cut, never in screen space.
    float warp=UV.x*11.+.021*sin(9.*p.y+4.*UV.x)+.012*fold;
    float join=abs(fract(warp+.5)-.5);
    float px=clamp(fwidth(warp),.002,.21);
    float vis=1.-smoothstep(.074,.21,px);
    float overlap=(1.-smoothstep(.026,.048+px,join))*vis;
    float thread=(1.-smoothstep(.003,.014+px,abs(join-.024)))*vis;
    float stitch=smoothstep(.29,.61,fract(p.y*11.+.25*UV.x))*(1.-smoothstep(.1,.46,fwidth(p.y*11.)));
    float course=abs(fract(UV.y*7.+.5)-.5);
    float tape=1.-smoothstep(.046,.063+fwidth(UV.y*7.),course);
    float hem=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)*1.32);
    float edging=1.-smoothstep(.034,.042,hem);
    float piping=1.-smoothstep(.0019,.0048+fwidth(hem),abs(hem-.053));
    float flag=cut.y>14.83 && cut.z> -3.65 ? 1. : 0.;
    float corner=1.-smoothstep(.104,.111,min(UV.x,1.-UV.x)+min(UV.y,1.-UV.y));
    float yarn=.5+.5*sin(53.*p.y+flecks.r*3.);
    float woven=mix(.5,yarn,1.-smoothstep(.6,2.7,fwidth(53.*p.y)));
    float roll=.5+.5*sin(23.17*floor(warp+.5));
    float patina=clamp(.69+.32*flecks.r+.039*fold+.032*woven+.04*roll-.14*tape-.085*overlap-.12*thread*stitch,.28,1.);
    vec3 flax=mix(vec3(.55,.365,.193),vec3(.86,.672,.397),.25+.51*flecks.g+.19*roll);
    vec3 red=mix(vec3(.32,.024,.014),vec3(.62,.064,.021),.24+.65*flecks.g);
    vec3 dye=mix(flax,vec3(.955,.802,.522),clamp(stripe,0.,1.));
    dye=mix(dye,red,clamp(crest+edging+.84*piping+flag+.37*corner,0.,1.));
    float ply=clamp(.26*overlap+.18*thread*stitch+.29*tape+.42*corner+.29*edging+.27*crest,0.,.82);
    float tension=.5+.5*sin(17.*UV.x+cut.y*1.09+1.62*billow.y);
    float pocket=sin(UV.y*21.99115);
    float belly=pocket*pocket;
    float weave=mix(.78,1.02,belly)*(.875+.142*tension);
    ALBEDO=dye*patina*mix(weave,1.,.58*crest);
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    vec3 n=normalize(NORMAL+(.058*fold+.19*billow.x*billow.y+.042*sin(warp*6.28318)*vis)*TANGENT);
    float across=smoothstep(-.15,.88,dot(-eye,MAIN_LIGHT_DIRECTION));
    float facing=FRONT_FACING ? 1. : .91;
    float thin=clamp(.26+.33*belly+.27*billow.x+.14*flecks.g+.073*fold-.36*seam-.29*fringe,.12,1.);
    float through=across*abs(dot(n,MAIN_LIGHT_DIRECTION))*facing;
    // One transmission term: the deferred light supplies radiance and shadowing.
    vec3 transmitted=mix(dye*vec3(.85,.71,.59),sqrt(dye)*vec3(1.,.76,.47),through*.56);
    BACKLIGHT=transmitted*thin*(.56+.51*through)*(1.-ply);
    NORMAL=n;
    ROUGHNESS=.802-.125*flecks.g;
    SPECULAR=.19;
}
