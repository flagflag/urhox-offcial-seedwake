-- N09 弦月. A comb feeds the collector beneath a flattened porcelain brow.
local K=require "_proc.Kit"
local M=require "_proc.Machining"
local S=require "_proc.Shipwright"
local spec=require("Game.Species").Caiman
local V,Q=Vector3,Quaternion
local sin,cos,pi=math.sin,math.cos,math.pi
local pipe,ring,trace=K.pipe,K.ring,S.trace
local up,f=V.UP,V.FORWARD

local function prow(b)
    K.joint(b,"Skull")
    M.fair(b,"Carbon",V(0,.087,.472),1.91,.651,1.564,nil,.015,-.077,.74,36)
    M.fair(b,"Jet",V(0,.027,1.003),2.09,.342,.671,nil,.171,-.12,.71,32)
    M.fair(b,"Nacre",V(0,.315,.48),1.819,.346,1.42,Q(10,0,0),.15,-.033,.83,32,S.milk)
    for s=-1,1,2 do
        local side=V.RIGHT*s
        local a=V(.976*s,.406,-.043)
        local c=V(1.122*s,.174,1.034)
        ring(b,"Zest",a,.189,.033,36,(c-a):Normalized())
        M.hub(b,a,s,.197,.302,true)
        for i=0,3 do
            local d=V(.044*s,.042-.079*i,.007)
            K.cable(b,"Carbon",{a+d,a+d+V(.211*s,-.098,-.163),V(1.163*s,-.191,.065),
                V(.847*s,-.294,-.149)},.042,25,8)
        end
        K.strut(b,"Alloy",a,V(.784*s,.024,.17),.214,.241,.057)
        M.jack(b,a,c,.124)
        for j=0,3 do
            local d=(c-a):Normalized()
            ring(b,j==1 and "Hose" or "Zest",a+(c-a)*(.13+.109*j),.122,.016,24,d)
        end
        M.hub(b,c,s,.102,.15)
        S.stud(b,c+f*.097,f,.058)
        K.strut(b,"Zest",c,c+V(-.139*s,-.041,.102),.098,.093,.023)
        K.cable(b,"Hose",{a,c*.64+a*.36+side*.15,c-V.UP*.086,c},.041,24,8)
        pipe(b,"Cerulean",a-up*.22,a-up*.22+f*.23,.022,10)
        local eye=V(.563*s,.056,1.243)
        M.lens(b,eye,.153,Q(-6,s*19,0))
        -- Rolled cheek hooks curl down and back toward the last comb tooth.
        local function horn(t,v)
            local w=1.-.96*t
            local a=-.83+3.32*t
            return V(s*(.927+.205*sin(a)+.094*v*w),-.077+.22*cos(a)+.082*sin(pi*v)*w,
                1.079+.418*t+w*(v-.36)*.489)
        end
        S.press(b,"Nacre",horn,side,.014)
        trace(b,"Nacre",function(t) return horn(t,.77)+V(.012*s,.004,0) end,.017,24,S.red)
        local function brow(u,v)
            local z=1.394-.991*u-.152*v*v+.089*sin(pi*v)*(1.-u)
            return V(s*(.164+(.82+.093*u)*v-.127*(1-u)^3),
                .084+.304*u+.157*v-.192*v*v+.112*sin(u*pi)+.154*v*(1-u)^4,z)
        end
        S.press(b,"Nacre",brow,up,.017)
        S.press(b,"Nacre",function(t,h)
            return brow(.099+.727*t+.117*h,.061+.602*h+.214*t)+up*(.031+.052*t+.036*sin(h*pi))
        end,up,.012)
        trace(b,"Hose",function(t) return brow(0,t)-up*.027 end,.02,20)
    end
    local function crown(u,v)
        local x=2*v-1
        return V(x*(.312+.327*sin(2.64*u)),.188+.428*u+.104*sin(pi*u)-.079*x*x,
            1.494-1.403*u-.119*x*x)
    end
    S.press(b,"Nacre",crown,up,.016)
    S.brand(b,function(u,v) return crown(.028+.442*u,.19+.62*v)+up*.014 end,.012)
    for i=0,6 do
        local p=V(0,.561+.013*i,.42-.067*i)
        K.box(b,"Alloy",p,.518,.056,.092,.018,Q(-24,0,0))
        K.box(b,"Zest",p+V(0,.041,.01),.486,.016,.047,.006,Q(-24,0,0))
    end
    K.joint(b,"Jaw")
    M.fair(b,"Carbon",V(0,.036,.722),1.841,.221,1.171,nil,-.086,-.184,.649,28)
    local function comb(u,t)
        local x=u*2-1
        return V(.974*x,.149-.271*t+.057*x*x,1.376-.145*x*x+.061*sin(pi*t))
    end
    for j=0,42 do
        trace(b,"Zest",function(t) return comb(j/42,t) end,.012,9)
    end
    for j=0,1 do trace(b,"Alloy",function(t) return comb(t,j) end,.031,32) end
    for s=-1,1,2 do
        K.cable(b,"Zest",{V(s*.153,-.032,.934),V(s*.24,-.164,.892),V(s*.225,-.377,.875)},.031,12,8)
    end
    K.joint(b,"Lantern")
    M.hub(b,V.ZERO,1,.099,.483,true)
    pipe(b,"Carbon",-f*.174,f*.241,.164,32,.203)
    for i=0,3 do ring(b,"Zest",f*(.087*i),.183+.009*i,.018,32,f) end
    -- Only the pilot ring changes alert colour. The survey beam stays cyan.
    ring(b,"Oculus",f*.298,.15,.009,32,f)
    ring(b,"Hose",f*.309,.136,.009,32,f)
    K.oval(b,"Cerulean",f*.294,.132,.132,.072,nil,nil,32)
    ring(b,"Chrome",f*.294,.171,.014,32,f)
