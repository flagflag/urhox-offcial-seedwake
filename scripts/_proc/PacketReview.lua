-- Local capture entry. Reuse Start, the baked stage and weather, and drive only
-- the bridge contact and lift clock. Never loaded by the interactive session.
require "main"
local G=require "Game.Session"
local opt=require "Game.Options"
local V=Vector3
local frame,origin,prior=0,nil,nil
local folder=assert(opt.review)
local reader=Image:new()
local shots={{1.3,"sail"},{10.3,"bow"},{14.8,"turn"},{22.0,"brake"},{27.9,"stop"},{35.4,"rest"}}
if opt.channel then
    shots={{1.3,"sail"},{7.5,"water"},{10.3,"bow"},{14.8,"turn"},{18.5,"wake"},{24.3,"profile"}}
end
if opt.arrival then shots={{24.1,"approach"},{26.1,"home"},{28.87,"reply"}} end
local shot,film,nextRead=1,0,11.2
local fallbackAt
local contacts=false
local queued={}
local function capture(g,name)
    assert(graphics:TakeScreenShot(reader))
    assert(reader:SavePNG(folder.."/"..name..".png"))
    g.report("VH/PLATE "..name.." "..reader.width.."x"..reader.height)
end
function G:update(dt)
    frame=frame+1
    local h,w,d=self.homeward,self.weather,self.damage
    local trails=d.trails
    local now=w.ocean:GetTime()
    local f=V(-26,12,0)
    if frame==1 then
        -- Cap the capture simulation step, including frames blocked by GPU readback.
        -- This process runs only this shot. Do not alter the interactive clock.
        if opt.movie then engine.minFps=30 end
        w:choose(opt.arrival and "night" or opt.mode or "dusk",true)
        h:reset()
        for i,pair in ipairs(h.markers) do
            local player={mode="gallop",point=function() return f+V(0,0,pair.position.z) end}
            h:light({player=player,journey=self.journey,fx=self.fx,report=self.report})
            assert(h.count==i+1)
        end
    end
    if frame==58 then origin=now end
    local t=origin and now-origin or 0.
    if fallbackAt then
        -- Exercise the production error branch after the last photographed frame.
        -- Only this local capture instance rejects the dispatch.
        self.network.network=6.+now-fallbackAt
        trails:begin(now)
        h:update(self)
        trails:apply()
        if now-fallbackAt>1.3 then
            assert(h.sea.failed and trails.count>0 and trails.heads[-1])
            self.report("VH/ANALYTIC rejected dispatch, spans="..trails.count)
            trails:begin(now-2.)
            h:update(self)
            assert(not h.sea.origin and h.sea.source[1].gain==0. and trails.count==0)
            self.report("VH/REWIND OK")
            self.exiting=true
        end
        return
    end
    local j=self.journey
    j.step,j.elapsed,j.up=15,120.+t,true
    if opt.arrival then
        -- Voyage:ascend uses lift time = step-16 timer + 17.26, lights at 8.56.
        t=t+18.
        j.step,j.timer=16,t-13.70
        self.network:illuminate(t-5.)
    else self.network.network=t-5. end
    trails:begin(now)
    -- Optional concurrent contact probe, away from the photographed channel.
    -- Drive a real gate body and the swimmer input just under the sampled surface.
    if opt.contacts and t>=3. and t<6. then
        local cell=d.scutes[1]
        if #d.shards==0 then d:launch(cell,1.,V.ZERO,V.ZERO) end
        local point=V(-24.+(t-3.)*2.,0.,12.)
        local waves=w.ocean:SampleSurfaces({point,point+V.FORWARD*2.},now)
        if waves[1]:IsValid() and waves[2]:IsValid() then
            cell.rigid:SetTransform(waves[1].position,cell.rotation)
            d:update(dt,waves[2].position-V.UP*.5)
        end
    elseif opt.contacts and #d.shards>0 then
        assert(contacts)
        d:restore(self.herd)
        trails:begin(now)
    end
    h:update(self)
    trails:apply()
    if opt.contacts and not contacts and trails.fromBody>0 and trails.count>trails.fromBody and h.sea.origin then
        contacts=true
        self.report("VH/COEXIST swimmer="..trails.fromBody.." shard="..(trails.count-trails.fromBody).." grid=active")
    end
    if queued[frame] then capture(self,queued[frame]) end
    if shot<=#shots and t>=shots[shot][1] then
        queued[frame+2]=shots[shot][2]
        local a=h.sea.source[1]
        assert(not h.sea.failed and trails.count==0)
        if t>2. and t<25. then assert(h.sea.origin) end
        self.report(string.format("VH/SOURCE %s t=%.3f response=%.4f yaw=%.3f",shots[shot][2],t,a.gain,a.drive.z))
        if t>35. then assert(a.gain<.001) end
        shot=shot+1
    end
    if opt.movie and t>=11.2 and t<=21.7 and t>=nextRead then
        film=film+1
        -- As in PVDirector, save raw readbacks so PNG compression never paces the shot.
        assert(graphics:TakeScreenShot(reader))
        assert(reader:SaveBMP(string.format("%s/f%04d.bmp",folder,film)))
        self.report(string.format("VH/PTS %04d %.5f",film,t))
        nextRead=math.max(nextRead+1./30,t+.0001)
    end
    if opt.contacts and t>7. then assert(contacts) end
    if frame%45==0 then self.report(string.format("VH/WATER %.3f pos=%s trails=%d",t,h.boats[1].position:ToString(),trails.count)) end
    prior=t
    if (opt.channel and t>24.6) or t>35.8 or (opt.brief and t>15.2) or (opt.arrival and t>29.5) then
        if opt.arrival then assert(h.called and h.filming and h.count==3) end
        h:reset()
        trails:reset()
        assert(h.count==1 and not h.boats[2].enabled and not h.boats[3].enabled and trails.count==0)
        assert(not h.sea.origin and not next(h.sea.source))
        self.report("VH/RESET OK")
        if opt.fault then
            fallbackAt=now
            h.sea.pair[h.sea.index].cs={
                SetShaderParameter=function() return true end,
                DispatchThreads=function() return false end,
                GetLastError=function() return "review: refused dispatch" end}
        else self.exiting=true end
    end
