-- Dies in joint space. Armoured panels and their return lips, fasteners and
-- registration marks all follow the same camber, including on mirrored parts.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local pi,sin,cos=math.pi,math.sin,math.cos
local S={milk=Color(.73,.837,1),red=Color(.74,.057,.033),pine=Color(.068,.165,.178)}

function S.trace(b,key,at,r,n,tint)
    local p={}
    for i=0,n do p[#p+1]=at(i/n) end
    K.add(b,key,TubeGeometry(p,n,r,6),V.ZERO,nil,tint)
end

---@param p Vector3
---@param n Vector3
function S.stud(b,p,n,r)
    K.pipe(b,"Hose",p-n*r*.48,p+n*r*.24,r*1.28,12)
    K.pipe(b,"Zest",p+n*r*.2,p+n*r*.58,r,12,.88*r)
    K.pipe(b,"Alloy",p+n*r*.55,p+n*r*.71,r*.52,6)
end

-- PlaneGeometry faces -Z. Derive the winding from the outer face, not the
-- animal's side: on a hook the same die can face up, forward or outboard.
---@param out Vector3
function S.press(b,key,die,out,r,tint)
    local function normal(u,v)
        local along=die(u+.002,v)-die(u-.002,v)
        local cross=die(u,v+.002)-die(u,v-.002)
        return cross:CrossProduct(along):Normalized()
    end
    local wind=normal(.5,.5):DotProduct(out)>0 and 1 or -1
    local p=die(0,0)
    for face=-1,1,2 do
        local g=PlaneGeometry(1,1,16,10)
        -- Bake a narrow dirt trap immediately inside the rolled metal seam.
        for _,dir in ipairs({V.RIGHT,-V.RIGHT,V.UP,-V.UP}) do
            g:ApplyGradientColor{axis=dir,from=.399,to=.5,colorTo=Color(.51,.405,.328)}
        end
        g:Deform(function(x,y)
            local u,v=.5+x*wind*face,.5+y
            return die(u,v)+normal(u,v)*(wind*face*r*.72)
        end)
        g:ComputeVertexNormals():ScaleUVToMeters(1.06):TransformUV(Vector2.ONE,Vector2(p.x+.43*p.z,p.y-.37*p.z))
        local paint=tint or (key=="Nacre" and S.milk or Color.WHITE)
        b:Add(face==1 and key or "Alloy",g,{bone=b.boundJoint,color=face==1 and paint or Color.WHITE})
    end
    for i=0,1 do
        S.trace(b,"Zest",function(t) return die(t,i) end,r,18)
        S.trace(b,"Zest",function(t) return die(i,t) end,r,12)
        for _,u in ipairs({.123,.872}) do
            local v=.137+i*.726
            S.stud(b,die(u,v),normal(u,v)*wind,1.91*r)
        end
    end
end

-- Split-ring pennant painted on the enamel, away from the detachable ID tags.
function S.brand(b,die,r)
    S.trace(b,"Nacre",function(t) return die(.5+.138*cos(2*pi*t),.5+.218*sin(2*pi*t)) end,r,30,S.red)
    S.trace(b,"Nacre",function(t) return die(.253+.494*t,.46+.08*t) end,r,12,S.red)
end

-- A single continuous cable laid between two bronze flanges. The spindle
-- projects through the end nearest the linkage; its collar is recessed.
---@param p Vector3
---@param axis Vector3
function S.winchingDrum(b,p,axis,r,length)
    local rot=Q(V.FORWARD,axis)
    K.pipe(b,"Carbon",p-axis*length,p,r*.91,28)
    S.trace(b,"Hose",function(t)
        local a=t*pi*15
        return p+rot*V(r*.92*cos(a),r*.92*sin(a),length*(t*.924-.962))
    end,.064*length,168)
    for j=0,1 do
        local c=p-axis*(j*length)
        K.pipe(b,"Alloy",c-axis*r*.074,c+axis*r*.074,r*1.09,32)
        K.ring(b,"Zest",c+axis*r*.06,r*1.03,r*.062,36,axis)
    end
    K.pipe(b,"Zest",p,p+axis*r*.23,r*.82,32,r*.67)
    K.pipe(b,"Carbon",p+axis*r*.22,p+axis*r*.29,r*.58,24)
    K.ring(b,"Chrome",p+axis*r*.3,r*.473,r*.04,32,axis)
    S.stud(b,p+axis*r*.31,axis,r*.315)
    for j=1,10 do
        local at=p+rot*V(.905*r*sin(j*pi/5),.905*r*cos(j*pi/5),.08*r)
        K.pipe(b,"Zest",at,at+axis*r*.062,r*.056,6)
    end
end

-- Alpha selects the cutting pattern in Trawl.shader: scarlet ear, main wing,
-- plain steering vane. Do not scale these UVs to metres like a metal panel.
function S.canvas(b,at,pattern,cols,rows)
    local g=PlaneGeometry(1,1,cols,rows)
    g:Deform(function(x,y) return at(.5+x,.5+y) end)
    b:Add("Trawl",g:ComputeVertexNormals(),{bone=b.boundJoint,color=Color(1,1,1,pattern)})
end
return S