end

local function back(b)
    for j=0,1 do
        K.joint(b,j==0 and "Hull" or "Waist")
        local o=V(0,0,j==0 and .19 or -.526)
        local r=1.-.255*j
        M.fair(b,"Carbon",o,1.93*r,.893*r,1.694,nil,-.173*j,.038,.75,32)
        M.fair(b,"Alloy",o-up*.217,.943*r,.531,1.539)
        local hatch=spec.plates[j+1]
        local p,scale=hatch[2],hatch[4]
        -- Seat the ends of the cylinder without covering its luminous centre.
        M.fair(b,"Carbon",p-up*.12,1.17*scale,.337*scale,1.13*scale,nil,0,0,.54)
        for s=-1,1,2 do
            local side=V.RIGHT*s
            K.strut(b,"Carbon",p+V(s*.32,.18,-.416)*scale,p+V(s*.32,.18,.416)*scale,.149,.23,.039)
            S.press(b,"Nacre",function(u,v)
                local a=.134+1.479*v
                return p+V(s*(.354+.296*sin(a)-.121*u^4),.386*cos(a)-.163*u^4,
                    .552-1.28*u+.095*cos(a))*scale
            end,side+up,.014)
            M.jack(b,p+V(.421*s,.148,-.415)*scale,p+V(.421*s,.204,.415)*scale,.054)
            for i=0,3 do
                trace(b,"Hose",function(t)
                    return o+V(s*r*(.55+.282*sin(t*pi)+.059*i),.052+.089*i+.09*sin(5*t),.841-1.633*t)
                end,.061,22)
            end
            local function shell(u,v)
                local a=.239+v*1.207
                local w=(1.-.32*j*u)
                return o+V(s*(.188+.799*sin(a))*w*r,(.107+.684*cos(a)-.253*u*u)*r,
                    .858-1.574*u-.218*sin(pi*v)-.122*v)
            end
            S.press(b,"Nacre",shell,up+side,.018)
            for i=0,4 do
                local p=o+V(.52*s,-.237,.591-.29*i)
                M.sheet(b,"Alloy",p,.479,.107,.391,Q(-26,0,-41*s),.105,.024)
            end
        end
    end
end

