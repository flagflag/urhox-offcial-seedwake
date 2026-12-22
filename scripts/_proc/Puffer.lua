-- 绽栗. UV tiles select the linkage and finish in Puffer.shader. Each petal
-- and its fittings share the same meridian, stored in the vertex colour.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local sin,cos,pi=math.sin,math.cos,math.pi
local seal,lining,ivory,brass,steel,lens,lamp,blush,foil,mouth=0,1,2,3,4,5,6,7,8,9

local function skin()
    local b=K.new()
    local function add(rig,finish,g,p,q,axis)
        g:TransformUV(Vector2(.78,.78),Vector2(rig*2+.11,finish*2+.11))
        local tint=axis and Color(.5+.5*axis.x,.5+.5*axis.y,.5+.5*axis.z) or Color.WHITE
        b:Push(p or V.ZERO,q):Add("Puffer",g,{color=tint}):Pop()
    end
    local function turn(rig,finish,p,d,section,n)
        local path={}
        for _,v in ipairs(section) do path[#path+1]=Vector2(v[1],v[2]) end
        add(rig,finish,LatheGeometry(path,n or 24),p,Q(V.UP,d),d)
    end
    local function hull(d) return V(d.x*.242,d.y*.22,d.z*.281) end
    add(0,seal,SphereGeometry(1,80,48):Scale(.242,.22,.281))

    -- A rolled, double-skinned leaf, narrow at the crown and swept back
    -- beside the eye ports. Leave a channel on each side for the pantograph.
    for j=0,9 do
        local a=j*pi/5
        local axis=V(sin(a),cos(a),0)
        local flank=math.abs(axis.x)>.9
        local function leaf(x,t,depth)
            local width=flank and .27 or .322
            local angle=a+x*width*(1.-.62*t^5-.23*(1.-t)^5)
            local start=.275+.717*sin(angle)^2+.126*x*x
            local u=start+(2.645-start-.219*x*x)*t
            local d=V(sin(angle)*sin(u),cos(angle)*sin(u),cos(u))
            return hull(d)*(1.067+.018*(1.-x*x)+depth),d
        end
        for face=-1,1,2 do
            local plate=PlaneGeometry(1,1,8,20)
            plate:Deform(function(x,y)
                local p=leaf(x*2*face,.5-y,.012*face)
                return p
            end)
            add(1,face==1 and ivory or lining,plate:ComputeVertexNormals(),nil,nil,axis)
        end
        for s=-1,1,2 do
            local path={}
            for i=0,20 do path[#path+1]=leaf(s,i/20,0) end
            add(1,brass,TubeGeometry(path,20,.0036,5),nil,nil,axis)
            local rim={}
            for i=0,8 do rim[#rim+1]=leaf(i*.25-1,.5+.5*s,0) end
            add(1,brass,TubeGeometry(rim,8,.0035,5),nil,nil,axis)
        end
        local foot,d=leaf(0,.46,.012)
        add(1,steel,CylinderGeometry(.023,.011,.063,10),foot-d*.031,Q(V.UP,d),axis)
        add(1,steel,CylinderGeometry(.015,.019,.008,12),foot,Q(V.UP,d),axis)
        add(1,brass,SphereGeometry(1,12,6):Scale(.015,.01,.015),foot+d*.004,Q(V.UP,d),axis)
    end

    -- Pleats and the rolled hem follow the same fan both at the tail and
    -- at the side pivots. The UV runs from the hinge to the ivory border.
    local function fan(rig,s)
        local g=PlaneGeometry(1,1,24,6)
        g:Deform(function(x,y)
            local a=x*1.78
            local u=y+.5
            local rib=cos(x*24*pi)
            local r=.014+u*(.159+.003*rib)
            local fold=.012*rib*u
            if rig==10 then return fold,r*sin(a),-.344-r*cos(a) end
            return s*(.266+r*cos(a)),r*sin(a),.062-.41*r+fold
        end)
        add(rig,foil,g:ComputeVertexNormals())
    end

    for s=-1,1,2 do
        local side=V.RIGHT*s
        for sign=-1,1,2 do
            local last
            for i=0,4 do
                local u=.875+.371*i
                local a=pi*.5*s+sign*(i%2==0 and .31 or .102)
                local d=V(sin(a)*sin(u),cos(a)*sin(u),cos(u))
                local p=hull(d)*1.043
                if last then
                    local link=p-last
                    add(2,brass,ChamferBoxGeometry(.021,.011,link:Length(),.003),
                        (p+last)*.5,Q(V.FORWARD,link:Normalized()),side)
                end
                turn(2,steel,p,d,{{.021,-.023},{.021,.002},{.017,.008},{0,.008}},12)
                turn(2,brass,p,d,{{.014,.006},{.014,.012},{.01,.015},{0,.015}},12)
                last=p
            end
        end
        local eye=V(.122*s,.034,.238)
        local yaw=Q(0,32*s,0)
        local gaze=yaw*V.FORWARD
        turn(4,seal,eye,gaze,{{.097,-.059},{.097,-.013},{.089,.004},{.079,.021},{.071,.021}},32)
        turn(4,brass,eye,gaze,{{.089,-.001},{.091,.008},{.085,.021},{.076,.024},{.072,.019}},36)
        turn(4,steel,eye,gaze,{{.076,.016},{.077,.026},{.072,.031},{.066,.027}},32)
        add(4,lens,SphereGeometry(1,32,20):Scale(.071,.071,.036),eye+gaze*.016,yaw)
        for k=0,5 do
            local at=eye+yaw*Q(k*60,V.FORWARD)*V.UP*.082+gaze*.023
            add(4,steel,CylinderGeometry(.004,.004,.005,6),at,Q(V.UP,gaze))
        end
        -- A visor rotates around the port, like an eyebrow.
        local visor=BoxGeometry(2,2,2,16,2,3)
        visor:Deform(function(x,y,z)
            local a=x*(.88-.09*z-.04*y*y)
            local r=.09+.008*y+.004*z
            return r*sin(a),r*cos(a),.011+.028*z-.014*x*x
        end)
        visor:ComputeVertexNormals()
        add(11,brass,visor,eye,yaw)
        -- Slotted cheek lights inset below the glass ports.
        for j=-1,1 do
            local d=V(s*(.51+.067*j),-.332+.015*j,.795):Normalized()
            add(5,blush,SphereGeometry(1,8,6):Scale(.005,.014,.007),hull(d),Q(V.FORWARD,d)*Q(0,0,-21*s),d)
        end

        local pin=V(.237*s,0,.062)
        turn(6,steel,pin,side,{{.049,-.037},{.046,.007},{.031,.023},{.018,.052}},18)
        turn(6,brass,pin,side,{{.041,.014},{.04,.023},{.027,.034},{.027,.047},{.016,.055}},18)
        turn(6,steel,pin,side,{{.021,.037},{.022,.041},{.019,.043},{.017,.058},{0,.058}},16)
        fan(7,s)
    end
    local lip=V(0,-.032,.275)
    turn(8,brass,lip,V.FORWARD,{{.046,-.018},{.044,.007},{.035,.022},{.024,.019}},24)
    add(8,brass,TorusGeometry(.031,.008,8,28),lip+V.FORWARD*.022)
    turn(8,brass,lip,V.FORWARD,{{.026,.018},{.025,.024},{0,.024}},24)
    for i=0,6 do
        local p=lip+V.FORWARD*.024+Q(60*i,V.FORWARD)*V.UP*(i==0 and 0 or .015)
        add(8,mouth,SphereGeometry(1,10,6):Scale(.006,.006,.002),p)
    end

    -- A spring-mounted float doubles as the warning beacon.
    local socket=V(0,.216,.046)
    turn(9,steel,socket,V.UP,{{.055,-.028},{.05,.019},{.035,.028},{.013,.028}},20)
    turn(9,brass,socket,V.UP,{{.041,.023},{.04,.033},{.021,.033},{.012,.029}},20)
    turn(9,steel,socket,V.UP,{{.011,.017},{.011,.04},{.009,.111},{.027,.119},{.03,.132}},12)
    local coil={}
    for i=0,48 do coil[#coil+1]=V(.016*sin(i*pi/6),.033+i*.00145,.016*cos(i*pi/6)) end
    add(9,brass,TubeGeometry(coil,48,.003,5),socket)
    add(9,lamp,SphereGeometry(.043,20,14),socket+V.UP*.147)
    turn(9,steel,socket,V.UP,{{.012,.101},{.024,.106},{.042,.121},{.042,.127},{.036,.127}},20)
    turn(9,brass,socket,V.UP,{{.036,.127},{.043,.127},{.042,.132},{.038,.132}},20)
    turn(9,brass,socket,V.UP,{{.028,.179},{.028,.183},{.013,.19},{0,.191}},20)
    add(9,brass,TorusGeometry(.044,.003,6,24),socket+V.UP*.147,Q(90,V.RIGHT))
    for i=0,5 do
        local rail={V(0,.121,.038),V(0,.148,.045),V(0,.182,.028)}
        add(9,brass,TubeGeometry(rail,8,.0025,5),socket,Q(0,30+60*i,0))
    end

    local stern=V(0,0,-.251)
    turn(10,steel,stern,-V.FORWARD,{{.112,-.041},{.108,0},{.066,.042},{.031,.053},{.024,.105}},24)
    turn(10,brass,stern,-V.FORWARD,{{.078,.027},{.079,.038},{.057,.048},{.035,.048}},24)
    fan(10,0)
    local asset=b:Build()
    assert(#asset.models==1)
    local entry=asset.models[1]
    K.trimPoles(entry.model:GetGeometry(0,0))
    -- Include the open petals, mast and tail through the pressure overshoot.
    entry.model.boundingBox=BoundingBox(V(-.75,-.72,-.8),V(.75,.74,.56))
    assert(entry.model:Save(K.root.."Models/Puffer.mdl"))
    entry.model=assert(cache:GetResource("Model","Models/Puffer.mdl"))
    K.count=K.count+1
    return asset
end

-- Stagger the nurseries along the two survey routes, outside the glasshouse and
-- along both return passages. Leave a clear corridor above and below each shoal.
local shoals={
    {-28.9,-5.29,5.67,5}, {-36.8,-8.43,10.3,6}, {-21.4,-7.16,10.84,5},
    {-35.7,-7.24,18.1,5}, {-29.83,-5.76,23.4,7}, {-15.21,-6.46,25.63,6},
    {-26.55,-13.87,16.82,5}, {-20.03,-8.44,35.48,4}, {-40.47,-8.12,30.36,6},
    -- Clear the clerestory and the submerged pier cylinders on both aisles.
    {-20.28,-8.28,71.65,6}, {-31.85,-7.19,77.51,5}, {-14.38,-8.52,90.17,7},
    {-34.21,-8.23,91.63,6}, {-23.39,-8.51,110.31,5}, {-25.31,-8.31,132.18,5},
}

return function(scene)
    local asset=skin()
    local root=scene:CreateChild("Chestnuts")
    local rand=K.stream(7801)
    for i,p in ipairs(shoals) do
        for j=1,p[4] do
            local side=j%2==0 and 1 or -1
            local row=j//2
            local spread=j==1 and 0. or rand(.98,1.47)*side
            local at=V(p[1]+spread*(1.+.62*sin(2.84*row+i)),p[2]+(j==1 and 0. or rand(-.79,.88)),
                p[3]+row*1.32+spread*.27)
            local size=j==1 and 1.22 or rand(.69,1.06)
            local n=K.attach(root,asset,"Nut"..i.."_"..j,at,Q(0,173+rand(-52,52),0),V.ONE*size)
            local m=n:GetComponent("StaticModel")
            m.viewMask,m.castShadows,m.drawDistance,m.shadowDistance=1,true,63,34
        end
    end
end
