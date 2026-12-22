-- R04 听汐. Scarlet acoustic cups follow the listening head. Each cheek
-- crank can still tap and retract independently of the other one.
local K=require "_proc.Kit"
local M=require "_proc.Machining"
local S=require "_proc.Shipwright"
local spec=require("Game.Species").Pursuer
local V,Q=Vector3,Quaternion
local sin,cos,pi=math.sin,math.cos,math.pi
local pipe,ring,trace=K.pipe,K.ring,S.trace
local up,f=V.UP,V.FORWARD

local function chassis(b)
    K.joint(b,"Hull")
    M.fair(b,"Carbon",V(0,.067,-.026),1.092,.94,2.114,Q(-6,0,0),-.128,.037,.66,32)
    M.fair(b,"Jet",V(0,.119,.53),1.263,1.087,1.22,nil,-.081,.038)
    M.fair(b,"Alloy",V(0,.122,-.704),.882,.84,.821,nil,.073,-.059)
    for i=0,5 do ring(b,"Zest",V(0,.023,-.531+.162*i),.463,.019,32,f,182,176) end
    for s=-1,1,2 do
        local axis=V.RIGHT*s
        M.fair(b,"Nacre",V(.462*s,.154,-.17),.337,.732,.946,Q(-12,0,0),.127,.029,.65,24,S.red)
        K.box(b,"Strontium",V(.55*s,.474,-.224),.024,.038,.339,.009,Q(-12,0,0))
        for j=0,4 do
            K.cable(b,"Hose",{V(.284*s,-.029,-.929),V((.416+.049*j)*s,-.306+.074*j,-.143),
                V((.501+.044*j)*s,-.235+.051*j,.479),V(.418*s,-.055,.974)},.052,25,8)
        end
        local function band(u,v)
            local a=(-.65+1.724*v)
            return V(s*(.251+.414*cos(a)+.056*sin(pi*u)),.146+.518*sin(a)+.104*u,-.576+.826*u-.087*v)
        end
        S.press(b,"Nacre",band,axis,.017,S.red)
        S.press(b,"Nacre",function(t,h) return band(t,.42+.174*h)+axis*.02 end,axis,.007)
        S.press(b,"Nacre",function(u,v)
            return V(s*(.609-.407*v*v),.529+.148*u+.155*v-.121*(1-u)^2,-.913+1.426*u-.07*v)
        end,up,.013,S.pine)
    end
    K.joint(b,"Crest")
    pipe(b,"Alloy",V(-.311,0,0),V(.311,0,0),.141,24)
    K.strut(b,"Carbon",V(0,.097,.082),V(0,-.036,-1.255),.414,.183,.072)
    for j=0,2 do
        local p=V(0,.224-.091*j,.126-.481*j)
        local w=.621-.074*j
        K.milled(b,"Alloy",p,w,.316,.432,.068,Q(-21,0,0))
        K.box(b,"Hose",p+V(0,.055,.223),w*.807,.231,.067,.022,Q(-21,0,0))
        for k=-2,2 do K.box(b,"Zest",p+V(0,.055+.039*k,.268-.013*k),w*.772,.014,.039,.005) end
        S.press(b,"Nacre",function(t,h)
            local a=(h-.5)*2.82
            return p+V(w*.529*sin(a),.224*cos(a)+.139*t-.081,-.196+.461*t)
        end,up,.013,S.pine)
    end
    K.joint(b,"Tail")
    M.hub(b,V.ZERO,1,.102,.213)
    for j=-2,2 do
        trace(b,j==0 and "Zest" or "Hose",function(t)
            return V(.083*sin(3.6*t)+j*.031*t,.042*j*t-.21*sin(pi*t)+.031*t,-.861*t+.021*j*t)
        end,.034,24)
    end
    for i=1,3 do
        local t=i*.162
        ring(b,"Zest",V(.083*sin(3.6*t),-.21*sin(pi*t)+.031*t,-.861*t),.067,.019,18,V(0,-.758*cos(pi*t),-1):Normalized())
    end
end

