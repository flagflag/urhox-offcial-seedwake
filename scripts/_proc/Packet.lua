-- A channel cutter, its two tenders and two pairs of fog bells. All distances in metres;
-- the waterline is y=0 and the bowsprit points down local +Z.
local K=require "_proc.Kit"
local V,Q,C=Vector3,Quaternion,Color
local box,pipe,ring,cable=K.box,K.pipe,K.ring,K.cable
local sin,pi=math.sin,math.pi
local ink,red,teal=C(.035,.081,.102),C(.79,.066,.023),C(.058,.328,.335)

-- The same station curve cuts the strakes, deck, gunwales and stanchions.
local function sheer(t,side)
    local width=2.38*(.72+.28*sin(pi*math.min(.5,t))-.995*t^3.32)
    return V(side*width,1.37+.43*(1-t)^5+1.01*t^5,15.7*t-7.25)
end

local function plank(p,t,flare)
    return p.x*(1-.91*flare^2.9),p.y-(1.42+p.y)*flare,p.z-(2*t-1)*1.04*flare
end

local function hull()
    local b=K.new()
    local deck=PlaneGeometry(1,1,6,48)
    deck:Deform(function(x,y)
        local p=sheer(y+.5,x*2)
        return p.x,p.y+.053*(1.-4*x*x),p.z
    end)
    K.add(b,"Nacre",deck:ComputeVertexNormals(),V.ZERO,nil,C(.42,.246,.112))
    local strakes={{0.,ink},{.19,red},{.348,teal},{.41,ink},{.717,ink},{.77,red},{.924,C.WHITE},{1.,teal}}
    for s=-1,1 do
        for i=2,#strakes do
            local band=PlaneGeometry(1,1,s==0 and 12 or 48,4)
            band:Deform(function(x,y)
                local t=s==0 and 0 or .5+x*s
                local p=sheer(t,s==0 and 2*x or s)
                local h=strakes[i-1][1]+(y+.5)*(strakes[i][1]-strakes[i-1][1])
                return plank(p,t,1-h)
            end)
            K.add(b,"Nacre",band:ComputeVertexNormals(),V.ZERO,nil,strakes[i][2])
        end
    end
    local stern=sheer(0,1)
    for _,h in ipairs({-.59,-.205,.016,.61,.92}) do
        local p=stern+V(0,h,math.max(0,-h*.32))
        pipe(b,h==.61 and "Alloy" or "Zest",V(-p.x,p.y,p.z),p,.045,10)
    end
    for s=-1,1,2 do
        local cleat=V(1.26*s,1.81,-6.79)
        pipe(b,"Alloy",cleat,cleat+V.UP*.32,.097,12)
        pipe(b,"Zest",cleat+V.UP*.3,cleat+V.UP*.38,.152,14)
        cable(b,"Hose",{cleat+V.UP*.16,V(1.19*s,1.92,-7.32),V(.96*s,1.22,-7.21)},.042,9)
        ring(b,"Hose",V(.96*s,.93,-7.09),.317,.103,28,V.FORWARD)
        K.oval(b,"Gold",V(1.44*s,2.76,-7.25),.083,.112,.079)
        pipe(b,"Alloy",V(1.44*s,1.8,-7.25),V(1.44*s,2.7,-7.25),.036,9)
        for _,rail in ipairs({{-.59,.081,"Alloy"},{-.205,.039,"Zest"},{.016,.069,"Zest"},{.61,.025,"Alloy"},{.92,.036,"Zest"}}) do
            local pts={}
            for j=0,24 do pts[#pts+1]=sheer(j/24,s)+V(0,rail[1],0) end
            cable(b,rail[3],pts,rail[2],48,8)
        end
        for j=0,16 do
            local p=sheer(j/16,s)
            pipe(b,"Alloy",p,p+V.UP*.923,.032,8)
            pipe(b,"Zest",p,p+V.UP*.13,.067,8)
            if j==2 or j==5 or j==8 then
                local at=p+V(s*.098,-.582,0)
                ring(b,"Hose",at,.332,.12,26,V.RIGHT)
                cable(b,"Alloy",{p+V(0,.61,0),p+V(.193*s,.07,0),at+V.UP*.273},.037,8)
            end
        end
        for i=0,4 do
            local p=sheer(.353+i*.077,s)+V(0,-.377,0)
            ring(b,"Zest",p,.137,.037,20,V.RIGHT)
            K.oval(b,"Gold",p,.057,.128,.128)
        end
    end
    pipe(b,"Zest",V(0,-.6,7.72),V(0,2.46,8.47),.093,14,.07)
    box(b,"Nacre",V(0,1.79,-3.46),3.28,.823,3.52,.17,nil,teal)
    box(b,"Nacre",V(0,2.6,-3.46),3.04,1.42,3.34,.13)
    box(b,"Alloy",V(0,3.35,-3.46),3.56,.213,3.86,.091)
    box(b,"Nacre",V(0,3.51,-3.46),3.34,.181,3.74,.076,nil,red)
    for s=-1,1,2 do
        for j=-1,1 do
            for _,wall in ipairs({V(1.525*s,2.78,-3.46+j),V(.905*j,2.78,-3.46+1.667*s)}) do
                local q=math.abs(wall.x)>1 and Q(90,V.UP) or Q.IDENTITY
                box(b,"Alloy",wall,.861,.846,.078,.031,q)
                box(b,"Gold",wall,.722,.684,.095,.031,q)
                box(b,"Zest",wall,.037,.761,.125,.013,q)
            end
        end
        ring(b,"Nacre",V(s*1.694,1.93,-3.52),.378,.083,32,V.RIGHT)
        for j=0,3 do
            local q=Q(j*90,V.RIGHT)
            K.add(b,"Nacre",TorusGeometry(.378,.087,9,6,.53),V(s*1.694,1.93,-3.52),q*Q(90,V.UP),red)
        end
        pipe(b,"Alloy",V(.94*s,3.53,-4.46),V(.94*s,4.38,-4.56),.144,16)
        pipe(b,"Zest",V(.94*s,4.34,-4.55),V(.94*s,4.51,-4.57),.209,16,.16)
        K.oval(b,s<0 and "Beam" or "Ember",V(1.44*s,3.65,-2.06),.105,.13,.11)
        for i=0,2 do
            local at=V(1.04*s,1.565,2.87+i*.656)
            pipe(b,"Alloy",at-V.UP*.14,at+V.UP*.58,.294,16)
            ring(b,"Zest",at+V.UP*.494,.302,.025,16)
        end
    end
    pipe(b,"Alloy",V(0,3.6,-3.7),V(0,5.91,-3.87),.068,12,.04)
    pipe(b,"Gold",V(0,5.84,-3.87),V(0,6.18,-3.87),.089,12)
    return K.compile(b,"PilotCutter")
end

local function rig(ship)
    local b=K.new()
    local top=V(0,15.7,.31)
    local bow=V(0,3.06,10.63)
    pipe(b,"Alloy",V(0,1.3,1.29),top,.189,20,.079)
    pipe(b,"Zest",V(0,1.76,5.57),bow,.146,14,.069)
    pipe(b,"Alloy",top-V.UP*.81,bow,.026,8)
    for s=-1,1,2 do
        for i=0,2 do
            local tether=sheer(.395+.084*i,s)
            pipe(b,"Alloy",tether,top-V.UP*.47,.022,6)
            pipe(b,"Zest",tether,tether:Lerp(top,.061),.064,10,.044)
        end
        cable(b,"Alloy",{bow,V(.61*s,2.24,7.42),sheer(.84,s)},.025,12)
        local anchor=sheer(.049,s)
        cable(b,"Alloy",{anchor,anchor:Lerp(top,.56)+V(0,-.63,-.35),top},.023,32)
        for i=1,9 do
            local a=i/11
            K.oval(b,"Gold",anchor:Lerp(top,a)+V(0,-.63,-.35)*(4*a*(1-a)),.064,.107,.064,nil,nil,10)
        end
    end
    -- Cut along the battens. The leading edge and both clews stay on the stays.
    for side=-1,1,2 do
        local main=side<0
        local function cloth(u,v)
            local length=main and (8.61-4.3*v+1.07*sin(v*pi)) or (8.46-8.29*v)
            local draft=sin(pi*u)*(.18+.82*sin(.19+v*2.71))
            local x=(main and -1. or .66)*u+draft*(1.32-.48*v)
            local y=main and 4.39+8.77*v+u*(.08+1.97*v) or 3.15+10.96*v+u*.09
            return V(x,y,1.38-y*.068+side*(.196+u*length))
        end
        local sail=PlaneGeometry(1,1,48,56)
        sail:Deform(function(x,y)
            local u,v=x+.5,y+.5
            local p=cloth(u,v)
            return p.x+.056*sin(v*7*pi)^2*sin(u*pi),p.y,p.z
        end)
        b:Add("Suncloth",sail:ComputeVertexNormals())
        for i=0,7 do
            local pts={}
            for j=0,10 do pts[#pts+1]=cloth(j/10,i/7) end
            cable(b,i==0 and "Zest" or "Alloy",pts,i==0 and .064 or .026,18,7)
            pipe(b,"Zest",pts[1],V(0,pts[1].y,1.38-.068*pts[1].y),.046,8)
        end
        for _,u in ipairs({0,1}) do
            local edge={}
            for j=0,12 do edge[#edge+1]=cloth(u,j/12) end
            cable(b,"Zest",edge,.032,24,6)
        end
        pipe(b,"Hose",cloth(1,1),top,.031,8)
        pipe(b,"Hose",cloth(1,0),main and sheer(.017,-1) or bow,.037,8)
    end
    local pennant=PlaneGeometry(1.,1.,28,6)
    pennant:Deform(function(x,y)
        local u=x+.5
        return .26*sin(6*u),15.23+.41*u+y*(.72-.58*u),.31-3.87*u
    end)
    b:Add("Suncloth",pennant:ComputeVertexNormals())
    K.oval(b,"Gold",top,.119,.162,.119)
    K.limits(K.place(ship,b,"RedRig"),510,148)
end

local function chimes(channel)
    local b=K.new()
    local axle=V(1.35,4.46,0)
    box(b,"TideSteel",V(0,.64,0),.89,1.6,1.28,.094)
    pipe(b,"TideAmber",V.UP, V(0,4.7,0),.223,18,.146)
    for _,y in ipairs({1.42,1.76,3.91,4.5,4.73}) do
        pipe(b,"TideBronze",V.UP*y,V.UP*(y+.148),.253,20)
    end
    K.strut(b,"TideSteel",V(0,4.61,0),V(2.297,4.61,0),.18,.244,.041)
    K.strut(b,"TideBronze",V.UP*3.67,V(.887,4.6,0),.115,.134)
    ring(b,"TideBronze",axle-V.UP*.89,1.245,.066,52,V.FORWARD)
    K.oval(b,"Gold",V.UP*4.96,.116,.246,.116)
    local arm=K.compile(b,"FogDavit")
    b=K.new()
    K.lathe(b,"Zest",{{0,-.202},{.373,-.293},{.449,-.466},{.513,-1.04},{.696,-1.23},
        {.703,-1.31},{.61,-1.36},{.404,-1.06},{.33,-.51},{0,-.405}},V.ZERO,40)
    pipe(b,"Alloy",V.ZERO,-V.UP*1.42,.069,14)
    K.oval(b,"Alloy",-V.UP*1.37,.154,.197,.154)
    ring(b,"Gold",-V.UP*.913,.508,.046,36)
    ring(b,"Alloy",-V.UP*1.112,.581,.037,36)
    local bell=K.compile(b,"FogBell")
    b=K.new()
    ring(b,"Beam",V.ZERO,1.213,.061,64,V.FORWARD)
    local halo=K.compile(b,"FogReply")
    for i,z in ipairs({-115,-79}) do
        local pair=channel:CreateChild("Chime"..i)
        pair.position=V(-26,12,z)
        for s=-1,1,2 do
            local davit=K.attach(pair,arm,s<0 and "West" or "East",V(s*5.37,0,0),Q(s<0 and 0 or 180,V.UP))
            K.attach(davit,bell,"Tongue",axle)
            local lamp=K.attach(davit,halo,"Answer",axle-V.UP*.89)
            local glow=lamp:CreateComponent("Light")
            glow.lightType,glow.color,glow.range,glow.brightness=LIGHT_POINT,C(.06,.83,1.),5.7,9.6
            lamp.enabled=false
        end
    end
end

return function(scene)
    local channel=scene:CreateChild("Homeward")
    local cutter=hull()
    for i,scale in ipairs({1.,.68,.57}) do
        local n=K.attach(channel,cutter,"Packet"..i,V(72+12*(i-1),0,i==2 and -115 or -110),Q(-82,V.UP),V.ONE*scale)
        K.limits(n,510,148)
        if i==1 then rig(n) end
        for s=-1,1,2 do
            local socket=n:CreateChild(s<0 and "Port" or "Starboard")
            socket.position=V(1.89*s,3.15,-3.39)
            local l=socket:CreateComponent("Light")
            l.lightType,l.range,l.brightness=LIGHT_POINT,7.7*scale,5.6*scale^2
            l.color,l.volumetricFogIntensity=C(1.,.369,.093),.27
        end
        if i==1 then
            local socket=n:CreateChild("Uplight")
            socket.position=V(0,3.22,1.5)
            local l=socket:CreateComponent("Light")
            l.lightType,l.range,l.brightness=LIGHT_POINT,14.8,27.
            l.color,l.volumetricFogIntensity=C(1.,.461,.17),.33
        else n:SetDeepEnabled(false) end
    end
    chimes(channel)
end
