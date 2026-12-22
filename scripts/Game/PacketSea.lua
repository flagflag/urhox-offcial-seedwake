-- Local visual interaction only. No edits to the FFT or WaterWorld queries.
local V,V4=Vector3,Vector4
local min,max,abs,exp=math.min,math.max,math.abs,math.exp
local dx=112./512.
local names={"a","b","c"}
local function snap(v) return math.floor(v/dx+.5)*dx end
local function clamp(v,a,b) return min(b,max(a,v)) end
local function set(m,key,value) m:SetShaderParameter(key,Variant(value)) end

-- Fixed bindings in both directions. Each dispatch sees the preceding complete state.
local function create()
    assert(graphics:GetComputeShaderSupport(),"compute unavailable")
    local pair={}
    for i=1,2 do
        local cs=ComputeDispatch:new()
        assert(cs:SetShader("Shaders/BLGL/PacketSeaCS.shader"),cs:GetLastError())
        pair[i]={cs=cs,air=assert(cs:CreateImage2D("new_air",512,512),cs:GetLastError()),
            flow=assert(cs:CreateImage2D("new_flow",512,512),cs:GetLastError())}
    end
    for i,p in ipairs(pair) do
        local other=pair[3-i]
        assert(p.cs:SetTexture("old_air",other.air),p.cs:GetLastError())
        assert(p.cs:SetTexture("old_flow",other.flow),p.cs:GetLastError())
    end
    return pair
end

local P={}
P.__index=P
---@param scene Scene
---@param boats Node[]
function P.new(scene,boats)
    local hulls={}
    for i,boat in ipairs(boats) do
        local model=boat:GetComponent("StaticModel")
        -- Nacre is also used by buildings and mounts. Only the cutter slot gets wet.
        hulls[i]=model:GetMaterial(0):Clone()
        model:SetMaterial(0,hulls[i])
    end
    local rig=boats[1]:GetChild("RedRig"):GetComponent("StaticModel")
    return setmetatable({hulls=hulls,sail=rig:GetMaterial(3),scene=scene,
        water=scene:GetChild("Sea"):GetComponent("StaticModel").material,
        mist=cache:GetResource("CascadeParticleSystem","Effects/PacketMist.effect"),
        source={},index=1},P)
end
function P:reset()
    self.last,self.live,self.origin=nil,nil,nil
    self.source={}
    set(self.water,"packet_grid",V4.ZERO)
end

-- Take the velocity of the actual waterline, including rotation about the centre.
-- A heaving boat at anchor cannot start a wake.
function P:contact(i,boat,axis,a,b,now,wind)
    local scale=boat.scale.x
    local f=axis:Normalized()
    local right=V(f.z,0,-f.x)
    local center=boat.position
    local old=self.source[i]
    local dt=old and now-old.time or 0.
    local relative,turn,gain=0.,0.,0.
    local nextDrop=now
    local valid=a:IsValid() and b:IsValid()
    local y1=valid and a.position.y or center.y
    local y2=valid and b.position.y or center.y
    local gradient=(y2-y1)/axis.length
    local draft=clamp(1.42+gradient*.9,1.18,1.68)
    if old and old.valid and valid and dt>0. and dt<=.3 then
        local delta=center-old.center
        local motion=V(delta.x,0.,delta.z)
        if motion.length<=dt*9.+.025 and f:DotProduct(old.f)>.92 then
            local speed=motion.length/dt
            local current=b.hasVelocity and b.velocity or V.ZERO
            relative=clamp(speed-current:DotProduct(f)*.33,0.,6.)
            turn=clamp((motion+(f-old.f)*(7.6*scale)):DotProduct(right)/(dt*3.),-1.,1.)
            local pressure=clamp((speed-.106)/.93,0.,1.)*clamp(relative/4.18,0.,1.14)
            gain=old.gain+(pressure-old.gain)*(1.-exp(-dt*8.7))
            nextDrop=old.nextDrop
        elseif i==1 then self.origin=nil end
    elseif old and dt==0. then return end
    local src={center=center,f=f,time=now,valid=valid,gain=gain,
        keel=V4(center.x,center.z,f.x,f.z),drive=V4(scale,gain,turn,draft),nextDrop=nextDrop}
    self.source[i]=src
    -- Surface plane through the same two samples as the pitch controller.
    set(self.hulls[i],"packet_plane",V4(f.x*gradient,f.z*gradient,
        center.y-gradient*(center.x*f.x+center.z*f.z),scale))
    set(self.hulls[i],"packet_speed",gain)
    if gain>.27 and now>=nextDrop and self.mist then
        local breeze=V(.951,0,-.309)*wind
        for side=-1,1,2 do
            local strength=gain*(1.+.21*turn*side)
            local jet=right*(side*(.62+relative*.42))+f*(relative*.43)+breeze*.107
            local yaw=math.deg(math.atan(jet.x,jet.z))
            local start=center+(f*7.11+right*(side*.86))*scale+V.UP*(gradient*7.11+.31*strength)*scale
            local size=scale*(.34+.85*strength)
            CascadeParticle.SpawnEmitterAtLocation(self.scene,self.mist,start,Quaternion(yaw,V.UP),
                V(size,size,size*clamp(jet.length/2.1,.52,1.55)),true,CASCADE_POOL_AUTO_RELEASE)
        end
        src.nextDrop=now+.052/max(.21,gain*scale)
    end