end
function G:after()
    local o,h=self.orbit,self.homeward
    if opt.arrival and h.filming then h:frame(self) return end
    local cam=o.camera
    local p=h.boats[1].position
    local t=prior or 0.
    local aim,eye,angle
    if opt.channel and t<3. then
        aim,eye,angle=p+V(.3,8.4,0),p+V(12.,4.3,-27.9),36
    elseif opt.channel and t<8.3 then
        aim,eye,angle=p+V(-4.5,1.9,0),p+V(-15.5,2.58,-28.5),34
    elseif opt.channel and t>=16.2 and t<21. then
        aim,eye,angle=p+V(5.,1.77,-.6),p+V(22.,5.7,-9.2),37.
    elseif opt.channel and t>=21. then
        aim,eye,angle=p+V(.06,7.8,0),p+V(5.,4.4,36.),31.5
    elseif t<2. then
        aim,eye,angle=p+V(1.3,9.2,0),p+V(7.8,5.6,-19.2),32
    elseif t<11. then
        local dir=h.boats[1].direction
        dir=V(dir.x,0,dir.z):Normalized()
        aim=p+dir*4.8+V.UP*.61
        eye=p+dir*12.8+V(dir.z,0,-dir.x)*-10.1+V.UP*3.08
        angle=29
    else
        aim=p+V(14.,0,-8.6)
        eye=aim+V(2.,51.,-31.)
        angle=43.
    end
    cam.node.worldPosition=eye
    cam.node:LookAt(aim)
    cam.fov=angle
    o.focus.position=aim
    o.lens.focalRange=52.
end
