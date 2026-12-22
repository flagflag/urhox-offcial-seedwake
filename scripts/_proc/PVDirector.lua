-- This director runs inside the same stage and deferred viewport as interactive play.
local V,Q=Vector3,Quaternion
local Meadow=require "Game.Meadow"
local Finish=require "Game.Finish"
local UI=require "urhox-libs/UI"
local Flight=require "_proc.Flight"
local Actors=require "_proc.Blocking"
local dt=1./60
---@class PVDirector
---@field scene Scene
---@field weather ArkWeather
---@field network SignalNetwork
---@field hero ExpeditionPose
---@field herd WildMachine[]
---@field screen SeedTransmission
---@field camera Camera
---@field reader Image
---@field folder string
---@field counter integer
---@field index integer
---@field count integer
---@field limit integer
---@field width integer
---@field height integer
---@field done boolean
---@field active boolean
---@field options any
---@field report any
---@field overlay any
---@field start integer
---@field shot integer
---@field frame integer
---@field cast ArkSession
---@field step integer
---@field last integer
---@field marks integer
---@field sync integer
---@field queue table<number,integer>
---@field edge Light
---@field bounce Light
---@field lens DepthOfField
---@field bloomSpread number
---@field point Node
local M={}
M.__index=M

---@param scene Scene
---@param w ArkWeather
---@param n SignalNetwork
---@param hero ExpeditionPose
---@param herd WildMachine[]
---@param screen SeedTransmission
function M.new(scene,w,n,hero,herd,screen,opt,report)
    engine.minFps=60
    engine.maxFps=60
    renderer:SetVolumetricFogQuality(VOLUMETRIC_FOG_QUALITY_ULTRA)
    w.zone.ssrQuality=4
    w.zone.ssgiQuality=3
    w:exposure(true)
    scene.updateEnabled=false
    local self=setmetatable({
        scene=scene,weather=w,network=n,hero=hero,herd=herd,screen=screen,camera=w.camera,
        reader=Image:new(),width=math.floor(graphics.width),height=math.floor(graphics.height),
        folder=opt.director,counter=0,index=-1,count=0,limit=tonumber(opt.stop) or 4500,done=false,
        active=false,options=opt,report=report,
        shot=math.floor(tonumber(opt.first) or 0),frame=-106,step=math.floor(tonumber(opt.skip) or 1),
        last=math.floor(tonumber(opt.last) or #Flight.lengths),queue={},sync=0,marks=0
    },M)
    report(string.format("VH/CINEMA resolution=%dx%d pipeline=DeferredDesktop step=1/60s ultra=%s ssr=%d ssgi=%d",
        self.width,self.height,tostring(renderer:GetVolumetricFogQuality()==VOLUMETRIC_FOG_QUALITY_ULTRA),
        w.zone.ssrQuality,w.zone.ssgiQuality))
    assert(w.zone.ssrEnabled and w.zone.ssgiEnabled and w.zone.ssrDenoiserEnabled and w.zone.volumetricFogEnabled)
    assert(w.zone.ssrQuality==4 and w.zone.ssgiQuality==3 and renderer:GetVolumetricFogQuality()==VOLUMETRIC_FOG_QUALITY_ULTRA)
    local function soft(key)
        local l=scene:CreateChild(key,LOCAL):CreateComponent("Light",LOCAL)
        l.lightType=LIGHT_POINT
        l.range=7.61
        l.volumetricFogIntensity=.095
        l.castShadows=true
        return l
    end
    self.edge=soft("PV · edge")
    self.bounce=soft("PV · bounce")
    self.lens=self.camera.node:GetComponent("DepthOfField")
    self.point=scene:GetChild("F1",true)
    self.lens:FocusOnNode(self.point)
    self.cast=Actors.new(self)
    assert(self.shot>=0 and self.shot<=self.last and self.last<=#Flight.lengths and self.step>=1)
    self.start=Flight.offsets[self.shot]
    if self.shot==4 then self.frame=-313 end
    Actors.cut(self)
    require("_proc.Caption")(self)
    return self
end

function M:read(f)
    -- beta.79 Vulkan presents two frames after Update. Read continuously around
    -- a cut, and check the slate before admitting a single delivery frame.
    local k=f-2
    if k<1 then return end
    local q=self.queue
    local idx=q[k]
    if not idx and not q[k+1] and not q[k+2] then return end
    local a=self.reader
    local got=graphics:TakeScreenShot(a)
    if not got or a.width~=self.width or a.height~=self.height then
        -- Keep every marker and output frame mandatory. A lost read must
        -- never turn into the previous contents of the reusable Image.
        error(("readback slot=%d queued=%s ok=%s image=%dx%d viewport=%dx%d expected=%dx%d minimized=%s deviceLost=%s")
            :format(k,tostring(idx),tostring(got),a.width,a.height,graphics.width,graphics.height,
                    self.width,self.height,tostring(input:IsMinimized()),tostring(graphics:IsDeviceLost())))
    end
    if not idx then return end
    q[k]=nil
    if idx<0 then
        local c=a:GetPixel(31,31)
        local red,green,blue=math.floor(c.r*255+.5),math.floor(c.g*255+.5),math.floor(c.b*255+.5)
        assert(red==k%240 and green==3*k%240 and blue==7*k%240,
            ("present drift %d : %d/%d/%d"):format(k,red,green,blue))
        self.sync=self.sync+1
        return
    end
    assert(self.sync>=6,"synchronization missing")
    local path=string.format("%s/f%05d.bmp",self.folder,idx)
    assert(a:SaveBMP(path),path)
    self.count=self.count+1
    if idx%120==0 then
        self.report(string.format("VH/ROLL f=%d count=%d sync=%d batches=%d",idx,self.count,self.sync,graphics.numBatches))
    end
end

function M:present(f)
    self:read(f)
    if self.active then
        if f-self.counter>=2 then
            self.report(string.format("VH/WRAP saved=%d last=%d sync=%d marks=%d vents=%d",self.count,self.index,self.sync,self.marks,self.cast.pressure.count))
            self.done=true
        end
        return
    end
    self.counter=f
    local n=self.frame+1
    if n>=Flight.lengths[self.shot] then
        self.shot=self.shot+1
        n=self.shot==4 and -243 or -42
        self.frame=n
        self.start=Flight.offsets[self.shot]
        Actors.cut(self)
    end
    self.frame=n
    local i=self.shot
    self.index=self.start+n
    if n>=0 then
        if n%self.step==0 or n==Flight.lengths[i]-1 then self.queue[f]=self.index end
        if n==0 then
            assert(Finish.idle(),"unbaked surfaces")
            self.marks=self.marks+1
        end
    elseif n>=-9 then self.queue[f]=-1 end
    local w,s=self.weather,self.scene
    local t=math.max(0.,n*dt)
    -- UrhoX wraps scene TIME after 20 seconds. Keep every continuous
    -- take inside that interval, independently of the editorial timecode.
    local sceneTime=(n+(i==4 and 390 or 180))*dt
    s.elapsedTime=sceneTime-dt
    -- Blink and cloth also use shot time, independent of the previous takes.
    self.hero.elapsed=sceneTime-dt
    Actors.stage(self,i,t)
    Flight.frame(self,i,t)
    if i==12 and self.cast.journey.lantern.enabled then
        local p=self.camera:WorldToScreenPoint(self.cast.journey.lantern.worldPosition)
        self.report(string.format("VH/LENS f=%d x=%.5f y=%.5f",self.index,p.x,p.y))
        assert(p.x>.08 and p.x<.92 and p.y>.08 and p.y<.92,"lens out of frame")
    end
    w:update(dt)
    Actors.after(self)
    if self.options.bank and i==7 then
        self.screen.directory=self.options.bank
    end
    if i~=7 and self.screen.directory then
        self.screen.feed:SetShaderParameter("single_frame",Variant(0.))
        self.screen.directory=nil
        self.screen.slice=nil
        self.screen.sheet=-1.
    end
    self.screen:update(dt,math.max(0.,(n+180)*dt))
    s:Update(dt)
    if i>=4 and i<=8 then
        local arm,wrist=self.hero:pull()
        if arm~=0 and n>=0 then
            local delta=wrist-self.camera.node.worldPosition
            local pan=delta:DotProduct(self.camera.node.worldRight)/math.max(.01,delta.length)
            self.report(string.format("VH/STROKE f=%d hand=%d range=%.3f pan=%.5f depth=%.3f",
                self.index,arm,delta.length,pan,-wrist.y))
        end
    end
    if f==24 or f==57 then Meadow.refresh(s) end
    if n==0 then
        self.report(string.format("VH/CIRRUS view=%.2f shadow=%.2f distance=%.2f perSample=%s",w.cloud.viewSampleCountScale,
            w.cloud.shadowSampleCountScale,w.cloud.tracingMaxDistance,tostring(w.cloud.perSampleAtmosphereTransmittance)))
        assert(w.zone:HasCapturedEnvironment() and w.capture.ready and w.capture.includeClouds)
        self.report(string.format("VH/IBL S%d source=%s cloud=true captures=%d",i,
            w.capture.captureSource==SKY_CAPTURE_ATMOSPHERE and "atmosphere" or "BinarySky",w.capture.completedCaptures))
    end
    if n%120==0 then
        self.report(string.format("VH/STEP f=%d scene=%.5f water=%.5f rig=%s focus=%.1f pos=%s",
            self.index,s.elapsedTime,w.ocean:GetTime(),self.hero.fsm:GetCurrentState(0),self.lens.focalDistance,
            self.hero.actor.position:ToString()))
        assert(math.abs(s.elapsedTime-sceneTime)<.0001 and math.abs(w.ocean:GetTime()-sceneTime)<.0001,"clock drift")
    end
    if i==7 and n==284 then self.report(self.screen:check()) end
    if i==13 and n==405 then self.report(self.network:check()) end
    if (i==self.last and n==Flight.lengths[i]-1) or self.index==self.limit-1 then self.active=true end
end

function M:tick(f)
    local ok,issue=pcall(self.present,self,f)
    if not ok then
        self.report("VH/ABORT f="..self.index.." "..tostring(issue))
        self.done=true
    end
end
function M:close()
    self.cast.fx:clear()
    UI.Shutdown()
end
return M
