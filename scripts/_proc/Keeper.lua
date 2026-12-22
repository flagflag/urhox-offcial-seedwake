-- K01 沉盾. The rockers carry the four stacks, the fixed bridge carries the
-- three pressure lamps. Only the six-spoke handwheel turns with the crank.
local K=require "_proc.Kit"
local M=require "_proc.Machining"
local S=require "_proc.Shipwright"
local spec=require("Game.Species").Keeper
local V,Q=Vector3,Quaternion
local sin,cos,pi=math.sin,math.cos,math.pi
local pipe,ring,trace=K.pipe,K.ring,S.trace
local up,f=V.UP,V.FORWARD

local function bridge(b)
    K.joint(b,"Hull")
    M.fair(b,"Carbon",V(0,.349,-.23),3.126,2.017,3.327,nil,-.139,.071,.689,36)
    K.milled(b,"Alloy",V(0,.38,1.21),1.99,1.692,1.29,.334,Q(-8,0,0))
    ring(b,"Ember",V(0,-.562,-.262),.901,.044,48)
    ring(b,"Chrome",V(0,-.609,-.262),.89,.059,48)
    for s=-1,1,2 do
        local p=V(.719*s,.581,1.775)
        ring(b,"Zest",p,.392,.033,32,f)
        M.fair(b,"Nacre",V(.764*s,1.274,.755),1.025,.573,1.97,Q(15,0,-s*18),.15,.091,.678,24,S.milk)
        for j=0,4 do
            local h=j*.133
            K.cable(b,"Hose",{V(.352*s,-.194+h,1.673),V(1.31*s,-.369+h,1.496),
                V(2.06*s,.168+h,.231),V(1.813*s,h,-1.037),V(.642*s,-.268+h,-1.594)},.089,32,9)
        end
        M.fair(b,"Jet",V(1.143*s,.421,.472),1.092,1.33,1.997,Q(-16,0,0),.131,.034)
        M.jack(b,V(.692*s,-.171,1.768),p+V(.371*s,.062,.017),.089)
        S.press(b,"Nacre",function(u,v)
            local a=.143+1.196*u
            return V(s*(.063+.877*v+.161*sin(pi*u)),1.543-.462*v+.24*sin(2.9*u)-.054*u,
                .71+a+.099*sin(v*pi)-.331*v)
        end,up,.029)
    end
    for j=-1,1 do
        local center=j==0
        local r=center and .283 or .223
        local p=V(.623*j,center and 1.148 or .75,center and 1.891 or 1.87)
        pipe(b,"Carbon",p-f*.602,p,r*1.46,12,r*1.319)
        ring(b,"Alloy",p,r*1.186,r*.178,32,f)
        pipe(b,"Zest",p,p+f*.103,r*1.173,32,r)
        K.oval(b,"Oculus",p+f*.104,r*.923,r*.923,r*.47,nil,nil,32)
        ring(b,"Zest",p+f*.119,r*.947,r*.092,36,f)
        ring(b,"Hose",p+f*.196,r*.725,r*.029,36,f)
        for i=0,7 do
            local rot=Q(45*i,f)
            trace(b,"Zest",function(t)
                return p+rot*V(0,r*t,.101+r*.49*cos(pi*.5*t))
            end,.018,10)
        end
        S.stud(b,p+f*(.115+r*.47),f,.048)
    end
end

local function shoulder(b,s)
    local side=V.RIGHT*s
    local axis=V(.819*s,-.087,.567):Normalized()
    local p=V(3.03*s,.768,1.041)
    K.strut(b,"Alloy",V(1.053*s,.672,-.235),p,.578,.678,.163)
    S.winchingDrum(b,p,axis,.641,1.362)
    local boss=p+axis*.31
    for j=-1,1,2 do
        local lug=p+V(j*.425*s,-.482,.648-.173*j)
        M.jack(b,boss,lug,.094)
        S.stud(b,lug,axis,.107)
        K.strut(b,"Alloy",lug,lug-axis*.88,.193,.194,.052)
        local stay=p-axis*.78+side*(j*.433)
        M.jack(b,stay,stay+up*.819,.144)
        K.cable(b,"Carbon",{lug,stay+side*(.39*j),stay+up*.75},.12,24,9)
    end
    -- The visor wraps over the drum, leaving the spindle and the removable
    -- inner shield accessible. The leading lip is a separate pressing.
    local function shell(u,v)
        local a=-1.127+2.993*u+.318*v*u^3
        local r=1.123+.088*sin(v*pi)-.196*(1.-v)^3
        return V(s*(2.185+r*sin(a)+.409*v),.677+r*cos(a)+.048*sin(v*pi)-.073*v,
            -1.598+2.943*v+.412*sin(u*pi)-.251*u*u)
    end
    S.press(b,"Nacre",shell,up+side,.038)
    local function lip(u,v)
        local a=.19+.806*u
        local k=.763+.237*v
        return shell(a,k)+V(.114*s*sin(a*2.9-1),.081-.134*v*u^3,.227*v)
    end
    S.press(b,"Nacre",lip,up+side,.025)
    trace(b,"Nacre",function(t) return lip(.798+.199*t,.851)+side*.031 end,.043,14,S.red)
    S.brand(b,function(u,v) return shell(.32+.408*u,.292+.426*v)+up*.034 end,.031)
    for j=0,2 do
        local q=V(s*(1.648+.254*j),.326,-1.637)
        M.jack(b,q,q+V(.229*s,.813,.238),.138)
        ring(b,"Zest",q,.139,.024,20)
    end