local function mask(b)
    K.joint(b,"Neck")
    M.cowl(b,"Carbon",V(0,0,-.172),V(0,.038,.572),.942,.748,.142,.086)
    for s=-1,1,2 do
        for j=0,4 do
            local h=.168-.095*j
            K.cable(b,"Carbon",{V(.359*s,h,.011),V((.47+.021*j)*s,h+.065,.107),
                V(.461*s,h-.053,.475),V(.283*s,h,.705)},.049,22,9)
        end
        S.press(b,"Nacre",function(u,v)
            local a=1.97*v-.41
            return V(s*(.322+.246*cos(a)+.028*sin(pi*u)),.032+.387*sin(a)-.09*u,.032+.375*u+.084*v)
        end,V.RIGHT*s,.012,S.pine)
        M.jack(b,V(.397*s,.258,-.078),V(.29*s,.277,.614),.076)
    end
    K.joint(b,"Skull")
    M.fair(b,"Carbon",V(0,.074,.132),.978,.814,.926,Q(4,0,0),.219,-.071,.786,32)
    M.fair(b,"Nacre",V(0,.322,.111),.766,.52,.868,Q(16,0,0),.229,-.038,.734,28,S.pine)
    K.milled(b,"Alloy",V(0,-.016,.599),.548,.342,.416,.085,Q(5,0,0))
    K.milled(b,"Carbon",V(0,-.217,.518),.472,.176,.461,.061,Q(-4,0,0))
    S.press(b,"Alloy",function(t,h)
        local x=2*h-1
        return V(.281*x,.173+.137*t+.047*sin(pi*t)-.081*x*x,.793-.322*t-.064*x*x)
    end,up+f,.011)
    for s=-1,1,2 do
        local side=V.RIGHT*s
        local naris=V(.122*s,-.031,.806)
        K.box(b,"Zest",naris,.183,.198,.03,.011,Q(5,0,0))
        K.box(b,"Carbon",naris+f*.012,.157,.174,.023,.009,Q(5,0,0))
        for i=-1,1 do K.box(b,"Alloy",naris+V(0,i*.046,.026),.147,.016,.014,.005,Q(6,0,0)) end
        local eye=V(.361*s,.137,.469)
        M.lens(b,eye,.104,Q(-4,s*33,0))
        for j=0,2 do
            trace(b,"Carbon",function(t)
                return V(s*(.437+.042*j+.028*sin(pi*t)),.121-.249*t,.191-.162*t-.056*j)
            end,.026,12)
        end
        local function brow(u,v)
            return V(s*(.145+.391*v-.043*u),.147+.113*v+.198*u+.087*sin(pi*u),
                .563-.456*u-.124*v*v-.061*u*u)
        end
        S.press(b,"Nacre",brow,f+up,.014)
        S.press(b,"Nacre",function(t,h)
            return V(s*(.017+.174*h+.083*t),.143+.302*t+.099*sin(pi*t)-.069*h,
                .608-.521*t-.067*h*h)
        end,up+f,.012)
        S.press(b,"Nacre",function(t,h)
            return V(s*(.371+.13*sin(pi*t)+.059*h),.071-.19*h+.074*t,.477-.419*t-.026*h)
        end,side,.012)
        K.joint(b,s<0 and "PinnaL" or "PinnaR")
        M.hub(b,side*.094,s,.151,.296,true)
        local function jaw(t) return spec.jaw(s,t) end
        local elbow=jaw(0)
        M.jack(b,side*.212,elbow,.057)
        M.jack(b,V(s*.064,-.08,0),elbow-side*.076-up*.048,.043)
        M.hub(b,elbow,s,.078,.187)
        trace(b,"Zest",jaw,.061,28)
        S.press(b,"Nacre",function(t,h)
            local a=t*1.917
            return jaw(t)+side*.049+V(0,.058*cos(a),-.063*sin(a))*(2*h-1)
        end,side,.009)
        local tip=jaw(1)
        ring(b,"Zest",tip,.088,.014,22,V(0,.94,-.341))
        K.box(b,"Nacre",tip+V(0,.04,-.018),.14,.096,.163,.028,Q(-19,0,0),S.milk)
        K.joint(b,"Skull")
    end
end

local function cup(b,s)
    local p=V(s*.302,.413,.077)
    M.hub(b,p,s,.117,.21,true)
    local function cloth(u,v)
        local x=u*2-1
        local w=.074+.255*sin(pi*v)-.058*v
        return p+V(s*(.021+.561*v^1.45+x*w),.022+.748*v-.156*x*sin(pi*v),
            .055-.14*v+.14*x*x*sin(pi*v)-.096*sin(pi*v)-.018*x+.014*cos(8*pi*u)*sin(pi*v))
    end
    S.canvas(b,cloth,0,40,30)
    for j=0,4 do
        local edge=j==0 or j==4
        local function rib(t) return cloth(j*.25,t) end
        trace(b,"Zest",rib,edge and .024 or .007,30)
        if edge then
            trace(b,"Nacre",function(t) return rib(t)-f*.018 end,.027,30,S.milk)
            for i=1,4 do S.stud(b,rib(.202*i)+f*.017,f,.014) end
        end
    end
    trace(b,"Zest",function(t) return cloth(t,1) end,.022,16)
end

