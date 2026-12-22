-- Immutable stage, lighting defaults and the editorial camera bookmarks.
local K=require "_proc.Kit"
local V=Vector3
local function ocean(scene)
    require("_proc.Spume")()
    scene:CreateComponent("WaterWorld")
    local node=scene:CreateChild("Sea")
    -- Partition the same indexed ocean so both native water passes can reject
    -- the part off camera. One node, one WaterBody, one FFT simulation. Quantize
    -- the *grid index* before stretching: shared boundary vertices stay identical.
    -- Authored envelope for the entire wind range. Rechecked against the
    -- native FFT bound below, independent of any one realised wave crest.
    local margin=18
    local pad=V.ONE*margin
    local edges={-190,-150,-90,-30,30,90,150,190}
    local function axis(x)
        local far=math.max(math.abs(x)-145,0)/45
        return x+(x<0 and -1 or 1)*(far^4*2410+far^11*11000)
    end
    local water=assert(cache:GetResource("Material","Materials/Tide.xml"))
    local function panel(i,j,primary)
        local x0,x1,z0,z1=edges[i],edges[i+1],edges[j],edges[j+1]
        local w,h=x1-x0,z1-z0
        local grid=PlaneGeometry(w,h,w,h):ApplyQuaternion(Quaternion(90,V.RIGHT))
        local mx,mz=(x0+x1)/2,(z0+z1)/2
        grid:Deform(function(x,_,z)
            return axis(math.floor(x+mx+.5)),0,axis(math.floor(z+mz+.5))
        end)
        local path=primary and "Models/Shelf.mdl" or string.format("Models/Shelf_%d%d.mdl",i,j)
        local mesh=grid:ToModel()
        -- The first drawable represents the whole domain in WaterBody. Give the
        -- rest independent, conservative bounds for horizontal and vertical swell.
        local lo=primary and edges[1] or x0
        local hi=primary and edges[#edges] or x1
        local nearZ=primary and edges[1] or z0
        local farZ=primary and edges[#edges] or z1
        mesh.boundingBox=BoundingBox(V(axis(lo),0,axis(nearZ))-pad,V(axis(hi),0,axis(farZ))+pad)
        assert(mesh:Save(K.root..path))
        local surface=node:CreateComponent("StaticModel")
        surface.model=assert(cache:GetResource("Model",path))
        surface.material=water
    end
    panel(4,4,true)
    for j=1,7 do
        for i=1,7 do if i~=4 or j~=4 then panel(i,j,false) end end
    end
    local body=node:CreateComponent("WaterBody")
    body:SetBounds(V(-2200,-85,-2200),V(2200,margin,2200))
    body:SetDensity(1025)
    body:SetUnderwaterMaterial(cache:GetResource("Material","Materials/Undersea.xml"))
    body:SetMediumEnabled(true)
    body:SetMediumAbsorption(V(.063,.024,.019))
    body:SetMediumScattering(V(.007,.026,.033))
    body:SetMediumPhaseG(.53)
    local waves=node:CreateComponent("FFTWaterSurface")
    waves:SetHeight(0)
    waves:SetPatchLength(512)
    waves:SetWindAngle(108)
    waves:SetFetch(30)
    waves:SetSeed(314)
    waves:SetChoppiness(1.35)
    waves:SetSwell(.04)
    waves:SetWindSpeed(15.3)
    assert(waves:GetDisplacementBound()+.5<=margin,"Storm exceeds authored sea bounds")
    waves:SetWindSpeed(7.6)
end

local function light(scene)
    local env=scene:CreateChild("Daybreak")
    local zone=env:CreateComponent("Zone")
    zone.boundingBox=BoundingBox(-6000,6000)
    zone.fogColor=Color(.49,.68,.82)
    zone.depthFogEnable=true
    zone.depthFogStart=136
    zone.depthFogEnd=936
    zone.depthFogDensity=.54
    zone.skyFogIntensity=.08
    zone.envTextureDiffIntensity=1.6
    zone.envTextureSpecIntensity=1.23
    zone.ssrEnabled=true
    zone.ssrDenoiserEnabled=true
    zone.ssrQuality=3
    zone.ssgiEnabled=true
    zone.ssgiQuality=2
    zone.ssgiIntensity=1.05
    zone.ssaoRadius=.68
    zone.ssaoIntensity=2.3
    zone.motionBlurEnabled=true
    zone.motionBlurAmount=.32
    zone.motionBlurMaxDistortion=3
    zone.tonemapMode=TONEMAP_MODE_ACES
    zone.tonemapExposure=-.12
    zone.autoExposureEnabled=true
    zone.autoExposurePlusEnabled=true
    zone.autoExposureMinBrightness=1
    zone.autoExposureMaxBrightness=1
    zone.autoExposureBias=1
    zone.autoExposureForceTarget=true
    zone.bloomMode=BLOOM_MODE_MULTISCALE
    zone.bloomMultiScaleIntensity=.46
    zone.bloomMultiScaleThreshold=1.24
    zone.bloomMultiScaleSizeScale=4
    zone.vignetteEnabled=true
    zone.vignetteTexture=assert(cache:GetResource("Texture2D","Textures/OpticalVignette.png"))
    zone.vignetteIntensity=1
    zone.volumetricFogEnabled=true
    zone.volumetricFogDensity=.00107
    zone.volumetricFogScatteringColor=Color(.55,.71,.88)
    zone.volumetricFogHeight=6
    zone.volumetricFogHeightFalloff=.032
    zone.volumetricFogPhaseG=.46
    zone.volumetricFogViewDistance=280
    local sun=scene:CreateChild("Helios"):CreateComponent("Light")
    sun.lightType=LIGHT_DIRECTIONAL
    sun.node.direction=V(-.90,-.436,.065):Normalized()
    sun.color=Color(1,.83,.63)
    sun.brightness=7.3
    sun.shadowIntensity=.085
    -- Retain contact at grazing angles without lifting the soles off the coastal path.
    sun.shadowBias=BiasParameters(.000081,.475)
    sun.castShadows=true
    sun.shadowCascade=CascadeParameters(17,56,156,420,.87)
    sun.sourceAngle=1.1
    sun.temporalShadows=true
    sun.temporalShadowIntervals=Vector4(1,2,4,8)
    sun.volumetricFogShadows=true
    sun.volumetricFogIntensity=1.23
    local sky=scene:CreateChild("Firmament"):CreateComponent("SkyAtmosphere")
    sky.sunLight=sun
    sky.skyLuminanceFactor=Color(.72,.9,1.25)
    sky.mieScatteringScale=.0022
    local clouds=scene:CreateChild("Squall"):CreateComponent("VolumetricCloud")
    clouds.layerBottomAltitude=1400
    clouds.layerHeight=3200
    clouds.windVelocity=Vector2(10,4)
    clouds.cloudShadowEnabled=true
    -- The far plane is 12 km. Concentrate the same shadow grid across the entire visible island.
    clouds.cloudShadowExtent=28000
    clouds.cloudGlobalCoverage=.348
    local ibl=env:CreateComponent("SkyLightCapture")
    ibl.captureSource=SKY_CAPTURE_ATMOSPHERE
    ibl.includeClouds=true
    ibl.minCaptureInterval=.6
end

local function cameras(scene)
    local rig=scene:CreateChild("Bookmarks")
    local shots={
        {V(-120,67,-242),V(-1,40,18),46},
        {V(-40,25,-226),V(-21,20,-151),50},
        {V(-31,15,-122),V(-23,18,-12),55},
        {V(-28,-7,24),V(-26,-8,62),58},
        {V(-26,5,176),V(-26,11,207),57},
        {V(-34,5,183),V(-25,6,199),49},
        {V(-26,116,193),V(32,38,20),52},
        {V(-68,34,-183),V(25,40,16),48},
    }
    for i,s in ipairs(shots) do
        local n=rig:CreateChild("S"..i)
        n.position=s[1]
        n:LookAt(s[2])
        local cam=n:CreateComponent("Camera")
        cam.fov=s[3]
        cam.nearClip=.11
        cam.farClip=12000
    end
end

return function(scene)
    light(scene)
    ocean(scene)
    cameras(scene)
end