end

local function flywheel(b)
    K.joint(b,"Skull")
    b:Push(V.ZERO,Q.IDENTITY,V(.847,.847,1))
    local p=f*.907
    pipe(b,"Alloy",f*.016,p,.713,48,.659)
    for i=1,5 do ring(b,"Hose",f*(.31+.105*i),.701,.047,40,f) end
    pipe(b,"Carbon",p,p+f*.048,.629,48)
    ring(b,"Zest",p+f*.148,.749,.081,64,f)
    ring(b,"Zest",p+f*.216,.752,.035,64,f)
    for i=0,5 do
        local rot=Q(60*i,f)
        K.box(b,"Zest",p+rot*V(0,.449,.143),.112,.548,.116,.024,rot)
        K.box(b,"Alloy",p+rot*V(0,.432,.201),.046,.414,.015,.005,rot)
        for j=0,2 do
            local pt=p+Q(60*i+20*j,f)*V(0,.748,.226)
            pipe(b,"Alloy",pt,pt+f*.031,.021,6)
        end
    end
    pipe(b,"Zest",p,p+f*.312,.252,32,.179)
    ring(b,"Chrome",p+f*.275,.189,.021,32,f)
    S.stud(b,p+f*.31,f,.128)
    b:Pop()
end

-- The curved hatch surround travels with the seal. Its outer ears take the
-- knocks, leaving the centre free for the live pressure indicator.
local function hatch(b,i,part)
    K.joint(b,"Plate"..i)
    b:Push(V.ZERO,Q.IDENTITY,V.ONE*part[4])
    for s=-1,1,2 do
        local function rim(u,v)
            local a=.064+2.192*v
            return V(s*(.296+.134*sin(a)-.111*u^5),-.38+.817*u+.041*sin(a),
                .037+.197*cos(a)+.117*u^4-.158*(1.-u)^4)
        end
        S.press(b,"Nacre",rim,f+V.RIGHT*s,.014)
        trace(b,"Nacre",function(t) return rim(.17+.197*t,.123)+f*.014 end,.019,10,S.red)
        M.jack(b,rim(.32,.61),rim(.77,.58),.029)
    end
    S.press(b,"Nacre",function(u,v)
        local x=2*u-1
        return V(x*(.374-.063*v),.379+.123*sin(pi*v)-.042*x*x,
            -.331+.589*v+.131*(1.-x*x))
    end,up+f,.015)
    b:Pop()
end

local function boiler(b)
    K.joint(b,"Mantle")
    local p=V(0,.204,-.567)
    pipe(b,"Alloy",p-f*1.29,p+f*1.29,.878,40)
    for j=0,3 do ring(b,"Zest",p+f*(.631*j-1.171),.884,.064,44,f) end
    for j=0,6 do
        K.milled(b,"Jet",V(0,.803-.082*j,-1.888),1.317,.145,.378,.061,Q(36,0,0))
    end
    for s=-1,1,2 do
        K.joint(b,s==1 and "RuffR" or "RuffL")
        M.hub(b,V.ZERO,s,.339,.665,true)
        for j=0,1 do
            local top=spec.funnel(s,j)
            local r=j==0 and .422 or .346
            local base=top-up*top.y
            local function at(t) return base+up*(top.y*t) end
            K.strut(b,"Alloy",V.ZERO,base,.509,.596,.091)
            pipe(b,"Carbon",base,at(.39),r*1.11,32)
            for k=1,4 do ring(b,"Hose",at(.088*k),r*1.081,.056,36) end
            local levels={.353,.557,.683,.989}
            for k=1,3 do
                K.add(b,"Nacre",CylinderGeometry(r,r,top.y*(levels[k+1]-levels[k]),40),
                    at((levels[k+1]+levels[k])*.5),nil,k==2 and S.milk or S.red)
            end
            for _,t in ipairs({.302,.396,.924,.984}) do
                ring(b,t==.396 and "Alloy" or "Zest",at(t),1.037*r,.058,40)
            end
            pipe(b,"Carbon",at(.98),top,r*.91,36)
            ring(b,"Ember",top,.741*r,.018,36)
            for i=0,11 do
                local d=Q(i*30,up)*f
                S.stud(b,at(.361)+d*r*1.095,d,.036)
                S.stud(b,at(.92)+d*r*1.054,d,.026)
                if i%3==0 then pipe(b,"Alloy",at(.389)+d*r,at(.924)+d*r,.021,8) end
            end
        end
    end