-- Centre the winch on the moving leg, rather than enclosing the empty
-- space all the way back to the service hatch in the chassis bounds.
local function winch(b,s)
    local side=V.RIGHT*s
    local spindle=V(.081*s,-.092,.992):Normalized()
    local p=V(.443*s,.161,.273)
    K.strut(b,"Alloy",V.ZERO,p-spindle*.364,.173,.207,.048)
    S.winchingDrum(b,p,spindle,.273,.548)
    for j=-1,1,2 do
        local a=V(s*(.325+.149*j),-.142,.319)
        M.jack(b,p+spindle*.118,a,.041)
        S.stud(b,a,spindle,.047)
        K.strut(b,"Alloy",a,V(0,-.154,.084),.079,.076,.02)
    end
    local function hood(u,v)
        local a=-1.16+2.45*u+.28*v
        return V(s*(.257+.491*sin(a)+.074*v),.173+.429*cos(a)+.037*sin(pi*v),
            -.538+.82*v+.11*sin(pi*u)-.288*u*u)
    end
    S.press(b,"Nacre",hood,up+side,.017)
    S.brand(b,function(t,h) return hood(.23+.49*t,.14+.687*h)+up*.017 end,.011)
end

local function paw(b,l,i)
    local u,v,s=l.upper,l.lower,l.s
    local side=V.RIGHT*s
    K.joint(b,"Hip"..i)
    M.hub(b,V.ZERO,s,.209,.37,true)
    if l.fore then winch(b,s) end
    K.strut(b,"Carbon",V.ZERO,u,.217,.221,.054)
    for j=-1,1,2 do
        local a=side*(.085*j)
        M.jack(b,a,u+a,.071)
        K.cable(b,"Hose",{a,a+u*.5-f*.177,u+a},.048,15,7)
    end
    S.press(b,"Nacre",function(t,h)
        local a=(h-.5)*2.963
        return u*(t*.79-.12)+V(s*(.168+.095*sin(pi*t))*cos(a),.114*(1.-t),.341*sin(a)*(1.-.46*t))
    end,side,.014,l.fore and S.pine or S.milk)
    K.joint(b,"Knee"..i)
    M.hub(b,V.ZERO,s,.126,.361,true)
    for j=-1,1,2 do
        local p=V.RIGHT*j*.081
        pipe(b,"Chrome",p,v+p,.059,20)
        for _,t in ipairs({.141,.648,.834}) do
            local c=p+v*t
            pipe(b,"Alloy",c-v*.049,c+v*.049,.081,18)
            ring(b,"Zest",c+v*.03,.078,.012,20,v:Normalized())
        end
    end
    M.jack(b,-f*.104,v-f*.089,.052)
    K.joint(b,"Hoof"..i)
    M.hub(b,V.ZERO,s,.118,.321)
    for j=-1,1,2 do
        local toe=ChamferBoxGeometry(.167,.186,.385,.046)
        toe:Deform(function(x,y,z) return x*(1.-1.78*y)+j*z*.101,y,z-.436*y end)
        K.add(b,"Alloy",toe:ComputeVertexNormals(),V(j*.098,-.109,.084))
    end
    S.press(b,"Nacre",function(t,h)
        local a=(t-.5)*4.87
        return V(sin(a)*(.139+.077*h),.132-.184*h+.031*sin(pi*t),cos(a)*(.122+.116*h)+.037*h)
    end,f+up,.012)
    ring(b,"Zest",up*.137,.138,.014,28)
end

return function()
    local b=K.new()
    b:Bone("Hull",nil,spec.root)
    b:Bone("Neck","Hull",V(0,.011,.796))
    b:Bone("Skull","Neck",V(0,-.071,.532))
    b:Bone("PinnaL","Skull",V(-.342,-.101,.182))
    b:Bone("PinnaR","Skull",V(.342,-.101,.182))
    b:Bone("Tail","Hull",V(0,.123,-.967))
    b:Bone("Crest","Hull",V(0,.548,.392))
    for i,leg in ipairs(spec.legs) do
        b:Bone("Hip"..i,"Hull",leg.hip)
        b:Bone("Knee"..i,"Hip"..i,leg.upper)
        b:Bone("Hoof"..i,"Knee"..i,leg.lower)
    end
    M.joints(b,spec.plates)
    chassis(b)
    mask(b)
    for i,l in ipairs(spec.legs) do paw(b,l,i) end
    M.cells(b,spec.plates)
    for i,part in ipairs(spec.plates) do
        local s=i==1 and -1 or 1
        K.joint(b,"Plate"..i)
        local inv=part[3]:Inverse()
        b:Push(inv*(-part[2])-f*(.426*part[4]),inv)
        local function flank(t,h)
            local a=-.212+1.873*h
            return V(s*(.424+.368*cos(a)-.166*t*t),.047+.573*sin(a)-.138*t^3,
                -.284-.823*t+.082*sin(pi*h))
        end
        S.press(b,"Nacre",flank,V.RIGHT*s+up,.014)
        S.press(b,"Nacre",function(t,h)
            return flank(.108+.783*t,.49+.428*h)+V(.054*s,.057,.026-.064*t)
        end,up+V.RIGHT*s,.011)
        b:Pop()
    end
    K.joint(b,"Skull")
    for s=-1,1,2 do cup(b,s) end
    return M.skin(b,"Pursuer")
end