-- A single fabric field on each outer paddle. Its panels, spars and copper
-- cleats sample the same loft; there is no split in the arc of the pennant.
local function wing(b,i)
    local fore=i<3
    local s=i%2==1 and -1 or 1
    local elbow=V(.532*s,-.188,-.415)
    K.joint(b,"Fin"..i)
    M.hub(b,V.ZERO,s,fore and .231 or .152,.27,true)
    M.jack(b,V.ZERO,elbow,.124)
    K.cable(b,"Hose",{V.ZERO,V(.392*s,.048,-.062),elbow},.068,18,10)
    if fore then
        M.cowl(b,"Nacre",V(.02*s,.066,.383),elbow+up*.049,.446,.282,.18,-.092)
        M.jack(b,V(0,.076,.687),elbow+f*.672,.079)
    end
    K.joint(b,"Paddle"..i)
    M.hub(b,V.ZERO,s,.149,.223,true)
    local ribs=fore and 11 or 5
    local function sail(u,v)
        local edge=sin(u*pi)
        local arch=sin(v*pi)
        local fold=sin(u*pi*ribs)^2*arch
        if not fore then
            return V(s*(1.015*u-.132*v*(1-u)),.17*u+.106*edge+.028*fold,
                -.084-1.03*u-(.269+.427*edge)*(1-.94*u)*v+.12*edge)
        end
        local span=1.496+.883*edge-.993*u-.455*u^6
        return spec.spar(s,u)+V(s*(.09*arch*edge-.209*(1-u)*v),.124*arch+.035*fold-.118*v,-v*span)
    end
    S.canvas(b,sail,fore and .5 or 1,ribs*6,20)
    local gauge=fore and .014 or .008
    for j=0,ribs do
        local u=j/ribs
        trace(b,"Zest",function(t) return sail(u,t) end,gauge,18)
        for k=0,1 do
            local p=sail(u,k)
            K.oval(b,"Zest",p,gauge*2.48,gauge*1.66,gauge*2.55)
            S.stud(b,p+up*gauge,up,gauge*1.31)
        end
    end
    trace(b,"Zest",function(t) return sail(t,1) end,gauge*1.26,52)
    trace(b,"Carbon",function(t) return sail(t,0) end,gauge*2.65,52)
    local n=fore and 5 or 2
    for j=0,n-1 do
        S.press(b,"Nacre",function(t,v)
            local u=(j+.003+.994*t)/n
            local a=3.69*v-.89
            return sail(u,0)+V(0,.059*cos(a),.088*sin(a))*(fore and 1.-.54*u or .414)
        end,f,gauge*.67)
    end
    M.jack(b,V.ZERO,sail(0,0),fore and .087 or .042)
    if fore then
        M.jack(b,V.ZERO,sail(0,1),.062)
        for j=1,3 do
            local clew=sail(j/ribs,0)
            K.cable(b,"Zest",{V.ZERO,sail(.36*j/ribs,.29)+up*.074,clew},.018,22)
            ring(b,"Alloy",clew,.088,.014,20,V.RIGHT)
        end
    end
end

local function tail(b)
    for i=1,5 do
        K.joint(b,"Caudal"..i)
        local r=.24-.034*i
        pipe(b,"Carbon",f*.102,-f*.604,r*.86,24,r*.649)
        for j=1,7 do
            trace(b,"Hose",function(t)
                local a=j*pi*2/7+t*1.41
                return V(cos(a)*r*.81,sin(a)*r*.81,-.57*t)
            end,.172*r,13)
        end
        ring(b,"Zest",-f*.057,r,.03,28,f)
        ring(b,"Alloy",-f*.493,.871*r,.028,24,f)
        S.press(b,"Nacre",function(u,v)
            local a=(v-.5)*3.26
            return V(sin(a)*r,cos(a)*r,-.092-.337*u-.081*cos(a))*(1.-.09*u)
        end,up,.009)
    end
    local function fluke(t,v)
        return V((v-.5)*(.118+.31*sin(t*pi)-.106*t),.744*t*t-.128*sin(pi*t)+.052*sin(pi*v),-.49-1.178*t)
    end
    S.press(b,"Nacre",fluke,up,.013,S.red)
    trace(b,"Nacre",function(t) return fluke(t,.5)+up*.014 end,.019,27,S.milk)
end

return function()
    local b=K.new()
    b:Bone("Hull",nil,V.ZERO)
    b:Bone("Skull","Hull",V(0,0,.782))
    b:Bone("Jaw","Skull",V(0,-.13,.025))
    b:Bone("Lantern","Jaw",V(0,-.377,.875),Q(23,0,0))
    b:Bone("Waist","Hull",V(0,0,-.479))
    for i=1,4 do
        local s=i%2==1 and -1 or 1
        b:Bone("Fin"..i,i<3 and "Hull" or "Waist",V((i<3 and .619 or .489)*s,-.18,i<3 and .612 or -.654))
        b:Bone("Paddle"..i,"Fin"..i,V(.532*s,-.188,-.415))
    end
    for i=1,5 do b:Bone("Caudal"..i,i==1 and "Waist" or "Caudal"..(i-1),V(0,0,i==1 and -1.164 or -.56)) end
    M.joints(b,spec.plates)
    prow(b)
    back(b)
    tail(b)
    M.cells(b,spec.plates)
    for i=1,4 do wing(b,i) end
    return M.skin(b,"Caiman")
end
