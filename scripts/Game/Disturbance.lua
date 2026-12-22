-- Foam and slopes follow real contacts, in the WaterWorld clock. This is a visual
-- displacement field only. Wave querying, swimming and buoyancy use the FFT surface.
-- The vec4 layout follows examples/32-engine-water, Water/WaterWake.shaderinc.
local max,min=math.max,math.min
local V4=Vector4
local ttl=2.37
local capacity=32

---@class KelvinPoint
---@field x number
---@field z number
---@field t number
---@field k number

---@class KelvinSpan
---@field a KelvinPoint
---@field b KelvinPoint
---@field width number

---@class ArkWakes
---@field material Material
---@field heads table<number,KelvinPoint>
---@field swimmer KelvinSpan[]
---@field debris KelvinSpan[]
---@field buffer VectorBuffer
---@field count integer
---@field fromBody integer
---@field now number
---@field last number
local D={}
D.__index=D

---@param scene Scene
---@return ArkWakes
function D.new(scene)
    local sea=scene:GetChild("Sea"):GetComponent("StaticModel").material
    local self=setmetatable({material=sea,buffer=VectorBuffer(),count=0,fromBody=0,
        heads={},swimmer={},debris={},now=-1.,last=-1.},D)
    self:reset()
    return self
end

function D:reset()
    self.material:SetShaderParameter("wake_count",Variant(0))
    self.count,self.fromBody=0,0
    self.heads,self.swimmer,self.debris={},{},{}
    self.now,self.last=-1.,-1.
end

---@param clock number
function D:begin(clock)
    if self.now>clock then self:reset() end
    self.now=clock
end

-- Zero is the explorer, positive IDs are gate fragments, negative IDs are boats.
-- Breaking contact ends one polyline. Re-entering the water starts a new one.
---@param id integer
---@param p Vector3
---@param immersion number
function D:touch(id,p,immersion)
    if immersion<=.016 then
        self.heads[id]=nil
        return
    end
    local a=self.heads[id]
    local t=self.now
    local body=id==0
    if a then
        local dt=t-a.t
        if dt<(body and .128 or .238) then return end
        local xx,zz=p.x-a.x,p.z-a.z
        local span=xx*xx+zz*zz
        if span<.012 and dt<.49 then return end
        if dt<.59 and span>.012 and span<17.6 then
            local pace=max(0.,min(1.,(math.sqrt(span)/dt-.21)*.382))
            if pace>.019 then
                local gain=pace*immersion*(body and 1.31 or .741)
                local b={x=p.x,z=p.z,t=t,k=gain}
                if a.k==0. then a.k=.817*gain end
                local list=body and self.swimmer or self.debris
                list[#list+1]={a=a,b=b,width=body and .413 or id<0 and .88 or .31}
                if #list>20 then table.remove(list,1) end
                self.heads[id]=b
                return
            end
        end
    end
    self.heads[id]={x=p.x,z=p.z,t=t,k=0.}
end

-- Preserve the swimmer even if every seal fragment lands in the same splash.
-- Each application covers all 49 sea tiles which share the same material.
function D:apply()
    local n=#self.swimmer+#self.debris
    if n==0 and self.count==0 then return end
    local t=self.now
    if t-self.last<.014 then return end
    self.last=t
    local buffer=self.buffer
    buffer:Clear()
    local x0,z0,x1,z1=math.huge,math.huge,-math.huge,-math.huge
    local function put(p)
        local age=t-p.t
        local decay=min(1.,max(0.,(ttl-age)*.952))
        buffer:WriteVector4(V4(p.x,p.z,age,p.k*decay))
        x0,z0=min(x0,p.x),min(z0,p.z)
        x1,z1=max(x1,p.x),max(z1,p.z)
    end
    local count=0
    local function group(list)
        while #list>0 and t-list[1].a.t>=ttl do table.remove(list,1) end
        for i=#list,1,-1 do
            if count>=capacity then break end
            local span=list[i]
            put(span.a)
            put(span.b)
            buffer:WriteVector4(V4(span.width,0.,0.,0.))
            count=count+1
        end
    end
    group(self.swimmer)
    self.fromBody=count
    group(self.debris)
    local mat=self.material
    if count>0 then
        for i=1,(capacity-count)*3 do buffer:WriteVector4(V4.ZERO) end
        mat:SetShaderParameter("wake_segments",Variant(buffer))
        mat:SetShaderParameter("wake_bounds",Variant(V4(x0-9.,z0-9.,x1+9.,z1+9.)))
    end
    if count~=self.count then mat:SetShaderParameter("wake_count",Variant(count)) end
    self.count=count
end

return D
