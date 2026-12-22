// One earth-fixed patch for the cutter and both tenders. xz in metres.
shader_type compute;
workgroup_size(8,8,1);
uniform sampler2D old_air : filter_linear, repeat_disable;
uniform sampler2D old_flow : filter_linear, repeat_disable;
uniform writeonly image2D new_air : format_rgba16f;
uniform writeonly image2D new_flow : format_rgba16f;
uniform vec4 patch_step; // lower corner, dt, water time
uniform vec4 rebase;     // integer-cell shift in UV, history valid, wind speed
uniform vec4 keel_a;
uniform vec4 keel_b;
uniform vec4 keel_c;
uniform vec4 drive_a;
uniform vec4 drive_b;
uniform vec4 drive_c;
const float dx=112./512.;

// Invert the waterline of _proc/Packet: the plank narrows as it reaches the keel.
// drive = scale, relative speed envelope, lateral bow motion, immersed draft.
void displace(vec2 world, vec4 keel, vec4 drive, inout vec4 air, inout vec3 flow) {
    if(drive.y<=.001) return;
    vec2 f=keel.zw;
    vec2 r=vec2(f.y,-f.x);
    vec2 q=(world-keel.xy)/drive.x;
    float z=dot(q,f);
    float x=dot(q,r);
    if(abs(x)>6. || z>9.6 || z< -10.) return;
    float station=clamp((z+6.72)/14.56,0.,1.);
    float sheer=1.37+.43*pow(1.-station,5.)+1.01*pow(station,5.);
    float flare=sheer/(sheer+drive.w);
    float width=2.38*(.72+.28*sin(3.14159*min(.5,station))-.995*pow(station,3.32))*(1.-.91*pow(flare,2.9));
    float side=sign(x);
    float cut=abs(x)-width;
    float bow=exp(-.32*(z-6.85)*(z-6.85));
    float rail=smoothstep(-7.3,-5.9,z)*(1.-smoothstep(7.65,8.17,z));
    float shoulder=cut-.21-.19*clamp(7.5-z,0.,5.);
    float bevel=exp(-3.6*shoulder*shoulder)*rail;
    float nose=exp(-2.7*(z-7.81)*(z-7.81)-1.9*x*x);
    float hull=rail*exp(-5.4*cut*cut);
    float edgeline=abs(x)-1.38-.27*max(0.,-6.6-z);
    float stern=exp(-.51*(z+6.76)*(z+6.76))*(.21*exp(-.83*x*x)+.91*exp(-4.1*edgeline*edgeline));
    float speed=drive.y*clamp(1.+side*drive.z*.24,.6,1.38);
    float lift=speed*drive.x*drive.w/1.42;
    float dt=patch_step.z;
    float beat=.5+.5*sin(3.8*patch_step.w+1.31*side+.84*z+sin(world.y*.74));
    float ridge=bevel*(.33+.78*bow)*(.79+.32*beat)+nose*.86+hull*.27;
    // A quarter wave runs back off each shoulder. Crests separate from the chine.
    float quarter=abs(x)-1.4-max(0.,-z-4.6)*.37;
    float roller=exp(-2.9*quarter*quarter-.19*(z+7.23)*(z+7.23));
    ridge+=roller*(.29+.42*beat);
    float shove=ridge+.52*stern;
    float target=lift*(.416*ridge-.107*stern);
    float contact=clamp(rail*exp(-.44*cut*cut)+nose+stern+roller,0.,1.);
    float blend=1.-exp(-dt*19.*contact);
    air.a=mix(air.a,target,blend);
    flow.z=mix(flow.z,0.,blend*.71);
    vec2 push=r*side*(1.95*shove+.69*hull)+f*(.83*nose-.66*stern);
    flow.xy=mix(flow.xy,push*speed,blend);
    float broken=clamp(.55+.31*sin(4.8*z+patch_step.w*3.7+side)+.27*sin(11.*x-6.8*patch_step.w),.11,1.16);
    float froth=broken*speed*(bevel*(.4+.67*bow)+.84*hull+1.18*stern+.58*nose+.68*roller);
    vec3 born=vec3(froth,speed*(.61*shove+.85*stern+.66*hull),speed*broken*(ridge+.69*stern+.34*roller));
    // The immersed hull sweeps bubbles outward. Keep two turbulent seams astern.
    float inside=rail*(1.-smoothstep(-.74,-.06,cut));
    air.rgb*=exp(-dt*inside*vec3(7.,3.9,8.));
    air.rgb=max(air.rgb,min(vec3(1.),born));
}
void compute() {
    ivec2 id=ivec2(GLOBAL_INVOCATION_ID.xy);
    vec2 uv=(vec2(id)+.5)/512.;
    vec2 world=patch_step.xy+112.*uv;
    vec2 prev=uv+rebase.xy;
    float dt=patch_step.z;
    vec4 air=vec4(0.);
    vec3 flow=vec3(0.);
    if(rebase.z>.5 && all(greaterThan(prev,vec2(.004))) && all(lessThan(prev,vec2(.996)))) {
        vec2 du=vec2(1./512.,0.);
        vec4 here=textureLod(old_air,prev,0.);
        vec4 adjacent=textureLod(old_air,prev-du,0.)+textureLod(old_air,prev+du,0.)
                     +textureLod(old_air,prev-du.yx,0.)+textureLod(old_air,prev+du.yx,0.);
        flow=textureLod(old_flow,prev,0.).xyz;
        float t=patch_step.w;
        vec2 eddy=vec2(sin(world.y*2.2+t)+cos(world.y*4.9-.78*t),cos(world.x*2.7-t));
        vec2 drift=vec2(.951,-.309)*rebase.w*.019+eddy*.172;
        vec2 back=prev-(flow.xy+drift)*dt/112.;
        vec3 bubbles=textureLod(old_air,back,0.).rgb;
        float div=(textureLod(old_flow,prev+du,0.).x-textureLod(old_flow,prev-du,0.).x
                  +textureLod(old_flow,prev+du.yx,0.).y-textureLod(old_flow,prev-du.yx,0.).y)/(.4375);
        bubbles*=exp(-dt*max(0.,div)*vec3(.53,.38,.58));
        air.rgb=mix(bubbles,adjacent.rgb*.25,dt*.43)*exp(-dt*vec3(.41,.225,2.68));
        flow.xy=textureLod(old_flow,back,0.).xy*exp(-dt*.82);
        // Symplectic Euler, CFL <= 1.78 * .06 / dx = .489 < 1/sqrt(2).
        float lap=(adjacent.a-4.*here.a)/(dx*dx);
        flow.z=(flow.z+dt*(1.78*1.78*lap-1.72*here.a))*exp(-dt*1.46);
        air.a=clamp(here.a+dt*flow.z,-.39,.68);
    }
    displace(world,keel_a,drive_a,air,flow);
    displace(world,keel_b,drive_b,air,flow);
    displace(world,keel_c,drive_c,air,flow);
    imageStore(new_air,id,air);
    imageStore(new_flow,id,vec4(flow,0.));
}