end

local function step(self,count,now,dt,wind)
    if not self.pair then self.pair=create() end
    local first,last=self.source[1].center,self.source[count].center
    local x,z=snap((first.x+last.x)*.5)-56.,snap((first.z+last.z)*.5)-56.
    -- Move the grid with the formation, never with its heading.
    local n=math.ceil(dt/.06)
    for k=1,n do
        local target=self.pair[self.index]
        local cs=target.cs
        local prev=self.origin
        local function param(key,value)
            assert(cs:SetShaderParameter(key,value),cs:GetLastError())
        end
        param("patch_step",V4(x,z,dt/n,now-dt*(1.-k/n)))
        param("rebase",prev and V4((x-prev.x)/112.,(z-prev.z)/112.,1.,wind) or V4(0,0,0,wind))
        for i,suffix in ipairs(names) do
            local a=i<=count and self.source[i]
            param("keel_"..suffix,a and a.keel or V4.ZERO)
            param("drive_"..suffix,a and a.drive or V4.ZERO)
        end
        assert(cs:DispatchThreads(512,512),cs:GetLastError())
        self.origin={x=x,z=z}
        self.index=3-self.index
    end
    assert(self.water:SetSurfaceTexture("packet_map",self.pair[3-self.index].air),"water sampler")
    set(self.water,"packet_grid",V4(x,z,1./112.,clamp((self.live+18.-now)/3.,0.,1.)))
end

function P:apply(count,trails,wind)
    local now=trails.now
    local dt=self.last and now-self.last or 0.
    self.last=now
    if self.wind~=wind then
        set(self.sail,"canvas_wind",wind)
        self.wind=wind
    end
    if dt<0. or dt>.3 then
        self.origin,self.live=nil,nil
        set(self.water,"packet_grid",V4.ZERO)
    end
    for i=1,count do
        if self.source[i].gain>.003 then self.live=now end
    end
    if not self.live or dt<=0. or dt>.3 then return end
    if now-self.live>=18. then
        self.origin,self.live=nil,nil
        set(self.water,"packet_grid",V4.ZERO)
        return
    end
    if not self.failed then
        local ok,reason=pcall(step,self,count,now,dt,wind)
        if ok then return end
        self.failed=true
        self.pair=nil
        self.origin=nil
        set(self.water,"packet_grid",V4.ZERO)
        print("VH/PACKET analytic fallback "..tostring(reason))
    end
    for i=1,count do
        local a=self.source[i]
        trails:touch(-i,a.center-a.f*(5.7*a.drive.x),a.valid and 1.6*a.drive.x or 0.)
    end
end
return P