end

local function leg(b,i,l)
    local s,u,v=l.s,l.upper,l.lower
    local rot=Q(0,s*(90-39*l.tier),0)
    local d,front=rot*V.RIGHT,rot*f
    K.joint(b,"Hip"..i)
    M.hub(b,V.ZERO,s,.392,.632)
    K.strut(b,"Carbon",V.ZERO,u,.514,.484,.11)
    for j=-1,1,2 do
        M.jack(b,d*(.276*j),u+d*(.25*j),.145)
        K.cable(b,"Hose",{d*(.22*j),u*.62+d*(.233*j)+up*.415,u},.086,18,8)
    end
    K.joint(b,"Knee"..i)
    pipe(b,"Carbon",-d*.499,d*.499,.391,28)
    for j=-1,1,2 do
        local a=d*j
        ring(b,"Zest",a*.501,.314,.037,32,a)
        S.stud(b,a*.479,a,.174)
        local offset=d*j*.204
        pipe(b,"Chrome",offset,v+offset*.813,.142,24)
        for _,h in ipairs({.115,.636,.887}) do
            local c=v*h+offset*(1.-.187*h)
            local dir=v:Normalized()
            pipe(b,"Alloy",c-dir*.062,c+dir*.065,.176,18)
            ring(b,"Zest",c+dir*.047,.169,.029,24,dir)
        end
        M.jack(b,offset-front*.257,v+offset*.76-front*.163,.113)
    end
    local function hood(u,h)
        local a=(h-.5)*2.887
        return v*(u*.31-.078)+front*(.559*cos(a)-.184*(1-u)^3)+d*(.548*sin(a))+up*(.376*(1-u)^2+.078*sin(u*pi))
    end
    S.press(b,"Nacre",hood,front+up,.026)
    if i<3 then S.brand(b,function(t,h) return hood(.157+.61*t,.216+.568*h)+front*.023 end,.019) end
    K.milled(b,"Carbon",v*.812,.633,.615,.621,.126,rot)
    K.joint(b,"Hoof"..i)
    M.hub(b,V.ZERO,s,.273,.558)
    pipe(b,"Hose",-up*.267,up*.096,.458,16,.324)
    for j=0,7 do
        local q=rot*Q(j*45,up)
        local g=ChamferBoxGeometry(.298,.337,.371,.067)
        g:Deform(function(x,y,z) return x*(1-.78*y+.719*z),y,z-.477*y end)
        K.add(b,"Alloy",g:ComputeVertexNormals(),q*V(0,-.094,.413),q)
    end
    for j=0,2 do
        S.press(b,"Nacre",function(u,h)
            local a=2*pi*(j+u*.985)/3
            return V(sin(a),0,cos(a))*(.307+.279*h+.046*sin(h*pi))+up*(.457-.371*h+.054*sin(u*pi))
        end,up,.023)
    end
    ring(b,"Zest",up*.423,.326,.038,32)
end

return function()
    local b=K.new()
    b:Bone("Hull",nil,spec.root)
    b:Bone("Skull","Hull",V(0,.013,1.358))
    b:Bone("Mantle","Hull",V(0,1.156,-.48))
    b:Bone("RuffR","Mantle",V(.778,.54,-.017))
    b:Bone("RuffL","Mantle",V(-.778,.54,-.017))
    for i,l in ipairs(spec.legs) do
        b:Bone("Hip"..i,"Hull",l.hip)
        b:Bone("Knee"..i,"Hip"..i,l.upper)
        b:Bone("Hoof"..i,"Knee"..i,l.lower)
    end
    M.joints(b,spec.plates)
    bridge(b)
    for s=-1,1,2 do shoulder(b,s) end
    flywheel(b)
    boiler(b)
    for i,l in ipairs(spec.legs) do leg(b,i,l) end
    K.joint(b,"Mantle")
    ring(b,"Cerulean",V(0,.204,-1.87),.783,.018,40,f)
    M.cells(b,spec.plates)
    for i,part in ipairs(spec.plates) do hatch(b,i,part) end
    return M.skin(b,"Keeper")
end
