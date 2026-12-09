-- =============================================
-- MAYAMI Scripts - v6.9 (Visuals не слетают)
-- =============================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

local FONT_TITLE = Enum.Font.GothamBold
local FONT_TEXT = Enum.Font.Gotham
local FONT_ITALIC = Enum.Font.SourceSansItalic

-- ===== ГУСТОЙ СЕРЫЙ GLASS =====
local GLASS_TINT  = Color3.fromRGB(96, 98, 103)
local GLASS_LIGHT = Color3.fromRGB(200, 202, 207)
local function dens(t) return math.clamp(t * 0.16, 0.02, 0.35) end

local function glassPanel(obj, radius, transparency, strokeColor, strokeTrans)
    obj.BackgroundColor3 = GLASS_TINT
    obj.BackgroundTransparency = dens(transparency)
    obj.BorderSizePixel = 0
    local c = obj:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius); c.Parent = obj
    local s = obj:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
    s.Color = strokeColor or Color3.fromRGB(255, 255, 255)
    s.Transparency = strokeTrans or 0.4
    s.Thickness = 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = obj
    return s
end

local function applyLiquidGlass(obj, radius, transparency)
    glassPanel(obj, radius, transparency)
    local sheen = Instance.new("Frame")
    sheen.Name = "LiquidSheen"
    sheen.Size = UDim2.new(1, 0, 1, 0)
    sheen.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sheen.BackgroundTransparency = 0.8
    sheen.BorderSizePixel = 0
    sheen.ZIndex = 0
    sheen.Parent = obj
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, radius); sc.Parent = sheen
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210, 214, 222)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
    })
    grad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.8),
        NumberSequenceKeypoint.new(0.45, 0.96),
        NumberSequenceKeypoint.new(0.55, 0.96),
        NumberSequenceKeypoint.new(1, 0.8),
    })
    grad.Rotation = 115
    grad.Parent = sheen
    task.spawn(function()
        while obj.Parent and sheen.Parent do
            grad.Offset = Vector2.new(math.sin(tick() * 0.6) * 0.35, 0)
            task.wait(0.03)
        end
    end)
    return sheen
end

local function glassText(lbl, trans)
    lbl.TextStrokeTransparency = trans or 0.55
    lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
end

local states = {
    fly = false, flyConn = nil, flyGyro = nil, flyVel = nil, flySpeed = 50,
    noclip = false, noclipConn = nil,
    teleport = false, teleportConn = nil,
    esp = false, espGui = nil, espData = {}, espLoop = nil,
    blackbox = false, bbConn = nil,
    speed = false, speedMult = 3, savedSpeed = 16,
    invis = false, invisData = {},
    noclipWalk = false, xray = false,
    antiAFK = false, afkConn = nil, zoom = false,
    infJump = false, infJumpConn = nil,
    tpPlayer = false, tpConn = nil,
    autoClick = false, autoClickConn = nil, autoClickSpeed = 10,
    stalk = false, stalkTarget = nil, stalkConn = nil,
    trail = false, trailObj = nil, trailAttachment0 = nil, trailAttachment1 = nil, trailColor = Color3.fromRGB(100, 180, 255),
    aimbot = false, aimbotSmoothness = 1, aimbotTarget = nil,
    aimbotFOV = 120, aimbotRange = 150,
    emotes = false, emotesGui = nil, currentEmote = nil, emoteTrack = nil,
    spinbot = false, spinbotConn = nil, thirdperson = false,
    autoaim = false, autoaimConn = nil, autoaimDelay = 0.3, lastAutoaimShot = 0,
    currentSpeed = 50, currentJump = 50,
    nameChange = false, nameTag = nil,
    chatspam = false, chatspamConn = nil, spamMessage = "MAYAMI Scripts OP!",
    spectate = false, spectateConn = nil, spectateTarget = nil, spectateGui = nil,
    antikick = false, antikickConn = nil,
    freecam = false, freecamConn = nil, freecamSpeed = 50, freecamMouseConn = nil,
    fovchanger = false, fovchangerGui = nil,
    timechanger = false, timechangerGui = nil,
    chatspy = false, chatspyGui = nil, chatspyConn = nil,
    nightvision = false, nightvisionObj = nil,
    worldMode = nil, -- Sunset / Night / Day / Fog
    halo = false, aura = false, wings = false, auraParticles = false,
    colorCorrection = false, bloom = false, nebula = false,
    auraColor = Color3.fromRGB(255, 255, 255),
    auraStyle = "Orbs", auraSpeed = 1.0, auraSize = 1.0,
}

local auraStyles = {"Orbs", "Rings", "Bankai", "Spiral", "Double", "Pulse", "Comet", "Vortex", "Helix", "Galaxy", "Atom", "Wave", "Tornado", "Ellipse"}
local styleIndex = 1

local currentTab = "combat"
local isMinimized = false
local colorPickerGui = nil
local nameChangeGui = nil
local chatspamGui = nil
local fovGui = nil
local timeGui = nil
local auraColorGui = nil
local previewUpdates = {}
local previewConn = nil
local spectateListPos = nil
local spectateListScroll = 0
local visualWatchConn = nil

-- =============================================
-- VISUALS ENGINE
-- =============================================
local visualInstances = {
    haloParts = {}, haloConn = nil,
    auraParts = {}, auraConn = nil,
    wingsModels = {}, wingsConn = nil,
    particlesEmitter = nil, ccEffect = nil, bloomEffect = nil,
    nebula = nil, extra = {},
}
local removeHalo, removeAura, removeWings, removeAuraParticles, removeColorCorrection, removeBloom, removeNebula, removeAllVisuals, updateVisualsColor
local function getRoot() local c = LocalPlayer.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function getHead() local c = LocalPlayer.Character; return c and c:FindFirstChild("Head") end

removeHalo = function()
    if visualInstances.haloConn then visualInstances.haloConn:Disconnect(); visualInstances.haloConn = nil end
    for _, s in ipairs(visualInstances.haloParts) do if s and s.Parent then s:Destroy() end end
    visualInstances.haloParts = {}
end
local function createHalo()
    removeHalo()
    local head = getHead(); if not head then return end
    local segments, radius = 20, 1.3
    local arc = (2 * math.pi * radius) / segments
    for i = 1, segments do
        local seg = Instance.new("Part")
        seg.Shape = Enum.PartType.Cylinder
        seg.Size = Vector3.new(arc * 1.2, 0.16, 0.16)
        seg.Color = states.auraColor; seg.Material = Enum.Material.Neon
        seg.Anchored = true; seg.CanCollide = false; seg.CanQuery = false; seg.Transparency = 0.1
        seg.Parent = workspace
        table.insert(visualInstances.haloParts, seg)
    end
    local angle = 0
    visualInstances.haloConn = RunService.RenderStepped:Connect(function(dt)
        local h = getHead(); if not h then return end
        angle = angle + dt * 1.5 * states.auraSpeed
        local bob = math.sin(tick() * 2) * 0.1
        local center = h.Position + Vector3.new(0, 2.2 + bob, 0)
        for i, seg in ipairs(visualInstances.haloParts) do
            if seg and seg.Parent then
                local a = angle + (i - 1) / segments * math.pi * 2
                local pos = center + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
                seg.CFrame = CFrame.lookAt(pos, center)
            end
        end
    end)
end

removeAura = function()
    if visualInstances.auraConn then visualInstances.auraConn:Disconnect(); visualInstances.auraConn = nil end
    for _, o in ipairs(visualInstances.auraParts) do if o and o.Parent then o:Destroy() end end
    visualInstances.auraParts = {}
end
local function createAura()
    removeAura()
    local root = getRoot(); if not root then return end
    for i = 1, 8 do
        local orb = Instance.new("Part")
        orb.Shape = Enum.PartType.Ball
        orb.Size = Vector3.new(0.8, 0.8, 0.8) * states.auraSize
        orb.Color = states.auraColor; orb.Material = Enum.Material.Neon
        orb.Anchored = true; orb.CanCollide = false; orb.CanQuery = false; orb.Transparency = 0.2
        orb.Parent = workspace
        local light = Instance.new("PointLight"); light.Color = states.auraColor; light.Range = 8; light.Brightness = 2; light.Parent = orb
        local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, 0.4, 0); a0.Parent = orb
        local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, -0.4, 0); a1.Parent = orb
        local tr = Instance.new("Trail")
        tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = 0.6
        tr.Color = ColorSequence.new(states.auraColor)
        tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1)})
        tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 0)})
        tr.Parent = orb
        table.insert(visualInstances.auraParts, orb)
    end
    local t = 0
    visualInstances.auraConn = RunService.RenderStepped:Connect(function(dt)
        t = t + dt * states.auraSpeed
        local r = getRoot(); if not r then return end
        local n = #visualInstances.auraParts; local half = n / 2
        local style = states.auraStyle; local sz = states.auraSize
        for i, orb in ipairs(visualInstances.auraParts) do
            if orb and orb.Parent then
                local off = (i - 1) / n
                local a, rad, h, vec
                if style == "Rings" then a = t*2+off*math.pi*2; vec = Vector3.new(math.cos(a)*4,0,math.sin(a)*4)
                elseif style == "Bankai" then a = t*3+off*math.pi*2; vec = Vector3.new(math.cos(a)*2, math.sin(t*3+off*math.pi*2)*1.5, math.sin(a)*2)
                elseif style == "Spiral" then a = t*2+off*math.pi*2; h=((t*0.7+off)%1)*4-2; vec = Vector3.new(math.cos(a)*3,h,math.sin(a)*3)
                elseif style == "Double" then
                    local ring = i<=half and 0 or 1; local idx = ring==0 and (i-1) or (i-1-half)
                    a = (ring==0 and t*2 or -t*2)+(idx/half)*math.pi*2; vec = Vector3.new(math.cos(a)*3.2, ring==0 and 0.8 or -0.8, math.sin(a)*3.2)
                elseif style == "Pulse" then a = t*2+off*math.pi*2; rad=3+math.sin(t*3)*1.2; vec = Vector3.new(math.cos(a)*rad, math.sin(t*1.5+off*math.pi*2)*0.5, math.sin(a)*rad)
                elseif style == "Comet" then a = t*2.5+off*math.pi*2; vec = Vector3.new(math.cos(a)*3.5, math.sin(a*2)*1.2, math.sin(a)*3.5)
                elseif style == "Vortex" then a = t*3+off*math.pi*2; rad=2+off*2; vec = Vector3.new(math.cos(a)*rad,(off-0.5)*3,math.sin(a)*rad)
                elseif style == "Helix" then
                    local ring = i<=half and 0 or 1; local idx = ring==0 and (i-1) or (i-1-half)
                    a = t*2+(idx/half)*math.pi*2+(ring==1 and math.pi or 0); h=((t*0.5+idx/half)%1)*4-2; vec = Vector3.new(math.cos(a)*2.5,h,math.sin(a)*2.5)
                elseif style == "Galaxy" then a = t*1.5+off*math.pi*2; rad=2+off*2.5; vec = Vector3.new(math.cos(a)*rad, math.sin(a)*0.6+(off-0.5)*1.5, math.sin(a)*rad)
                elseif style == "Atom" then
                    local ring = i%3; local k = math.floor(i/3); local cnt = math.ceil(n/3); a = t*3+(k/cnt)*math.pi*2; local R=3
                    if ring==0 then vec=Vector3.new(math.cos(a)*R,math.sin(a)*R,0) elseif ring==1 then vec=Vector3.new(math.cos(a)*R,0,math.sin(a)*R) else vec=Vector3.new(0,math.cos(a)*R,math.sin(a)*R) end
                elseif style == "Wave" then a = off*math.pi*2; vec = Vector3.new(math.cos(a)*3.5, math.sin(t*3+off*math.pi*4)*1.2, math.sin(a)*3.5)
                elseif style == "Tornado" then local p=(t*0.8+off)%1; a=t*4+off*math.pi*2; rad=0.8+p*3; vec=Vector3.new(math.cos(a)*rad,p*4-2,math.sin(a)*rad)
                elseif style == "Ellipse" then a=t*2+off*math.pi*2; vec=Vector3.new(math.cos(a)*4,math.sin(t)*0.3,math.sin(a)*2)
                else a=t*2+off*math.pi*2; vec=Vector3.new(math.cos(a)*3.5, math.sin(t*1.5+off*math.pi*2)*0.8, math.sin(a)*3.5) end
                orb.CFrame = CFrame.new(r.Position + vec*sz)
            end
        end
    end)
end

removeWings = function()
    if visualInstances.wingsConn then visualInstances.wingsConn:Disconnect(); visualInstances.wingsConn = nil end
    for _, w in ipairs(visualInstances.wingsModels) do
        for _, f in ipairs(w.feathers) do if f.part and f.part.Parent then f.part:Destroy() end end
    end
    visualInstances.wingsModels = {}
end
local function createWings()
    removeWings()
    local root = getRoot(); if not root then return end
    local count = 7
    for side = 1, 2 do
        local s = side==1 and 1 or -1
        local feathers = {}
        for f = 1, count do
            local len = 3.0-(f-1)*0.28
            local p = Instance.new("Part")
            p.Size = Vector3.new(0.55, len, 0.08); p.Color = states.auraColor
            p.Material = Enum.Material.Neon; p.Transparency = 0.35
            p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.Parent = workspace
            table.insert(feathers, {part=p, index=f, len=len})
        end
        table.insert(visualInstances.wingsModels, {side=s, feathers=feathers, count=count})
    end
    visualInstances.wingsConn = RunService.RenderStepped:Connect(function()
        local r = getRoot(); if not r then return end
        local flap = math.sin(tick()*2.5*states.auraSpeed)*0.1
        for _, w in ipairs(visualInstances.wingsModels) do
            for _, f in ipairs(w.feathers) do
                if f.part and f.part.Parent then
                    local spread = (f.index-1)/(w.count-1)
                    local roll = -w.side*(0.35+spread*1.0+flap)
                    local base = r.CFrame*CFrame.new(w.side*0.45, 0.0, 0.5)
                    f.part.CFrame = base*CFrame.Angles(0,0,roll)*CFrame.Angles(0.12+spread*0.15,0,0)*CFrame.new(0,f.len/2,0)
                end
            end
        end
    end)
end

removeAuraParticles = function()
    if visualInstances.particlesEmitter then visualInstances.particlesEmitter:Destroy(); visualInstances.particlesEmitter = nil end
end
local function createAuraParticles()
    removeAuraParticles()
    local root = getRoot(); if not root then return end
    local e = Instance.new("ParticleEmitter")
    e.Texture = "rbxassetid://241876428"; e.Color = ColorSequence.new(states.auraColor)
    e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,0.5), NumberSequenceKeypoint.new(1,0.1)})
    e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,0.3), NumberSequenceKeypoint.new(1,1)})
    e.Lifetime = NumberRange.new(1.5,3); e.Rate = 40; e.Speed = NumberRange.new(0.5,2)
    e.SpreadAngle = Vector2.new(180,180); e.Acceleration = Vector3.new(0,-5,0)
    e.LightEmission = 1; e.LightInfluence = 0; e.Parent = root
    visualInstances.particlesEmitter = e
end

removeColorCorrection = function()
    if visualInstances.ccEffect then pcall(function() visualInstances.ccEffect:Destroy() end); visualInstances.ccEffect = nil end
    local old = Lighting:FindFirstChild("MAYAMI_CC"); if old then old:Destroy() end
end
local function createColorCorrection()
    removeColorCorrection()
    local cc = Instance.new("ColorCorrectionEffect"); cc.Name="MAYAMI_CC"; cc.Contrast = 0.1; cc.Parent = Lighting
    visualInstances.ccEffect = cc
end
removeBloom = function()
    if visualInstances.bloomEffect then pcall(function() visualInstances.bloomEffect:Destroy() end); visualInstances.bloomEffect = nil end
    local old = Lighting:FindFirstChild("MAYAMI_Bloom"); if old then old:Destroy() end
end
local function createBloom()
    removeBloom()
    local b = Instance.new("BloomEffect"); b.Name="MAYAMI_Bloom"; b.Intensity=0.5; b.Size=24; b.Threshold=1; b.Parent = Lighting
    visualInstances.bloomEffect = b
end

-- =============================================
-- WORLD VISUALS (Sunset / Night / Day / Fog) + NightVision
-- =============================================
local worldObjects = {cc = nil, atmo = nil, sun = nil}

local function worldCleanup()
    if worldObjects.cc then pcall(function() worldObjects.cc:Destroy() end) end
    if worldObjects.atmo then pcall(function() worldObjects.atmo:Destroy() end) end
    if worldObjects.sun then pcall(function() worldObjects.sun:Destroy() end) end
    worldObjects.cc, worldObjects.atmo, worldObjects.sun = nil, nil, nil
    for _, v in ipairs(Lighting:GetChildren()) do
        if v.Name == "MAYAMI_WorldCC" or v.Name == "MAYAMI_Atmo" then v:Destroy() end
    end
    local sp = workspace:FindFirstChild("MAYAMI_Sun"); if sp then sp:Destroy() end
    Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.FogEnd = 100000
end

local function worldApply()
    local mode = states.worldMode
    if not mode then return end

    if mode == "Day" then
        Lighting.ClockTime = 14; Lighting.Brightness = 2

    elseif mode == "Night" then
        Lighting.ClockTime = 0; Lighting.Brightness = 0.5
        local cc = worldObjects.cc
        if not cc or not cc.Parent then
            cc = Lighting:FindFirstChild("MAYAMI_WorldCC")
            if not cc then
                cc = Instance.new("ColorCorrectionEffect"); cc.Name = "MAYAMI_WorldCC"; cc.Parent = Lighting
            end
            worldObjects.cc = cc
        end
        cc.TintColor = Color3.fromRGB(100,120,180); cc.Saturation = 0; cc.Contrast = 0; cc.Brightness = 0

    elseif mode == "Sunset" then
        Lighting.ClockTime = 17.5; Lighting.Brightness = 1.2
        local cc = worldObjects.cc
        if not cc or not cc.Parent then
            cc = Lighting:FindFirstChild("MAYAMI_WorldCC")
            if not cc then
                cc = Instance.new("ColorCorrectionEffect"); cc.Name = "MAYAMI_WorldCC"; cc.Parent = Lighting
            end
            worldObjects.cc = cc
        end
        cc.TintColor = Color3.fromRGB(255,160,100); cc.Saturation = 0.4; cc.Contrast = 0; cc.Brightness = 0

        local sun = worldObjects.sun
        if not sun or not sun.Parent then
            sun = workspace:FindFirstChild("MAYAMI_Sun")
            if not sun then
                sun = Instance.new("Part")
                sun.Name = "MAYAMI_Sun"; sun.Shape = Enum.PartType.Ball
                sun.Size = Vector3.new(80,80,80)
                sun.Anchored = true; sun.CanCollide = false; sun.CanQuery = false; sun.CanTouch = false
                sun.Material = Enum.Material.Neon; sun.Color = Color3.fromRGB(255,220,150)
                sun.Parent = workspace
            end
            worldObjects.sun = sun
        end
        local cam = workspace.CurrentCamera
        if cam then
            sun.CFrame = CFrame.new(cam.CFrame.Position + cam.CFrame.LookVector * 500 + Vector3.new(0,50,0))
        end

    elseif mode == "Fog" then
        Lighting.ClockTime = 14; Lighting.Brightness = 2
        local a = worldObjects.atmo
        if not a or not a.Parent then
            a = Lighting:FindFirstChild("MAYAMI_Atmo")
            if not a then
                a = Instance.new("Atmosphere"); a.Name = "MAYAMI_Atmo"; a.Parent = Lighting
            end
            worldObjects.atmo = a
        end
        a.Density = 0.5; a.Color = Color3.fromRGB(150,180,220)
        Lighting.FogEnd = 100
    end
end

local function nvApply()
    if not states.nightvision then return end
    local nv = states.nightvisionObj
    if not nv or not nv.Parent then
        nv = Lighting:FindFirstChild("MAYAMI_NV")
        if not nv then
            nv = Instance.new("ColorCorrectionEffect"); nv.Name = "MAYAMI_NV"; nv.Parent = Lighting
        end
        states.nightvisionObj = nv
    end
    nv.Brightness = 0.3; nv.Contrast = 0.3; nv.Saturation = -0.3
    nv.TintColor = Color3.fromRGB(150,200,255)
end

-- NEBULAE
local function nebColor(time, off) return Color3.fromHSV(0.75+0.12*math.sin(time*0.8+(off or 0)), 0.75, 1) end
removeNebula = function()
    local nb = visualInstances.nebula; if not nb then return end
    if nb.conn then nb.conn:Disconnect() end
    if nb.cloud then nb.cloud:Destroy() end
    if nb.groundEmitter then nb.groundEmitter:Destroy() end
    if nb.groundAnchor and nb.groundAnchor.Parent then nb.groundAnchor:Destroy() end
    for _, rf in ipairs(nb.rifts or {}) do for _, sg in ipairs(rf.segs) do if sg.part and sg.part.Parent then sg.part:Destroy() end end end
    if nb.riftLight and nb.riftLight.Parent then nb.riftLight:Destroy() end
    for _, g in ipairs(nb.groups) do
        for _, s in ipairs(g.stars) do if s.part and s.part.Parent then s.part:Destroy() end end
        for _, l in ipairs(g.lines) do if l.part and l.part.Parent then l.part:Destroy() end end
    end
    visualInstances.nebula = nil
end
local function createNebula()
    removeNebula()
    local root = getRoot(); if not root then return end
    local nb = {groups={}, rifts={}}
    local cloud = Instance.new("ParticleEmitter")
    cloud.Texture="rbxassetid://241876428"
    cloud.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(160,70,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(220,120,255))})
    cloud.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.14),NumberSequenceKeypoint.new(0.5,0.1),NumberSequenceKeypoint.new(1,0.03)})
    cloud.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.25),NumberSequenceKeypoint.new(1,1)})
    cloud.Lifetime=NumberRange.new(0.6,1.4); cloud.Rate=450; cloud.Speed=NumberRange.new(0.2,1)
    cloud.SpreadAngle=Vector2.new(180,180); cloud.LightEmission=1; cloud.LightInfluence=0
    cloud.Acceleration=Vector3.new(0,0.4,0); cloud.Parent=root; nb.cloud=cloud
    local ga=Instance.new("Part"); ga.Size=Vector3.new(1,1,1); ga.Transparency=1; ga.Anchored=true; ga.CanCollide=false; ga.CanQuery=false; ga.Parent=workspace; nb.groundAnchor=ga
    local ge=Instance.new("ParticleEmitter")
    ge.Texture="rbxassetid://241876428"
    ge.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(170,80,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(230,140,255))})
    ge.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.12),NumberSequenceKeypoint.new(1,0.03)})
    ge.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.3),NumberSequenceKeypoint.new(1,1)})
    ge.Lifetime=NumberRange.new(0.5,1.1); ge.Rate=550; ge.Speed=NumberRange.new(0.5,2)
    ge.SpreadAngle=Vector2.new(180,180); ge.Acceleration=Vector3.new(0,-3,0); ge.LightEmission=1; ge.LightInfluence=0; ge.Parent=ga; nb.groundEmitter=ge
    local function makeRift(rot)
        local rf={segs={},rot=rot}
        local offs={0,0.5,-0.4,0.7,-0.6,0.3,-0.7,0.4,0}; local pts={}
        for i=1,9 do pts[i]=Vector2.new(offs[i],-4+(i-1)) end
        local function addPart(rec)
            local p=Instance.new("Part"); p.Material=Enum.Material.Neon; p.Anchored=true; p.CanCollide=false; p.CanQuery=false; p.Parent=workspace
            rec.part=p; table.insert(rf.segs,rec)
        end
        for i=1,8 do
            local a,b=pts[i],pts[i+1]; local d=(b-a).Unit; local perp=Vector2.new(-d.Y,d.X)
            addPart({kind="seg",a=a,b=b,width=0.5,role="core"})
            addPart({kind="seg",a=a+perp*0.32,b=b+perp*0.32,width=0.13,role="edge"})
            addPart({kind="seg",a=a-perp*0.32,b=b-perp*0.32,width=0.13,role="edge"})
        end
        for i=1,9 do
            local d=(pts[math.min(i+1,9)]-pts[math.max(i-1,1)]).Unit; local perp=Vector2.new(-d.Y,d.X)
            addPart({kind="node",p=pts[i],dir=d,width=0.5,role="core"})
            addPart({kind="node",p=pts[i]+perp*0.32,dir=d,width=0.13,role="edge"})
            addPart({kind="node",p=pts[i]-perp*0.32,dir=d,width=0.13,role="edge"})
        end
        return rf
    end
    table.insert(nb.rifts, makeRift(math.rad(45))); table.insert(nb.rifts, makeRift(math.rad(135)))
    local rl=Instance.new("PointLight"); rl.Range=10; rl.Brightness=1.5; rl.Parent=ga; nb.riftLight=rl
    local groupCfg={{radius=3,speed=0.5,height=0.6,amp=1,phase=0},{radius=2.4,speed=-0.4,height=1.5,amp=0.8,phase=2},{radius=3.4,speed=0.3,height=-0.3,amp=1.2,phase=4}}
    for gi,cfg in ipairs(groupCfg) do
        local g={cfg=cfg,stars={},lines={}}; local n=6
        for i=1,n do
            local sp=Instance.new("Part"); sp.Shape=Enum.PartType.Ball; sp.Size=Vector3.new(0.22,0.22,0.22)
            sp.Material=Enum.Material.Neon; sp.Anchored=true; sp.CanCollide=false; sp.CanQuery=false; sp.Parent=workspace
            local pl=Instance.new("PointLight"); pl.Range=4; pl.Brightness=1.2; pl.Parent=sp
            table.insert(g.stars,{part=sp,index=i,light=pl})
        end
        for i=1,n do for _,skip in ipairs({1,2}) do
            local ln=Instance.new("Part"); ln.Size=Vector3.new(0.045,0.045,1); ln.Material=Enum.Material.Neon
            ln.Transparency=0.25; ln.Anchored=true; ln.CanCollide=false; ln.CanQuery=false; ln.Parent=workspace
            table.insert(g.lines,{part=ln,a=i,b=((i-1+skip)%n)+1})
        end end
        table.insert(nb.groups,g)
    end
    local t=0
    nb.conn=RunService.RenderStepped:Connect(function(dt)
        t=t+dt; local r=getRoot(); if not r then return end
        local groundY=r.Position.Y-3
        if nb.groundAnchor and nb.groundAnchor.Parent then nb.groundAnchor.CFrame=CFrame.new(r.Position.X,groundY,r.Position.Z) end
        local k=(math.sin(t*1.2)+1)/2
        local edgeCol=Color3.fromHSV(0.78+0.04*math.sin(t*0.7),0.85,0.2+0.5*k)
        local coreCol=Color3.fromHSV(0.78,0.7,0.02+0.04*k)
        local spin=t*0.15; local normal=Vector3.new(0,1,0)
        for _,rf in ipairs(nb.rifts) do
            local ang=spin+rf.rot; local cs,sn=math.cos(ang),math.sin(ang)
            local function tw(v2) local x=v2.X*cs-v2.Y*sn; local z=v2.X*sn+v2.Y*cs; return Vector3.new(r.Position.X+x,groundY+0.05,r.Position.Z+z) end
            for _,sg in ipairs(rf.segs) do
                if sg.part and sg.part.Parent then
                    sg.part.Color=(sg.role=="core") and coreCol or edgeCol
                    if sg.kind=="seg" then
                        local p1,p2=tw(sg.a),tw(sg.b); local delta=p2-p1; local len=delta.Magnitude; local dir=delta.Unit; local mid=(p1+p2)/2
                        sg.part.Size=Vector3.new(sg.width,0.06,len+sg.width); sg.part.CFrame=CFrame.fromMatrix(mid,normal:Cross(dir),normal,dir)
                    else
                        local p=tw(sg.p); local p2=tw(sg.p+sg.dir); local dir=(p2-p).Unit
                        sg.part.Size=Vector3.new(sg.width,0.06,sg.width); sg.part.CFrame=CFrame.fromMatrix(p,normal:Cross(dir),normal,dir)
                    end
                end
            end
        end
        if nb.riftLight then nb.riftLight.Color=edgeCol end
        if nb.cloud then nb.cloud.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,nebColor(t,0)),ColorSequenceKeypoint.new(1,nebColor(t,1.5))}) end
        if nb.groundEmitter then nb.groundEmitter.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,nebColor(t,0.7)),ColorSequenceKeypoint.new(1,nebColor(t,2.2))}) end
        for gi,g in ipairs(nb.groups) do
            local cfg=g.cfg; local n=#g.stars; local pos={}
            for i,s in ipairs(g.stars) do
                local a=t*cfg.speed+(i-1)*(math.pi*2/n)+cfg.phase
                local h=cfg.height+math.sin(t*0.8+i+cfg.phase)*cfg.amp
                local p=r.Position+Vector3.new(math.cos(a)*cfg.radius,h,math.sin(a)*cfg.radius); pos[i]=p
                local col=nebColor(t,gi*1.3+i*0.4)
                if s.part and s.part.Parent then s.part.CFrame=CFrame.new(p); s.part.Color=col end
                if s.light then s.light.Color=col end
            end
            for _,l in ipairs(g.lines) do
                if l.part and l.part.Parent then
                    local p1,p2=pos[l.a],pos[l.b]; local mid=(p1+p2)/2; local len=(p2-p1).Magnitude
                    l.part.Size=Vector3.new(0.045,0.045,len); l.part.CFrame=CFrame.new(mid,p2); l.part.Color=nebColor(t,gi*1.3+l.a*0.4)
                end
            end
        end
    end)
    visualInstances.nebula=nb
end
local function toggleNebula(s) states.nebula=s; if s then createNebula() else removeNebula() end end

updateVisualsColor = function(color)
    states.auraColor=color
    for _,s in ipairs(visualInstances.haloParts) do if s then s.Color=color end end
    for _,o in ipairs(visualInstances.auraParts) do
        if o then o.Color=color; local l=o:FindFirstChildOfClass("PointLight"); if l then l.Color=color end; local t=o:FindFirstChildOfClass("Trail"); if t then t.Color=ColorSequence.new(color) end end
    end
    for _,w in ipairs(visualInstances.wingsModels) do for _,f in ipairs(w.feathers) do if f.part then f.part.Color=color end end end
    if visualInstances.particlesEmitter then visualInstances.particlesEmitter.Color=ColorSequence.new(color) end
end
local function toggleHalo(s) states.halo=s; if s then createHalo() else removeHalo() end end
local function toggleAura(s) states.aura=s; if s then createAura() else removeAura() end end
local function toggleWings(s) states.wings=s; if s then createWings() else removeWings() end end
local function toggleAuraParticles(s) states.auraParticles=s; if s then createAuraParticles() else removeAuraParticles() end end
local function toggleColorCorrection(s) states.colorCorrection=s; if s then createColorCorrection() else removeColorCorrection() end end
local function toggleBloom(s) states.bloom=s; if s then createBloom() else removeBloom() end end

-- EXTRA AURAS
local function makeGeometry(kind, color, parent)
    local parts = {}
    local function mk(size, shape, transp)
        local p = Instance.new("Part")
        p.Size = size; p.Color = color; p.Material = Enum.Material.Neon
        p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.Transparency = transp or 0
        if shape then p.Shape = shape end
        p.Parent = parent; table.insert(parts, p); return p
    end
    local pose
    if kind == "bolts" then
        local bolts = {}
        for b = 1, 4 do
            local segs = {}
            for s = 1, 5 do table.insert(segs, mk(Vector3.new(0.08,0.08,1))) end
            table.insert(bolts, {segs=segs, b=b})
        end
        pose = function(t, base)
            for _, bolt in ipairs(bolts) do
                local ang = t*2 + bolt.b*math.pi/2
                local prev = base.Position + Vector3.new(math.cos(ang)*1.5, 2.5, math.sin(ang)*1.5)
                for s, seg in ipairs(bolt.segs) do
                    local nxt = prev + Vector3.new(math.sin(t*20+bolt.b*7+s*3)*0.4, -0.5, math.cos(t*18+bolt.b*5+s*2)*0.4)
                    local mid=(prev+nxt)/2; local d=nxt-prev; local len=d.Magnitude
                    seg.Size=Vector3.new(0.08,0.08,len); seg.CFrame=CFrame.new(mid,nxt)
                    seg.Transparency=0.1+0.4*math.abs(math.sin(t*10+bolt.b+s)); prev=nxt
                end
            end
        end
    elseif kind == "spikes" then
        local spikes = {}
        for i = 1, 8 do table.insert(spikes, {p=mk(Vector3.new(0.3,1.4,0.3)), i=i}) end
        pose = function(t, base)
            for _, s in ipairs(spikes) do
                local a = t*0.8+(s.i-1)/8*math.pi*2
                local pos = base.Position+Vector3.new(math.cos(a)*2, 0.5+math.sin(t+s.i)*0.3, math.sin(a)*2)
                s.p.CFrame = CFrame.new(pos)*CFrame.Angles(math.rad(20), a, 0)
            end
        end
    elseif kind == "tendrils" then
        local tend = {}
        for b = 1, 6 do
            local segs = {}
            for s = 1, 4 do table.insert(segs, mk(Vector3.new(0.15,0.15,1), nil, 0.3)) end
            table.insert(tend, {segs=segs, b=b})
        end
        pose = function(t, base)
            for _, td in ipairs(tend) do
                local ang = td.b*math.pi/3
                local prev = base.Position + Vector3.new(math.cos(ang)*1.2, -1, math.sin(ang)*1.2)
                for s, seg in ipairs(td.segs) do
                    local nxt = prev + Vector3.new(math.sin(t*2+td.b+s)*0.3, 0.7, math.cos(t*2+td.b+s)*0.3)
                    local mid=(prev+nxt)/2; local len=(nxt-prev).Magnitude
                    seg.Size=Vector3.new(0.15,0.15,len); seg.CFrame=CFrame.new(mid,nxt); prev=nxt
                end
            end
        end
    elseif kind == "beams" then
        local beams = {}
        for i = 1, 8 do table.insert(beams, {p=mk(Vector3.new(0.1,4,0.1), nil, 0.3), i=i}) end
        pose = function(t, base)
            for _, b in ipairs(beams) do
                local a = (b.i-1)/8*math.pi*2 + t*0.3
                b.p.CFrame = CFrame.new(base.Position+Vector3.new(math.cos(a)*1.8, 1, math.sin(a)*1.8))
                b.p.Transparency = 0.2+0.4*math.abs(math.sin(t*2+b.i))
            end
        end
    elseif kind == "shell" then
        local ball = mk(Vector3.new(4,4,4), Enum.PartType.Ball, 0.75)
        pose = function(t, base) ball.CFrame = CFrame.new(base.Position+Vector3.new(0,0.5,0)) end
    elseif kind == "shards" then
        local sh = {}
        for i = 1, 8 do table.insert(sh, {p=mk(Vector3.new(0.3,0.8,0.3)), i=i}) end
        pose = function(t, base)
            for _, s in ipairs(sh) do
                local a = t*1.2+(s.i-1)/8*math.pi*2
                local pos = base.Position+Vector3.new(math.cos(a)*2.2, 1+math.sin(t*1.5+s.i)*0.8, math.sin(a)*2.2)
                s.p.CFrame = CFrame.new(pos)*CFrame.Angles(t*2, a, t)
            end
        end
    elseif kind == "links" then
        local links = {}
        for i = 1, 12 do table.insert(links, {p=mk(Vector3.new(0.5,0.15,0.15), Enum.PartType.Cylinder), i=i}) end
        pose = function(t, base)
            for _, l in ipairs(links) do
                local a = t*0.8+(l.i-1)/12*math.pi*2
                local pos = base.Position+Vector3.new(math.cos(a)*2.2, 0.5, math.sin(a)*2.2)
                l.p.CFrame = CFrame.lookAt(pos, base.Position+Vector3.new(0,0.5,0))
            end
        end
    elseif kind == "runes" then
        local runes = {}
        local glyphs = {"ᚠ","","ᚦ","","ᚱ","","ᚲ","","ᚷ","","ᚹ",""}
        for i = 1, 8 do
            local p = mk(Vector3.new(0.1,0.1,0.1), nil, 1)
            local bb = Instance.new("BillboardGui"); bb.Size=UDim2.new(0,40,0,40); bb.AlwaysOnTop=true; bb.Parent=p
            local tl = Instance.new("TextLabel"); tl.Size=UDim2.new(1,0,1,0); tl.BackgroundTransparency=1
            tl.Text=glyphs[i]; tl.TextColor3=color; tl.TextSize=24; tl.Font=Enum.Font.GothamBold; tl.Parent=bb
            table.insert(runes, {p=p, i=i})
        end
        pose = function(t, base)
            for _, r in ipairs(runes) do
                local a = t*0.6+(r.i-1)/8*math.pi*2
                r.p.CFrame = CFrame.new(base.Position+Vector3.new(math.cos(a)*2.4, 1+math.sin(t+r.i)*0.5, math.sin(a)*2.4))
            end
        end
    elseif kind == "serpent" then
        local segs = {}
        for i = 1, 14 do table.insert(segs, {p=mk(Vector3.new(0.3,0.3,0.6), Enum.PartType.Ball), i=i}) end
        pose = function(t, base)
            for _, s in ipairs(segs) do
                local off = s.i/14
                local a = t*2 + off*math.pi*4
                local rad = 2 + math.sin(off*math.pi)*0.5
                local pos = base.Position+Vector3.new(math.cos(a)*rad, -1+off*3.5, math.sin(a)*rad)
                s.p.CFrame = CFrame.new(pos)
            end
        end
    elseif kind == "glitch" then
        local boxes = {}
        for i = 1, 10 do table.insert(boxes, {p=mk(Vector3.new(0.4,0.4,0.4), nil, 0.3), i=i, seed=i}) end
        pose = function(t, base)
            for _, b in ipairs(boxes) do
                local flick = math.sin(t*15+b.seed*7) > 0
                b.p.Transparency = flick and 0.2 or 0.8
                local a = b.seed*2.4 + math.floor(t*8)*0.3
                b.p.CFrame = CFrame.new(base.Position+Vector3.new(math.cos(a)*2, math.sin(b.seed*3+t)*1.5+1, math.sin(a)*2))
            end
        end
    end
    return {parts=parts, pose=pose}
end
local function addEmitter(parent, color, e)
    local em = Instance.new("ParticleEmitter")
    em.Texture = "rbxassetid://241876428"
    em.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(1, e.c2 or color)})
    em.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, e.s0 or 0.3), NumberSequenceKeypoint.new(1, e.s1 or 0.05)})
    em.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, e.tr or 0.3), NumberSequenceKeypoint.new(1, 1)})
    em.Lifetime = NumberRange.new(e.life or 1, (e.life or 1)+0.5)
    em.Rate = e.rate or 60
    em.Speed = NumberRange.new(e.sp0 or 0.5, e.sp1 or 2)
    em.SpreadAngle = Vector2.new(e.spread or 180, e.spread or 180)
    em.Acceleration = Vector3.new(0, e.ay or 0, 0)
    em.LightEmission = e.light or 1; em.LightInfluence = 0
    em.Parent = parent
    return em
end
local extraAuraDefs = {
    {name="Lightning", kind="bolts", color=Color3.fromRGB(120,200,255), emit={c2=Color3.fromRGB(255,255,255), rate=80, sp0=1, sp1=3, ay=0, s0=0.2}},
    {name="Inferno", kind="spikes", color=Color3.fromRGB(255,120,40), emit={c2=Color3.fromRGB(255,220,100), rate=120, sp0=1, sp1=3, ay=4, s0=0.4}},
    {name="Frost", kind="spikes", color=Color3.fromRGB(150,230,255), emit={c2=Color3.fromRGB(255,255,255), rate=70, sp0=0.3, sp1=1, ay=-1, s0=0.2}},
    {name="Shadow", kind="tendrils", color=Color3.fromRGB(40,40,60), emit={c2=Color3.fromRGB(20,20,30), rate=60, sp0=0.3, sp1=1, ay=1, s0=0.5, light=0.2, tr=0.5}},
    {name="Blood", kind="tendrils", color=Color3.fromRGB(180,20,30), emit={c2=Color3.fromRGB(120,0,10), rate=80, sp0=0.5, sp1=2, ay=-3, s0=0.25}},
    {name="Toxic", kind="shell", color=Color3.fromRGB(80,220,60), emit={c2=Color3.fromRGB(150,255,100), rate=70, sp0=0.5, sp1=1.5, ay=1, s0=0.3}},
    {name="Cosmic", kind="shell", color=Color3.fromRGB(150,80,255), emit={c2=Color3.fromRGB(255,255,255), rate=90, sp0=0.3, sp1=1, ay=0, s0=0.15}},
    {name="Plasma", kind="bolts", color=Color3.fromRGB(0,255,220), emit={c2=Color3.fromRGB(255,255,255), rate=80, sp0=1, sp1=3, ay=0, s0=0.2}},
    {name="Divine", kind="beams", color=Color3.fromRGB(255,220,120), emit={c2=Color3.fromRGB(255,255,200), rate=70, sp0=0.5, sp1=1.5, ay=2, s0=0.25}},
    {name="Void", kind="shell", color=Color3.fromRGB(20,10,30), emit={c2=Color3.fromRGB(120,40,200), rate=80, sp0=0.5, sp1=2, ay=0, s0=0.3, light=0.3}},
    {name="Crystal", kind="shards", color=Color3.fromRGB(180,120,255), emit={c2=Color3.fromRGB(255,255,255), rate=60, sp0=0.3, sp1=1, ay=0, s0=0.15}},
    {name="Storm", kind="bolts", color=Color3.fromRGB(220,230,255), emit={c2=Color3.fromRGB(150,180,255), rate=100, sp0=2, sp1=4, ay=-4, s0=0.15}},
    {name="Ocean", kind="tendrils", color=Color3.fromRGB(40,140,255), emit={c2=Color3.fromRGB(150,220,255), rate=70, sp0=0.5, sp1=1.5, ay=1, s0=0.3}},
    {name="Magma", kind="spikes", color=Color3.fromRGB(255,80,20), emit={c2=Color3.fromRGB(255,200,80), rate=90, sp0=1, sp1=2, ay=3, s0=0.3}},
    {name="Sakura", kind="tendrils", color=Color3.fromRGB(255,150,200), emit={c2=Color3.fromRGB(255,200,230), rate=60, sp0=0.3, sp1=1, ay=-1, s0=0.25}},
    {name="Blizzard", kind="tendrils", color=Color3.fromRGB(220,240,255), emit={c2=Color3.fromRGB(255,255,255), rate=120, sp0=1, sp1=3, ay=-2, s0=0.15}},
    {name="Phantom", kind="tendrils", color=Color3.fromRGB(120,130,150), emit={c2=Color3.fromRGB(80,90,110), rate=50, sp0=0.3, sp1=1, ay=1, s0=0.5, light=0.3, tr=0.5}},
    {name="Cyber", kind="glitch", color=Color3.fromRGB(0,255,180), emit={c2=Color3.fromRGB(255,0,200), rate=70, sp0=0.5, sp1=2, ay=0, s0=0.2}},
    {name="Rune", kind="runes", color=Color3.fromRGB(180,100,255), emit={c2=Color3.fromRGB(220,160,255), rate=50, sp0=0.3, sp1=1, ay=1, s0=0.2}},
    {name="Serpent", kind="serpent", color=Color3.fromRGB(60,220,120), emit={c2=Color3.fromRGB(150,255,180), rate=50, sp0=0.3, sp1=1, ay=0, s0=0.2}},
    {name="Chain", kind="links", color=Color3.fromRGB(160,160,170), emit=nil},
}
local extraByName = {}
for _, d in ipairs(extraAuraDefs) do extraByName[d.name] = d end
local function removeExtra(name)
    local ex = visualInstances.extra[name]; if not ex then return end
    if ex.conn then ex.conn:Disconnect() end
    for _, p in ipairs(ex.geo.parts) do if p and p.Parent then p:Destroy() end end
    if ex.emitter then ex.emitter:Destroy() end
    visualInstances.extra[name] = nil
end
local function createExtra(name)
    removeExtra(name)
    local def = extraByName[name]; if not def then return end
    local root = getRoot(); if not root then return end
    local geo = makeGeometry(def.kind, def.color, workspace)
    local emitter = nil
    if def.emit then emitter = addEmitter(root, def.color, def.emit) end
    local t = 0
    local conn = RunService.RenderStepped:Connect(function(dt)
        t = t + dt
        local r = getRoot(); if not r then return end
        geo.pose(t, CFrame.new(r.Position))
    end)
    visualInstances.extra[name] = {geo=geo, emitter=emitter, conn=conn}
end
local function toggleExtra(name, en) if en then createExtra(name) else removeExtra(name) end end
removeAllVisuals = function()
    removeHalo(); removeAura(); removeWings(); removeAuraParticles(); removeColorCorrection(); removeBloom(); removeNebula()
    local names = {}
    for name, _ in pairs(visualInstances.extra) do table.insert(names, name) end
    for _, name in ipairs(names) do removeExtra(name) end
end

-- ===== AURA COLOR =====
local function openAuraColorPicker()
    if auraColorGui then auraColorGui:Destroy() end
    auraColorGui = Instance.new("ScreenGui")
    auraColorGui.ResetOnSpawn=false; auraColorGui.IgnoreGuiInset=true; auraColorGui.DisplayOrder=2000; auraColorGui.Parent=CoreGui

    local f=Instance.new("Frame"); f.Size=UDim2.new(0,240,0,220); f.Position=UDim2.new(0.5,-120,0.5,-110)
    f.Active=true; f.Draggable=true; f.Parent=auraColorGui; applyLiquidGlass(f,12,0.5)

    local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-44,0,30); t.Position=UDim2.new(0,10,0,2)
    t.BackgroundTransparency=1; t.Text="Aura Color"; t.TextColor3=Color3.fromRGB(255,255,255)
    t.TextSize=14; t.Font=FONT_TITLE; t.BorderSizePixel=0; t.Parent=f; glassText(t)

    local cb=Instance.new("TextButton"); cb.Size=UDim2.new(0,28,0,24); cb.Position=UDim2.new(1,-34,0,5)
    cb.BackgroundColor3=Color3.fromRGB(180,60,60); cb.BackgroundTransparency=0.1; cb.Text="X"
    cb.TextColor3=Color3.fromRGB(255,255,255); cb.TextSize=13; cb.Font=FONT_TITLE; cb.BorderSizePixel=0; cb.Parent=f
    local cbc=Instance.new("UICorner"); cbc.CornerRadius=UDim.new(0,7); cbc.Parent=cb
    cb.MouseButton1Click:Connect(function() if auraColorGui then auraColorGui:Destroy() end; auraColorGui=nil end)

    local g=Instance.new("Frame"); g.Size=UDim2.new(1,-16,1,-46); g.Position=UDim2.new(0,8,0,38)
    g.BackgroundTransparency=1; g.BorderSizePixel=0; g.Parent=f
    local gl=Instance.new("UIGridLayout")
    gl.CellSize=UDim2.new(0.25,-4,0.5,-4); gl.CellPadding=UDim2.new(0,4,0,4)
    gl.FillDirection=Enum.FillDirection.Horizontal; gl.SortOrder=Enum.SortOrder.LayoutOrder; gl.Parent=g

    local colors={
        Color3.fromRGB(255,255,255), Color3.fromRGB(0,180,255),
        Color3.fromRGB(255,100,255), Color3.fromRGB(255,220,50),
        Color3.fromRGB(255,50,50),   Color3.fromRGB(50,255,100),
        Color3.fromRGB(180,100,255), Color3.fromRGB(255,150,50),
    }

    for _,c in ipairs(colors) do
        local b=Instance.new("TextButton")
        b.BackgroundColor3=c; b.BackgroundTransparency=0; b.Text=""; b.BorderSizePixel=0
        b.AutoButtonColor=false; b.Parent=g
        local bc=Instance.new("UICorner"); bc.CornerRadius=UDim.new(0,8); bc.Parent=b
        local bs=Instance.new("UIStroke"); bs.Thickness=1.5; bs.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        bs.Color=Color3.fromRGB(255,255,255); bs.Parent=b
        local sel = (states.auraColor == c)
        bs.Transparency = sel and 0 or 0.8
        b.MouseEnter:Connect(function() if not sel then bs.Transparency=0.45 end end)
        b.MouseLeave:Connect(function() if not sel then bs.Transparency=0.8 end end)
        b.MouseButton1Click:Connect(function()
            updateVisualsColor(c)
            if auraColorGui then auraColorGui:Destroy() end; auraColorGui=nil
        end)
    end
end

-- =============================================
-- КАМЕРА / AIMBOT
-- =============================================
local thirdPersonDist=12; local thirdPersonOffset=Vector3.new(0,2,0)
local thirdPersonConn=nil; local thirdPersonCharAddedConn=nil; local aimbotTargetPosition=nil
local function makeCharacterVisible(char)
    if not char then return end
    local fp=char:FindFirstChild("FirstPersonAccessory"); if fp then fp:Destroy() end
    for _,p in ipairs(char:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier=0 end end
    for _,a in ipairs(char:GetChildren()) do if a:IsA("Accessory") then local h=a:FindFirstChild("Handle"); if h then h.LocalTransparencyModifier=0 end end end
end
local function enableThirdPerson()
    local char=LocalPlayer.Character; if not char then return end
    local hum=char:FindFirstChildOfClass("Humanoid"); if not hum then return end
    makeCharacterVisible(char)
    thirdPersonCharAddedConn=LocalPlayer.CharacterAdded:Connect(function(nc) nc:WaitForChild("Humanoid"); task.wait(0.5); makeCharacterVisible(nc) end)
    workspace.CurrentCamera.CameraType=Enum.CameraType.Custom; workspace.CurrentCamera.CameraSubject=hum
    thirdPersonConn=RunService.RenderStepped:Connect(function()
        local cam=workspace.CurrentCamera; local c2=LocalPlayer.Character; if not c2 then return end
        local h2=c2:FindFirstChildOfClass("Humanoid"); local r2=c2:FindFirstChild("HumanoidRootPart"); if not h2 or not r2 then return end
        if cam.CameraType~=Enum.CameraType.Custom then cam.CameraType=Enum.CameraType.Custom end
        if cam.CameraSubject~=h2 then cam.CameraSubject=h2 end
        makeCharacterVisible(c2)
        local hp=r2.Position+thirdPersonOffset; local np=hp-cam.CFrame.LookVector*thirdPersonDist
        cam.CFrame=CFrame.new(np, aimbotTargetPosition or hp)
    end)
end
local function disableThirdPerson()
    if thirdPersonConn then thirdPersonConn:Disconnect(); thirdPersonConn=nil end
    if thirdPersonCharAddedConn then thirdPersonCharAddedConn:Disconnect(); thirdPersonCharAddedConn=nil end
    workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
    workspace.CurrentCamera.CameraSubject=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
end

local function findClosestToCenter()
    local cam=workspace.CurrentCamera; if not cam then return nil end
    local myRoot=getRoot(); if not myRoot then return nil end
    local myPos=myRoot.Position
    local mp=UserInputService:GetMouseLocation()
    local center=Vector2.new(mp.X,mp.Y)
    local closest,bestScore=nil,states.aimbotFOV
    for _,pl in ipairs(Players:GetPlayers()) do
        if pl~=LocalPlayer then
            local c=pl.Character
            if c then
                local h=c:FindFirstChild("Head")
                local hu=c:FindFirstChildOfClass("Humanoid")
                local hrp=c:FindFirstChild("HumanoidRootPart")
                if h and hu and hrp and hu.Health>0 then
                    local worldDist=(myPos-hrp.Position).Magnitude
                    if worldDist<=states.aimbotRange then
                        local sp,on=cam:WorldToScreenPoint(h.Position)
                        if on and sp.Z>0 then
                            local d=(center-Vector2.new(sp.X,sp.Y)).Magnitude
                            if d<bestScore then closest=h; bestScore=d end
                        end
                    end
                end
            end
        end
    end
    return closest
end

local AIMBOT_BIND = "MAYAMI_Aim_"..HttpService:GenerateGUID(false)
local aimbotBound = false

local function stopAimbot()
    if aimbotBound then
        pcall(function() RunService:UnbindFromRenderStep(AIMBOT_BIND) end)
        aimbotBound = false
    end
    states.aimbotTarget=nil; aimbotTargetPosition=nil
end

local function startAimbot()
    stopAimbot()
    RunService:BindToRenderStep(AIMBOT_BIND, Enum.RenderPriority.Camera.Value + 1, function()
        if not states.aimbot then aimbotTargetPosition=nil; return end
        local head = findClosestToCenter()
        if head and head.Parent then
            states.aimbotTarget = head
            local aimPos = head.Position
            aimbotTargetPosition = aimPos
            if not states.thirdperson then
                local cam = workspace.CurrentCamera
                if cam then
                    local goal = CFrame.new(cam.CFrame.Position, aimPos)
                    local s = states.aimbotSmoothness
                    if s >= 1 then cam.CFrame = goal else cam.CFrame = cam.CFrame:Lerp(goal, s) end
                    cam.Focus = CFrame.new(aimPos)
                end
            end
        else
            states.aimbotTarget=nil; aimbotTargetPosition=nil
        end
    end)
    aimbotBound = true
end

local function startAutoaim()
    if states.autoaimConn then states.autoaimConn:Disconnect() end
    states.autoaimConn=RunService.Heartbeat:Connect(function()
        if not states.autoaim then return end
        local now=tick(); if now-states.lastAutoaimShot<states.autoaimDelay then return end
        local t=findClosestToCenter()
        if t then
            local c=LocalPlayer.Character; if not c then return end
            local r=c:FindFirstChild("HumanoidRootPart"); if not r then return end
            local rp=RaycastParams.new(); rp.FilterType=Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances={c}
            local res=workspace:Raycast(r.Position,(t.Position-r.Position).Unit*500,rp)
            local can=false
            if res and res.Instance then local hc=res.Instance:FindFirstAncestorOfClass("Model"); if hc and hc==t.Parent then can=true end
            elseif not res then can=true end
            if can then states.lastAutoaimShot=now; pcall(function() VirtualUser:ClickButton1(Vector2.new(UserInputService:GetMouseLocation().X,UserInputService:GetMouseLocation().Y)) end) end
        end
    end)
end
local function stopAutoaim() if states.autoaimConn then states.autoaimConn:Disconnect(); states.autoaimConn=nil end end
local function startFreecam()
    local c=LocalPlayer.Character; if not c then return end
    local r=c:FindFirstChild("HumanoidRootPart"); if not r then return end
    local cam=workspace.CurrentCamera; cam.CameraType=Enum.CameraType.Scriptable; cam.CFrame=r.CFrame+Vector3.new(0,5,10)
    local yaw,pitch=0,0; local _,y,_=cam.CFrame:ToEulerAnglesYXZ(); yaw=y
    local rmb=false; local last=Vector2.new(0,0); local sens=0.003
    states.freecamConn=RunService.RenderStepped:Connect(function(dt)
        if not states.freecam then return end
        local md=Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then md+=cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then md-=cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then md-=cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then md+=cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then md+=Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then md-=Vector3.yAxis end
        if md.Magnitude>0 then cam.CFrame=cam.CFrame+md.Unit*states.freecamSpeed*dt end
        if rmb then
            local cur=UserInputService:GetMouseLocation(); local d=cur-last
            yaw=yaw-d.X*sens; pitch=math.clamp(pitch-d.Y*sens,-math.pi/2+0.01,math.pi/2-0.01)
            cam.CFrame=CFrame.new(cam.CFrame.Position)*CFrame.Angles(pitch,yaw,0); last=cur
        end
    end)
    states.freecamMouseConn=UserInputService.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton2 then rmb=true; last=UserInputService:GetMouseLocation() end end)
    UserInputService.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton2 then rmb=false end end)
end
local function stopFreecam()
    if states.freecamConn then states.freecamConn:Disconnect(); states.freecamConn=nil end
    if states.freecamMouseConn then states.freecamMouseConn:Disconnect(); states.freecamMouseConn=nil end
    workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
    local c=LocalPlayer.Character; if c then local h=c:FindFirstChildOfClass("Humanoid"); if h then workspace.CurrentCamera.CameraSubject=h end end
end

-- MISC helpers
local function startChatSpy()
    states.chatspyGui=Instance.new("ScreenGui"); states.chatspyGui.ResetOnSpawn=false; states.chatspyGui.IgnoreGuiInset=true
    states.chatspyGui.DisplayOrder=1500; states.chatspyGui.Parent=CoreGui
    local f=Instance.new("Frame"); f.Size=UDim2.new(0,300,0,200); f.Position=UDim2.new(0,10,1,-210)
    f.Parent=states.chatspyGui; applyLiquidGlass(f,10,0.5)
    local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,0,0,20); t.BackgroundTransparency=1
    t.Text="Chat Spy"; t.TextColor3=Color3.fromRGB(255,255,255); t.TextSize=12; t.Font=FONT_TITLE; t.Parent=f; glassText(t)
    local sc=Instance.new("ScrollingFrame"); sc.Size=UDim2.new(1,-10,1,-30); sc.Position=UDim2.new(0,5,0,25)
    sc.BackgroundTransparency=1; sc.BorderSizePixel=0
    sc.ScrollBarThickness=3; sc.CanvasSize=UDim2.new(0,0,0,0); sc.AutomaticCanvasSize=Enum.AutomaticSize.Y; sc.Parent=f
    local ly=Instance.new("UIListLayout"); ly.Padding=UDim.new(0,2); ly.Parent=sc
    states.chatspyConn=game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.OnMessageDoneFiltering.OnClientEvent:Connect(function(md)
        if md.SpeakerUserId~=LocalPlayer.UserId then
            local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,0,0,20); l.BackgroundTransparency=1
            l.Text=md.FromSpeaker..": "..md.Message; l.TextColor3=Color3.fromRGB(255,255,255); l.TextSize=11; l.Font=FONT_ITALIC
            l.TextXAlignment=Enum.TextXAlignment.Left; l.Parent=sc; glassText(l,0.6)
        end
    end)
end
local function stopChatSpy()
    if states.chatspyConn then states.chatspyConn:Disconnect(); states.chatspyConn=nil end
    if states.chatspyGui then states.chatspyGui:Destroy(); states.chatspyGui=nil end
end
local function startNightVision()
    states.nightvision = true
    nvApply()
end
local function stopNightVision()
    states.nightvision = false
    if states.nightvisionObj then pcall(function() states.nightvisionObj:Destroy() end); states.nightvisionObj=nil end
    local old = Lighting:FindFirstChild("MAYAMI_NV"); if old then old:Destroy() end
end
local function stopSpectate()
    states.spectate=false; states.spectateTarget=nil
    if states.spectateConn then states.spectateConn:Disconnect(); states.spectateConn=nil end
    local c=LocalPlayer.Character; if c then local h=c:FindFirstChildOfClass("Humanoid"); if h then workspace.CurrentCamera.CameraSubject=h; workspace.CurrentCamera.CameraType=Enum.CameraType.Custom end end
end
local function startSpectate(tp)
    stopSpectate(); states.spectate=true; states.spectateTarget=tp
    states.spectateConn=RunService.RenderStepped:Connect(function()
        if not states.spectate or not states.spectateTarget then return end
        local tc=states.spectateTarget.Character; if not tc then return end
        local th=tc:FindFirstChildOfClass("Humanoid"); if th then workspace.CurrentCamera.CameraSubject=th; workspace.CurrentCamera.CameraType=Enum.CameraType.Follow end
    end)
end

-- ===== SPECTATE LIST =====
local function openSpectateList()
    if spectateGui then spectateGui:Destroy() end
    spectateGui=Instance.new("ScreenGui"); spectateGui.ResetOnSpawn=false; spectateGui.IgnoreGuiInset=true
    spectateGui.DisplayOrder=2000; spectateGui.Parent=CoreGui

    local lf=Instance.new("Frame"); lf.Size=UDim2.new(0,250,0,330)
    lf.Position = spectateListPos or UDim2.new(0.5,-125,0.5,-165)
    lf.Active=true; lf.Draggable=true; lf.Parent=spectateGui; applyLiquidGlass(lf,12,0.5)

    lf:GetPropertyChangedSignal("Position"):Connect(function()
        if lf and lf.Parent then spectateListPos = lf.Position end
    end)

    local lt=Instance.new("TextLabel"); lt.Size=UDim2.new(1,-30,0,30); lt.BackgroundTransparency=1
    lt.Text="Spectate Player"; lt.TextColor3=Color3.fromRGB(255,255,255); lt.TextSize=14; lt.Font=FONT_TITLE; lt.BorderSizePixel=0; lt.Parent=lf; glassText(lt)
    local cb=Instance.new("TextButton"); cb.Size=UDim2.new(0,30,0,30); cb.Position=UDim2.new(1,-30,0,0)
    cb.BackgroundColor3=Color3.fromRGB(180,60,60); cb.Text="X"; cb.TextColor3=Color3.fromRGB(255,255,255); cb.TextSize=14; cb.Font=FONT_TITLE; cb.BorderSizePixel=0; cb.Parent=lf
    local cbc=Instance.new("UICorner"); cbc.CornerRadius=UDim.new(0,8); cbc.Parent=cb
    cb.MouseButton1Click:Connect(function() stopSpectate(); if spectateGui then spectateGui:Destroy() end; spectateGui=nil end)
    local sb=Instance.new("TextButton"); sb.Size=UDim2.new(1,-10,0,30); sb.Position=UDim2.new(0,5,0,35)
    sb.BackgroundColor3=GLASS_TINT; sb.BackgroundTransparency=dens(0.5); sb.Text="STOP SPECTATING"; sb.TextColor3=Color3.fromRGB(255,255,255); sb.TextSize=12; sb.Font=FONT_TITLE; sb.BorderSizePixel=0; sb.Parent=lf; glassText(sb)
    local sbc=Instance.new("UICorner"); sbc.CornerRadius=UDim.new(0,8); sbc.Parent=sb
    sb.MouseButton1Click:Connect(function() stopSpectate(); openSpectateList() end)
    local ls=Instance.new("ScrollingFrame"); ls.Size=UDim2.new(1,-10,1,-75); ls.Position=UDim2.new(0,5,0,70)
    ls.BackgroundTransparency=1; ls.BorderSizePixel=0; ls.ScrollBarThickness=4; ls.Parent=lf
    local ll=Instance.new("UIListLayout"); ll.Padding=UDim.new(0,3); ll.Parent=ls
    for _,pl in ipairs(Players:GetPlayers()) do
        if pl~=LocalPlayer then
            local isS=states.spectateTarget==pl
            local pb=Instance.new("TextButton"); pb.Size=UDim2.new(1,-10,0,30)
            pb.BackgroundColor3=GLASS_TINT; pb.BackgroundTransparency=dens(isS and 0.4 or 0.65)
            pb.Text=pl.Name..(isS and " [WATCHING]" or ""); pb.TextColor3=Color3.fromRGB(255,255,255); pb.TextSize=11; pb.Font=FONT_ITALIC; pb.BorderSizePixel=0; pb.Parent=ls; glassText(pb,0.6)
            local pc=Instance.new("UICorner"); pc.CornerRadius=UDim.new(0,6); pc.Parent=pb
            local pbs=Instance.new("UIStroke"); pbs.Thickness=1.5; pbs.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
            pbs.Color=Color3.fromRGB(255,255,255); pbs.Transparency=isS and 0 or 0.8; pbs.Parent=pb
            pb.MouseButton1Click:Connect(function()
                if isS then stopSpectate() else startSpectate(pl) end
                openSpectateList()
            end)
        end
    end
    ls.CanvasSize=UDim2.new(0,0,0,ll.AbsoluteContentSize.Y+10)
    ls:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        if ls and ls.Parent then spectateListScroll = ls.CanvasPosition.Y end
    end)
    task.defer(function()
        if ls and ls.Parent then ls.CanvasPosition = Vector2.new(0, spectateListScroll) end
    end)
end

local function openChatSpamWindow()
    if chatspamGui then chatspamGui:Destroy() end
    chatspamGui=Instance.new("ScreenGui"); chatspamGui.ResetOnSpawn=false; chatspamGui.IgnoreGuiInset=true
    chatspamGui.DisplayOrder=2000; chatspamGui.Parent=CoreGui
    local f=Instance.new("Frame"); f.Size=UDim2.new(0,300,0,120); f.Position=UDim2.new(0.5,-150,0.5,-60)
    f.Active=true; f.Draggable=true; f.Parent=chatspamGui; applyLiquidGlass(f,12,0.5)
    local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-30,0,30); t.BackgroundTransparency=1
    t.Text="Chat Spammer"; t.TextColor3=Color3.fromRGB(255,255,255); t.TextSize=14; t.Font=FONT_TITLE; t.BorderSizePixel=0; t.Parent=f; glassText(t)
    local cb=Instance.new("TextButton"); cb.Size=UDim2.new(0,30,0,30); cb.Position=UDim2.new(1,-30,0,0)
    cb.BackgroundColor3=Color3.fromRGB(180,60,60); cb.Text="X"; cb.TextColor3=Color3.fromRGB(255,255,255); cb.TextSize=14; cb.Font=FONT_TITLE; cb.BorderSizePixel=0; cb.Parent=f
    local cbc=Instance.new("UICorner"); cbc.CornerRadius=UDim.new(0,8); cbc.Parent=cb
    cb.MouseButton1Click:Connect(function() if chatspamGui then chatspamGui:Destroy() end; chatspamGui=nil end)
    local tb=Instance.new("TextBox"); tb.Size=UDim2.new(1,-20,0,35); tb.Position=UDim2.new(0,10,0,40)
    tb.BackgroundColor3=GLASS_TINT; tb.BackgroundTransparency=dens(0.6); tb.Text=states.spamMessage; tb.PlaceholderText="Enter message..."
    tb.PlaceholderColor3=Color3.fromRGB(220,220,220); tb.TextColor3=Color3.fromRGB(255,255,255); tb.TextSize=14; tb.Font=FONT_ITALIC
    tb.BorderSizePixel=0; tb.ClearTextOnFocus=false; tb.Parent=f
    local tbc=Instance.new("UICorner"); tbc.CornerRadius=UDim.new(0,8); tbc.Parent=tb
    local st=Instance.new("TextButton"); st.Size=UDim2.new(0.5,-5,0,30); st.Position=UDim2.new(0,10,0,82)
    st.BackgroundColor3=GLASS_TINT; st.BackgroundTransparency=dens(0.5); st.Text="Start"; st.TextColor3=Color3.fromRGB(255,255,255); st.TextSize=13; st.Font=FONT_TITLE; st.BorderSizePixel=0; st.Parent=f; glassText(st)
    local stc=Instance.new("UICorner"); stc.CornerRadius=UDim.new(0,8); stc.Parent=st
    local sp=Instance.new("TextButton"); sp.Size=UDim2.new(0.5,-5,0,30); sp.Position=UDim2.new(0.5,0,0,82)
    sp.BackgroundColor3=GLASS_TINT; sp.BackgroundTransparency=dens(0.5); sp.Text="Stop"; sp.TextColor3=Color3.fromRGB(255,255,255); sp.TextSize=13; sp.Font=FONT_TITLE; sp.BorderSizePixel=0; sp.Parent=f; glassText(sp)
    local spc=Instance.new("UICorner"); spc.CornerRadius=UDim.new(0,8); spc.Parent=sp
    st.MouseButton1Click:Connect(function()
        states.spamMessage=tb.Text; states.chatspam=true
        states.chatspamConn=task.spawn(function() while states.chatspam do task.wait(0.5); pcall(function() game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(states.spamMessage,"All") end) end end)
    end)
    sp.MouseButton1Click:Connect(function() states.chatspam=false; if states.chatspamConn then task.cancel(states.chatspamConn); states.chatspamConn=nil end end)
end
local function startAntiKick() states.antikickConn=LocalPlayer.OnTeleport:Connect(function() task.wait(0.1) end) end
local function stopAntiKick() if states.antikickConn then states.antikickConn:Disconnect(); states.antikickConn=nil end end
local function removeNameTag() if states.nameTag then states.nameTag:Destroy(); states.nameTag=nil end end
local function createNameTag(text)
    removeNameTag()
    local c=LocalPlayer.Character; if not c then return end
    local h=c:FindFirstChild("Head"); if not h then return end
    local bb=Instance.new("BillboardGui"); bb.Size=UDim2.new(0,200,0,40); bb.StudsOffset=Vector3.new(0,3,0)
    bb.AlwaysOnTop=true; bb.MaxDistance=100; bb.Parent=h
    local tl=Instance.new("TextLabel"); tl.Size=UDim2.new(1,0,1,0); tl.BackgroundTransparency=1; tl.Text=text
    tl.TextColor3=Color3.fromRGB(100,200,255); tl.TextSize=20; tl.Font=FONT_TITLE
    tl.TextStrokeTransparency=0.3; tl.TextStrokeColor3=Color3.fromRGB(0,0,0); tl.Parent=bb
    states.nameTag=bb
end
local function openNameChangeWindow()
    if nameChangeGui then nameChangeGui:Destroy() end
    nameChangeGui=Instance.new("ScreenGui"); nameChangeGui.ResetOnSpawn=false; nameChangeGui.IgnoreGuiInset=true
    nameChangeGui.DisplayOrder=2000; nameChangeGui.Parent=CoreGui
    local f=Instance.new("Frame"); f.Size=UDim2.new(0,300,0,120); f.Position=UDim2.new(0.5,-150,0.5,-60)
    f.Active=true; f.Draggable=true; f.Parent=nameChangeGui; applyLiquidGlass(f,12,0.5)
    local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-30,0,30); t.BackgroundTransparency=1
    t.Text="Change Name Tag"; t.TextColor3=Color3.fromRGB(255,255,255); t.TextSize=14; t.Font=FONT_TITLE; t.BorderSizePixel=0; t.Parent=f; glassText(t)
    local cb=Instance.new("TextButton"); cb.Size=UDim2.new(0,30,0,30); cb.Position=UDim2.new(1,-30,0,0)
    cb.BackgroundColor3=Color3.fromRGB(180,60,60); cb.Text="X"; cb.TextColor3=Color3.fromRGB(255,255,255); cb.TextSize=14; cb.Font=FONT_TITLE; cb.BorderSizePixel=0; cb.Parent=f
    local cbc=Instance.new("UICorner"); cbc.CornerRadius=UDim.new(0,8); cbc.Parent=cb
    cb.MouseButton1Click:Connect(function() if nameChangeGui then nameChangeGui:Destroy() end; nameChangeGui=nil end)
    local tb=Instance.new("TextBox"); tb.Size=UDim2.new(1,-20,0,35); tb.Position=UDim2.new(0,10,0,40)
    tb.BackgroundColor3=GLASS_TINT; tb.BackgroundTransparency=dens(0.6); tb.Text=""; tb.PlaceholderText="Enter name..."
    tb.PlaceholderColor3=Color3.fromRGB(220,220,220); tb.TextColor3=Color3.fromRGB(255,255,255); tb.TextSize=14; tb.Font=FONT_ITALIC
    tb.BorderSizePixel=0; tb.ClearTextOnFocus=false; tb.Parent=f
    local tbc=Instance.new("UICorner"); tbc.CornerRadius=UDim.new(0,8); tbc.Parent=tb
    local ap=Instance.new("TextButton"); ap.Size=UDim2.new(0.5,-5,0,30); ap.Position=UDim2.new(0,10,0,82)
    ap.BackgroundColor3=GLASS_TINT; ap.BackgroundTransparency=dens(0.5); ap.Text="Apply"; ap.TextColor3=Color3.fromRGB(255,255,255); ap.TextSize=13; ap.Font=FONT_TITLE; ap.BorderSizePixel=0; ap.Parent=f; glassText(ap)
    local apc=Instance.new("UICorner"); apc.CornerRadius=UDim.new(0,8); apc.Parent=ap
    local ca=Instance.new("TextButton"); ca.Size=UDim2.new(0.5,-5,0,30); ca.Position=UDim2.new(0.5,0,0,82)
    ca.BackgroundColor3=GLASS_TINT; ca.BackgroundTransparency=dens(0.5); ca.Text="Cancel"; ca.TextColor3=Color3.fromRGB(255,255,255); ca.TextSize=13; ca.Font=FONT_TITLE; ca.BorderSizePixel=0; ca.Parent=f; glassText(ca)
    local cac=Instance.new("UICorner"); cac.CornerRadius=UDim.new(0,8); cac.Parent=ca
    local function applyName() local txt=tb.Text:sub(1,30); if txt~="" then createNameTag(txt); if nameChangeGui then nameChangeGui:Destroy() end; nameChangeGui=nil end end
    ap.MouseButton1Click:Connect(applyName)
    ca.MouseButton1Click:Connect(function() if nameChangeGui then nameChangeGui:Destroy() end; nameChangeGui=nil end)
    tb.FocusLost:Connect(function(ep) if ep then applyName() end end)
    task.wait(0.1); tb:CaptureFocus()
end
local function openFOVChanger()
    if fovGui then fovGui:Destroy() end
    fovGui=Instance.new("ScreenGui"); fovGui.ResetOnSpawn=false; fovGui.IgnoreGuiInset=true
    fovGui.DisplayOrder=2000; fovGui.Parent=CoreGui
    local f=Instance.new("Frame"); f.Size=UDim2.new(0,320,0,150); f.Position=UDim2.new(0.5,-160,0.5,-75)
    f.Active=true; f.Draggable=true; f.Parent=fovGui; applyLiquidGlass(f,12,0.5)
    local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-30,0,30); t.BackgroundTransparency=1
    t.Text="FOV Changer"; t.TextColor3=Color3.fromRGB(255,255,255); t.TextSize=14; t.Font=FONT_TITLE; t.BorderSizePixel=0; t.Parent=f; glassText(t)
    local cb=Instance.new("TextButton"); cb.Size=UDim2.new(0,30,0,30); cb.Position=UDim2.new(1,-30,0,0)
    cb.BackgroundColor3=Color3.fromRGB(180,60,60); cb.Text="X"; cb.TextColor3=Color3.fromRGB(255,255,255); cb.TextSize=14; cb.Font=FONT_TITLE; cb.BorderSizePixel=0; cb.Parent=f
    local cbc=Instance.new("UICorner"); cbc.CornerRadius=UDim.new(0,8); cbc.Parent=cb
    cb.MouseButton1Click:Connect(function() if fovGui then fovGui:Destroy() end; fovGui=nil end)
    local vl=Instance.new("TextLabel"); vl.Size=UDim2.new(1,-20,0,30); vl.Position=UDim2.new(0,10,0,40)
    vl.BackgroundColor3=GLASS_TINT; vl.BackgroundTransparency=dens(0.6); vl.Text="FOV: "..workspace.CurrentCamera.FieldOfView
    vl.TextColor3=Color3.fromRGB(255,255,255); vl.TextSize=14; vl.Font=FONT_TEXT; vl.BorderSizePixel=0; vl.Parent=f; glassText(vl)
    local vlc=Instance.new("UICorner"); vlc.CornerRadius=UDim.new(0,8); vlc.Parent=vl
    local tr=Instance.new("Frame"); tr.Size=UDim2.new(1,-40,0,12); tr.Position=UDim2.new(0,20,0,85)
    tr.BackgroundColor3=GLASS_TINT; tr.BackgroundTransparency=dens(0.5); tr.BorderSizePixel=0; tr.Parent=f
    local trc=Instance.new("UICorner"); trc.CornerRadius=UDim.new(1,0); trc.Parent=tr
    local ir=(workspace.CurrentCamera.FieldOfView-10)/110
    local fi=Instance.new("Frame"); fi.Size=UDim2.new(ir,0,1,0); fi.BackgroundColor3=Color3.fromRGB(120,200,255); fi.BackgroundTransparency=0.3; fi.BorderSizePixel=0; fi.Parent=tr
    local fic=Instance.new("UICorner"); fic.CornerRadius=UDim.new(1,0); fic.Parent=fi
    local kn=Instance.new("Frame"); kn.Size=UDim2.new(0,18,0,18); kn.Position=UDim2.new(ir,-9,0.5,-9); kn.BackgroundColor3=GLASS_LIGHT; kn.BackgroundTransparency=dens(0.2); kn.BorderSizePixel=0; kn.Parent=tr
    local knc=Instance.new("UICorner"); knc.CornerRadius=UDim.new(1,0); knc.Parent=kn
    local drag=false
    local function upd(mx)
        local rel=math.clamp((mx-tr.AbsolutePosition.X)/tr.AbsoluteSize.X,0,1); local fov=math.floor(10+110*rel)
        fi.Size=UDim2.new(rel,0,1,0); kn.Position=UDim2.new(rel,-9,0.5,-9); vl.Text="FOV: "..fov; workspace.CurrentCamera.FieldOfView=fov
    end
    kn.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true end end)
    tr.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true; upd(i.Position.X) end end)
    UserInputService.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)
    UserInputService.InputChanged:Connect(function(i) if drag and i.UserInputType==Enum.UserInputType.MouseMovement then upd(i.Position.X) end end)
end
local function openTimeChanger()
    if timeGui then timeGui:Destroy() end
    timeGui=Instance.new("ScreenGui"); timeGui.ResetOnSpawn=false; timeGui.IgnoreGuiInset=true
    timeGui.DisplayOrder=2000; timeGui.Parent=CoreGui
    local f=Instance.new("Frame"); f.Size=UDim2.new(0,320,0,150); f.Position=UDim2.new(0.5,-160,0.5,-75)
    f.Active=true; f.Draggable=true; f.Parent=timeGui; applyLiquidGlass(f,12,0.5)
    local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-30,0,30); t.BackgroundTransparency=1
    t.Text="Time Changer"; t.TextColor3=Color3.fromRGB(255,255,255); t.TextSize=14; t.Font=FONT_TITLE; t.BorderSizePixel=0; t.Parent=f; glassText(t)
    local cb=Instance.new("TextButton"); cb.Size=UDim2.new(0,30,0,30); cb.Position=UDim2.new(1,-30,0,0)
    cb.BackgroundColor3=Color3.fromRGB(180,60,60); cb.Text="X"; cb.TextColor3=Color3.fromRGB(255,255,255); cb.TextSize=14; cb.Font=FONT_TITLE; cb.BorderSizePixel=0; cb.Parent=f
    local cbc=Instance.new("UICorner"); cbc.CornerRadius=UDim.new(0,8); cbc.Parent=cb
    cb.MouseButton1Click:Connect(function() if timeGui then timeGui:Destroy() end; timeGui=nil end)
    local vl=Instance.new("TextLabel"); vl.Size=UDim2.new(1,-20,0,30); vl.Position=UDim2.new(0,10,0,40)
    vl.BackgroundColor3=GLASS_TINT; vl.BackgroundTransparency=dens(0.6); vl.Text="Time: "..string.format("%.1f",Lighting.ClockTime)
    vl.TextColor3=Color3.fromRGB(255,255,255); vl.TextSize=14; vl.Font=FONT_TEXT; vl.BorderSizePixel=0; vl.Parent=f; glassText(vl)
    local vlc=Instance.new("UICorner"); vlc.CornerRadius=UDim.new(0,8); vlc.Parent=vl
    local tr=Instance.new("Frame"); tr.Size=UDim2.new(1,-40,0,12); tr.Position=UDim2.new(0,20,0,85)
    tr.BackgroundColor3=GLASS_TINT; tr.BackgroundTransparency=dens(0.5); tr.BorderSizePixel=0; tr.Parent=f
    local trc=Instance.new("UICorner"); trc.CornerRadius=UDim.new(1,0); trc.Parent=tr
    local ir=Lighting.ClockTime/24
    local fi=Instance.new("Frame"); fi.Size=UDim2.new(ir,0,1,0); fi.BackgroundColor3=Color3.fromRGB(120,200,255); fi.BackgroundTransparency=0.3; fi.BorderSizePixel=0; fi.Parent=tr
    local fic=Instance.new("UICorner"); fic.CornerRadius=UDim.new(1,0); fic.Parent=fi
    local kn=Instance.new("Frame"); kn.Size=UDim2.new(0,18,0,18); kn.Position=UDim2.new(ir,-9,0.5,-9); kn.BackgroundColor3=GLASS_LIGHT; kn.BackgroundTransparency=dens(0.2); kn.BorderSizePixel=0; kn.Parent=tr
    local knc=Instance.new("UICorner"); knc.CornerRadius=UDim.new(1,0); knc.Parent=kn
    local drag=false
    local function upd(mx)
        local rel=math.clamp((mx-tr.AbsolutePosition.X)/tr.AbsoluteSize.X,0,1); local tm=rel*24
        fi.Size=UDim2.new(rel,0,1,0); kn.Position=UDim2.new(rel,-9,0.5,-9); vl.Text=string.format("Time: %.1f",tm); Lighting.ClockTime=tm
    end
    kn.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true end end)
    tr.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true; upd(i.Position.X) end end)
    UserInputService.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)
    UserInputService.InputChanged:Connect(function(i) if drag and i.UserInputType==Enum.UserInputType.MouseMovement then upd(i.Position.X) end end)
end
local function stopCurrentEmote()
    if states.emoteTrack then pcall(function() states.emoteTrack:Stop() end); states.emoteTrack=nil end
    states.currentEmote=nil
end
local function playEmote(id)
    stopCurrentEmote()
    local c=LocalPlayer.Character; if not c then return end
    local h=c:FindFirstChildOfClass("Humanoid"); if not h then return end
    local an=h:FindFirstChildOfClass("Animator"); if not an then an=Instance.new("Animator"); an.Parent=h end
    local a=Instance.new("Animation"); a.AnimationId=id
    local ok,tr=pcall(function() return an:LoadAnimation(a) end)
    if ok and tr then tr.Looped=true; tr:Play(); states.emoteTrack=tr; states.currentEmote=id end
end
local function openEmotesMenu()
    if states.emotesGui then states.emotesGui:Destroy() end
    states.emotesGui=Instance.new("ScreenGui"); states.emotesGui.ResetOnSpawn=false; states.emotesGui.IgnoreGuiInset=true
    states.emotesGui.DisplayOrder=2000; states.emotesGui.Parent=CoreGui
    local ef=Instance.new("Frame"); ef.Size=UDim2.new(0,300,0,350); ef.Position=UDim2.new(0.5,-150,0.5,-175)
    ef.Active=true; ef.Draggable=true; ef.Parent=states.emotesGui; applyLiquidGlass(ef,12,0.5)
    local et=Instance.new("TextLabel"); et.Size=UDim2.new(1,-30,0,30); et.BackgroundTransparency=1
    et.Text="Emotes Menu"; et.TextColor3=Color3.fromRGB(255,255,255); et.TextSize=14; et.Font=FONT_TITLE; et.BorderSizePixel=0; et.Parent=ef; glassText(et)
    local ceb=Instance.new("TextButton"); ceb.Size=UDim2.new(0,30,0,30); ceb.Position=UDim2.new(1,-30,0,0)
    ceb.BackgroundColor3=Color3.fromRGB(180,60,60); ceb.Text="X"; ceb.TextColor3=Color3.fromRGB(255,255,255); ceb.TextSize=14; ceb.Font=FONT_TITLE; ceb.BorderSizePixel=0; ceb.Parent=ef
    local cebc=Instance.new("UICorner"); cebc.CornerRadius=UDim.new(0,8); cebc.Parent=ceb
    ceb.MouseButton1Click:Connect(function() states.emotes=false; stopCurrentEmote(); if states.emotesGui then states.emotesGui:Destroy() end; states.emotesGui=nil end)
    local eg=Instance.new("Frame"); eg.Size=UDim2.new(1,-20,1,-50); eg.Position=UDim2.new(0,10,0,40)
    eg.BackgroundTransparency=1; eg.BorderSizePixel=0; eg.Parent=ef
    local anims={{name="Dance 1",id="rbxassetid://182435998"},{name="Dance 2",id="rbxassetid://182491061"},{name="Dance 3",id="rbxassetid://182435998"},{name="Floss",id="rbxassetid://2482632472"},{name="Wave",id="rbxassetid://128777973"},{name="Laugh",id="rbxassetid://125750702"},{name="Point",id="rbxassetid://125750778"},{name="Cheer",id="rbxassetid://125750702"}}
    for i,em in ipairs(anims) do
        local row=math.floor((i-1)/2)+1; local col=((i-1)%2)+1
        local eb=Instance.new("TextButton"); eb.Size=UDim2.new(0.5,-5,0,35); eb.Position=UDim2.new((col-1)*0.5+0.01,0,(row-1)*0.25+0.02,0)
        eb.BackgroundColor3=GLASS_TINT; eb.BackgroundTransparency=dens(0.6); eb.Text=em.name; eb.TextColor3=Color3.fromRGB(255,255,255); eb.TextSize=12; eb.Font=FONT_TEXT; eb.BorderSizePixel=0; eb.Parent=eg; glassText(eb,0.6)
        local ebc=Instance.new("UICorner"); ebc.CornerRadius=UDim.new(0,6); ebc.Parent=eb
        eb.MouseButton1Click:Connect(function()
            playEmote(em.id)
            for _,b in ipairs(eg:GetChildren()) do if b:IsA("TextButton") then b.BackgroundTransparency=dens(0.6) end end
            eb.BackgroundTransparency=dens(0.35)
        end)
    end
    local sb=Instance.new("TextButton"); sb.Size=UDim2.new(1,-10,0,35); sb.Position=UDim2.new(0,5,1,-40)
    sb.BackgroundColor3=GLASS_TINT; sb.BackgroundTransparency=dens(0.5); sb.Text="STOP EMOTE"; sb.TextColor3=Color3.fromRGB(255,255,255); sb.TextSize=12; sb.Font=FONT_TITLE; sb.BorderSizePixel=0; sb.Parent=ef; glassText(sb)
    local sbc=Instance.new("UICorner"); sbc.CornerRadius=UDim.new(0,8); sbc.Parent=sb
    sb.MouseButton1Click:Connect(function() stopCurrentEmote(); for _,b in ipairs(eg:GetChildren()) do if b:IsA("TextButton") then b.BackgroundTransparency=dens(0.6) end end end)
end

-- =============================================
-- ESP
-- =============================================
local function espClear(pl)
    local d = states.espData[pl]
    if d then
        if d.container then pcall(function() d.container:Destroy() end) end
        if d.highlight then pcall(function() d.highlight:Destroy() end) end
    end
    states.espData[pl] = nil
end

local function espBuild(pl)
    local c = pl.Character; if not c then return end
    local r = c:FindFirstChild("HumanoidRootPart")
    local h = c:FindFirstChildOfClass("Humanoid")
    if not r or not h then return end
    espClear(pl)

    local hl = Instance.new("Highlight")
    hl.Adornee = c
    hl.FillColor = Color3.fromRGB(100,180,255); hl.FillTransparency = 0.7
    hl.OutlineColor = Color3.fromRGB(150,200,255); hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = c

    local ec = Instance.new("BillboardGui")
    ec.Size = UDim2.new(0,80,0,120); ec.StudsOffset = Vector3.new(0,3,0)
    ec.AlwaysOnTop = true; ec.MaxDistance = 2000
    ec.Adornee = r; ec.Parent = r

    local nl = Instance.new("TextLabel")
    nl.Size = UDim2.new(1,0,0,20); nl.BackgroundTransparency = 1; nl.Text = pl.Name
    nl.TextColor3 = Color3.fromRGB(200,230,255); nl.TextSize = 12; nl.Font = FONT_TEXT
    nl.TextStrokeTransparency = 0.3; nl.Parent = ec

    local hb = Instance.new("Frame"); hb.Size = UDim2.new(1,0,0,5); hb.Position = UDim2.new(0,0,1,-5)
    hb.BackgroundColor3 = Color3.fromRGB(30,60,100); hb.BorderSizePixel = 0; hb.Parent = ec
    local hf = Instance.new("Frame"); hf.Size = UDim2.new(1,0,1,0)
    hf.BackgroundColor3 = Color3.fromRGB(100,200,255); hf.BorderSizePixel = 0; hf.Parent = hb

    local dl = Instance.new("TextLabel"); dl.Size = UDim2.new(1,0,0,15); dl.Position = UDim2.new(0,0,1,2)
    dl.BackgroundTransparency = 1; dl.Text = "0m"; dl.TextColor3 = Color3.fromRGB(200,230,255)
    dl.TextSize = 10; dl.Font = FONT_TEXT; dl.TextStrokeTransparency = 0.4; dl.Parent = ec

    states.espData[pl] = {char = c, root = r, hum = h, highlight = hl, container = ec, hpFill = hf, distLabel = dl}
end

local function espUpdate()
    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or nil

    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer then
            local c = pl.Character
            local d = states.espData[pl]
            if c and c.Parent then
                local r = c:FindFirstChild("HumanoidRootPart")
                local h = c:FindFirstChildOfClass("Humanoid")
                if r and h then
                    if not d or d.char ~= c or d.root ~= r
                        or not d.highlight or not d.highlight.Parent
                        or not d.container or not d.container.Parent then
                        espBuild(pl)
                        d = states.espData[pl]
                    end
                    if d then
                        d.container.Enabled = true
                        if d.highlight.Adornee ~= c then d.highlight.Adornee = c end
                        if d.container.Adornee ~= r then d.container.Adornee = r end
                        local pct = math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1)
                        d.hpFill.Size = UDim2.new(pct, 0, 1, 0)
                        if pct > 0.5 then d.hpFill.BackgroundColor3 = Color3.fromRGB(100,200,255)
                        elseif pct > 0.25 then d.hpFill.BackgroundColor3 = Color3.fromRGB(200,220,100)
                        else d.hpFill.BackgroundColor3 = Color3.fromRGB(255,100,100) end
                        if myPos then
                            d.distLabel.Text = math.floor((myPos - r.Position).Magnitude) .. "m"
                        end
                    end
                else
                    if d and d.container then d.container.Enabled = false end
                end
            else
                if d then
                    if d.container then d.container.Enabled = false end
                    d.char = nil
                end
            end
        end
    end

    for pl, _ in pairs(states.espData) do
        if not pl.Parent then espClear(pl) end
    end
end

local function espEnable()
    states.esp = true
    if not states.espGui then
        states.espGui = Instance.new("ScreenGui")
        states.espGui.ResetOnSpawn = false; states.espGui.IgnoreGuiInset = true
        states.espGui.DisplayOrder = 999; states.espGui.Parent = CoreGui
    end
    espUpdate()
end

local function espDisable()
    states.esp = false
    for pl, _ in pairs(states.espData) do espClear(pl) end
    states.espData = {}
    if states.espGui then states.espGui:Destroy(); states.espGui = nil end
end

local function applyTrailColor(color)
    if states.trailObj then
        states.trailObj.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,color),ColorSequenceKeypoint.new(1,color)})
    end
end
local function createTrail()
    local c=LocalPlayer.Character; if not c then return end
    local r=c:FindFirstChild("HumanoidRootPart"); if not r then return end
    if states.trailObj then states.trailObj:Destroy() end
    if states.trailAttachment0 then states.trailAttachment0:Destroy() end
    if states.trailAttachment1 then states.trailAttachment1:Destroy() end
    states.trailAttachment0=Instance.new("Attachment"); states.trailAttachment0.Position=Vector3.new(0,0,0); states.trailAttachment0.Parent=r
    states.trailAttachment1=Instance.new("Attachment"); states.trailAttachment1.Position=Vector3.new(0,-2,0); states.trailAttachment1.Parent=r
    states.trailObj=Instance.new("Trail"); states.trailObj.Attachment0=states.trailAttachment0; states.trailObj.Attachment1=states.trailAttachment1
    states.trailObj.Lifetime=0.5; states.trailObj.MinLength=0.1; states.trailObj.MaxLength=5
    states.trailObj.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0)})
    states.trailObj.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})
    states.trailObj.Parent=r; applyTrailColor(states.trailColor)
end
local function removeTrail()
    if states.trailObj then states.trailObj:Destroy() end
    if states.trailAttachment0 then states.trailAttachment0:Destroy() end
    if states.trailAttachment1 then states.trailAttachment1:Destroy() end
    states.trailObj,states.trailAttachment0,states.trailAttachment1=nil,nil,nil
end
local function closeColorPicker() if colorPickerGui then colorPickerGui:Destroy(); colorPickerGui=nil end end

-- ===== TRAIL COLOR =====
local function createColorPicker()
    closeColorPicker()
    colorPickerGui=Instance.new("ScreenGui"); colorPickerGui.ResetOnSpawn=false; colorPickerGui.IgnoreGuiInset=true
    colorPickerGui.DisplayOrder=2000; colorPickerGui.Parent=CoreGui

    local pf=Instance.new("Frame"); pf.Size=UDim2.new(0,240,0,220); pf.Position=UDim2.new(0.5,-120,0.5,-110)
    pf.Active=true; pf.Draggable=true; pf.Parent=colorPickerGui; applyLiquidGlass(pf,12,0.5)

    local pt=Instance.new("TextLabel"); pt.Size=UDim2.new(1,-44,0,30); pt.Position=UDim2.new(0,10,0,2)
    pt.BackgroundTransparency=1; pt.Text="Trail Color"; pt.TextColor3=Color3.fromRGB(255,255,255)
    pt.TextSize=14; pt.Font=FONT_TITLE; pt.BorderSizePixel=0; pt.Parent=pf; glassText(pt)

    local cpb=Instance.new("TextButton"); cpb.Size=UDim2.new(0,28,0,24); cpb.Position=UDim2.new(1,-34,0,5)
    cpb.BackgroundColor3=Color3.fromRGB(180,60,60); cpb.BackgroundTransparency=0.1; cpb.Text="X"
    cpb.TextColor3=Color3.fromRGB(255,255,255); cpb.TextSize=13; cpb.Font=FONT_TITLE; cpb.BorderSizePixel=0; cpb.Parent=pf
    local cpbc=Instance.new("UICorner"); cpbc.CornerRadius=UDim.new(0,7); cpbc.Parent=cpb
    cpb.MouseButton1Click:Connect(function() closeColorPicker() end)

    local pg=Instance.new("Frame"); pg.Size=UDim2.new(1,-16,1,-46); pg.Position=UDim2.new(0,8,0,38)
    pg.BackgroundTransparency=1; pg.BorderSizePixel=0; pg.Parent=pf
    local pgl=Instance.new("UIGridLayout")
    pgl.CellSize=UDim2.new(0.25,-4,0.5,-4); pgl.CellPadding=UDim2.new(0,4,0,4)
    pgl.FillDirection=Enum.FillDirection.Horizontal; pgl.SortOrder=Enum.SortOrder.LayoutOrder; pgl.Parent=pg

    local colors={
        Color3.fromRGB(255,255,255), Color3.fromRGB(0,180,255),
        Color3.fromRGB(255,100,255), Color3.fromRGB(255,220,50),
        Color3.fromRGB(255,50,50),   Color3.fromRGB(50,255,100),
        Color3.fromRGB(180,100,255), Color3.fromRGB(255,150,50),
    }

    for _,c in ipairs(colors) do
        local b=Instance.new("TextButton")
        b.BackgroundColor3=c; b.BackgroundTransparency=0; b.Text=""; b.BorderSizePixel=0
        b.AutoButtonColor=false; b.Parent=pg
        local bc=Instance.new("UICorner"); bc.CornerRadius=UDim.new(0,8); bc.Parent=b
        local bs=Instance.new("UIStroke"); bs.Thickness=1.5; bs.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        bs.Color=Color3.fromRGB(255,255,255); bs.Parent=b
        local sel = (typeof(states.trailColor)=="Color3" and states.trailColor==c)
        bs.Transparency = sel and 0 or 0.8
        b.MouseEnter:Connect(function() if not sel then bs.Transparency=0.45 end end)
        b.MouseLeave:Connect(function() if not sel then bs.Transparency=0.8 end end)
        b.MouseButton1Click:Connect(function()
            states.trailColor=c; applyTrailColor(c); task.delay(0.05,closeColorPicker)
        end)
    end
end

-- PREVIEW
local function greyAvatar()
    local m=Instance.new("Model")
    local function part(size,cf)
        local p=Instance.new("Part"); p.Size=size; p.CFrame=cf; p.Color=Color3.fromRGB(158,158,158)
        p.Material=Enum.Material.SmoothPlastic; p.Anchored=true; p.CanCollide=false; p.Parent=m; return p
    end
    part(Vector3.new(1,1,1),CFrame.new(0,2.5,0)); part(Vector3.new(2,2,1),CFrame.new(0,1,0))
    part(Vector3.new(1,2,1),CFrame.new(-1.5,1,0)); part(Vector3.new(1,2,1),CFrame.new(1.5,1,0))
    part(Vector3.new(1,2,1),CFrame.new(-0.5,-1,0)); part(Vector3.new(1,2,1),CFrame.new(0.5,-1,0))
    return m
end
local function buildPreview(vp, kind)
    local model=greyAvatar(); model.Parent=vp
    local cam=Instance.new("Camera"); local dist=(kind=="Zoom") and 5 or 9
    cam.CFrame=CFrame.new(Vector3.new(0,0.6,dist),Vector3.new(0,0.6,0)); vp.CurrentCamera=cam
    vp.Ambient=Color3.fromRGB(200,200,200); vp.LightColor=Color3.fromRGB(255,255,255); vp.LightDirection=Vector3.new(0,-1,-0.3)
    local function neon(size,cf,color,transp)
        local p=Instance.new("Part"); p.Size=size; p.CFrame=cf; p.Color=color or states.auraColor
        p.Material=Enum.Material.Neon; p.Anchored=true; p.CanCollide=false; p.Transparency=transp or 0; p.Parent=vp; return p
    end
    if kind=="Halo" then
        local segs={}
        for i=1,12 do local a=(i-1)/12*math.pi*2; local p=neon(Vector3.new(0.5,0.12,0.12),CFrame.new(math.cos(a),3.5,math.sin(a)),states.auraColor); p.CFrame=CFrame.lookAt(p.Position,Vector3.new(0,3.5,0)); table.insert(segs,{p=p,i=i}) end
        return function(t) for _,s in ipairs(segs) do if s.p.Parent then local a=t*1.5+(s.i-1)/12*math.pi*2; local pos=Vector3.new(math.cos(a),3.5,math.sin(a)); s.p.CFrame=CFrame.lookAt(pos,Vector3.new(0,3.5,0)); s.p.Color=states.auraColor end end end
    elseif kind=="Wings" then
        local feathers={}
        for side=1,2 do local s=side==1 and 1 or -1; for f=1,5 do local len=2.0-(f-1)*0.25; local p=neon(Vector3.new(0.4,len,0.06),CFrame.new(0,0,0),states.auraColor,0.35); table.insert(feathers,{p=p,s=s,f=f,len=len}) end end
        return function(t) local flap=math.sin(t*2.5)*0.1; for _,f in ipairs(feathers) do if f.p.Parent then local spread=(f.f-1)/4; local roll=-f.s*(0.35+spread+flap); local base=CFrame.new(f.s*0.45,1,0.6); f.p.CFrame=base*CFrame.Angles(0,0,roll)*CFrame.Angles(0.12,0,0)*CFrame.new(0,f.len/2,0); f.p.Color=states.auraColor end end end
    elseif kind=="Orbs" then
        local orbs={}
        for i=1,6 do local p=neon(Vector3.new(0.5,0.5,0.5),CFrame.new(0,0,0),states.auraColor,0.2); p.Shape=Enum.PartType.Ball; table.insert(orbs,{p=p,i=i}) end
        return function(t) for _,o in ipairs(orbs) do if o.p.Parent then local a=t*2+(o.i-1)/6*math.pi*2; o.p.CFrame=CFrame.new(math.cos(a)*2.2,1+math.sin(t*1.5+o.i)*0.6,math.sin(a)*2.2); o.p.Color=states.auraColor end end end
    elseif kind=="Particles" then
        local dots={}
        for i=1,20 do local p=neon(Vector3.new(0.12,0.12,0.12),CFrame.new(math.random(-20,20)/10,math.random(0,30)/10,math.random(-20,20)/10),states.auraColor,0.2); p.Shape=Enum.PartType.Ball; table.insert(dots,{p=p,seed=i}) end
        return function(t) for _,d in ipairs(dots) do if d.p.Parent then d.p.Color=states.auraColor; d.p.Transparency=0.2+0.5*math.abs(math.sin(t*2+d.seed)) end end end
    elseif kind=="Nebulae" then
        local rifts={}
        for _,rot in ipairs({45,135}) do for i=1,4 do local p=neon(Vector3.new(0.3,0.05,1.2),CFrame.new(0,-2.2,0),Color3.fromRGB(60,20,90)); table.insert(rifts,{p=p,rot=rot,i=i}) end end
        local stars={}
        for i=1,6 do local p=neon(Vector3.new(0.15,0.15,0.15),CFrame.new(0,0,0),Color3.fromRGB(200,120,255)); p.Shape=Enum.PartType.Ball; table.insert(stars,{p=p,i=i}) end
        return function(t)
            for _,r in ipairs(rifts) do if r.p.Parent then local ang=math.rad(r.rot)+t*0.15; local off=(r.i-2)*1.1; r.p.CFrame=CFrame.new(math.cos(ang)*off,-2.2,math.sin(ang)*off)*CFrame.Angles(0,ang,0) end end
            for _,s in ipairs(stars) do if s.p.Parent then local a=t*0.5+(s.i-1)/6*math.pi*2; s.p.CFrame=CFrame.new(math.cos(a)*2.4,1+math.sin(t+s.i)*0.8,math.sin(a)*2.4) end end
        end
    elseif kind=="ColorCorrection" then
        vp.Ambient=Color3.fromRGB(180,120,255); vp.LightColor=Color3.fromRGB(200,150,255)
    elseif kind=="Bloom" then
        vp.LightColor=Color3.fromRGB(255,255,255)
        local glow=neon(Vector3.new(4,5,4),CFrame.new(0,0.5,0),states.auraColor,0.7); glow.Shape=Enum.PartType.Ball
        return function(t) if glow.Parent then glow.Color=states.auraColor end end
    elseif extraByName[kind] then
        local def=extraByName[kind]
        local geo=makeGeometry(def.kind, def.color, vp)
        geo.pose(0, CFrame.new(0,0,0))
        return function(t) geo.pose(t, CFrame.new(0,0,0)) end
    end
    return nil
end

-- =============================================
-- GUI
-- =============================================
local ScreenGui=Instance.new("ScreenGui"); ScreenGui.Name="MAYAMI_glass_"..HttpService:GenerateGUID(false)
ScreenGui.ResetOnSpawn=false; ScreenGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local ok=pcall(function() ScreenGui.Parent=CoreGui end); if not ok then ScreenGui.Parent=LocalPlayer:WaitForChild("PlayerGui") end
local topLabel=Instance.new("ScreenGui"); topLabel.Name="MAYAMI_TopLabel"; topLabel.ResetOnSpawn=false; topLabel.IgnoreGuiInset=true
topLabel.DisplayOrder=100; topLabel.Parent=CoreGui

local fpsFrame=Instance.new("Frame"); fpsFrame.Size=UDim2.new(0,70,0,30); fpsFrame.Position=UDim2.new(0.5,-230,0,10)
fpsFrame.Parent=topLabel; applyLiquidGlass(fpsFrame,10,0.55)
local fpsText=Instance.new("TextLabel"); fpsText.Size=UDim2.new(1,0,1,0); fpsText.BackgroundTransparency=1; fpsText.Text="FPS: 0"
fpsText.TextColor3=Color3.fromRGB(100,255,100); fpsText.TextSize=12; fpsText.Font=FONT_TITLE; fpsText.Parent=fpsFrame; glassText(fpsText,0.45)

local topFrame=Instance.new("Frame"); topFrame.Size=UDim2.new(0,150,0,30); topFrame.Position=UDim2.new(0.5,-75,0,10)
topFrame.Parent=topLabel; applyLiquidGlass(topFrame,10,0.55)
local topText=Instance.new("TextLabel"); topText.Size=UDim2.new(1,0,1,0); topText.BackgroundTransparency=1; topText.Text="MAYAMI"
topText.TextColor3=Color3.fromRGB(255,255,255); topText.TextSize=14; topText.Font=FONT_TITLE; topText.Parent=topFrame; glassText(topText,0.45)
local topGrad=Instance.new("UIGradient"); topGrad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(100,180,255)),ColorSequenceKeypoint.new(0.5,Color3.fromRGB(255,255,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(100,180,255))}); topGrad.Parent=topText
task.spawn(function() while topGrad and topGrad.Parent do topGrad.Offset=Vector2.new(math.sin(tick()*1.5)*0.5,0); task.wait() end end)

local pingFrame=Instance.new("Frame"); pingFrame.Size=UDim2.new(0,70,0,30); pingFrame.Position=UDim2.new(0.5,160,0,10)
pingFrame.Parent=topLabel; applyLiquidGlass(pingFrame,10,0.55)
local pingText=Instance.new("TextLabel"); pingText.Size=UDim2.new(1,0,1,0); pingText.BackgroundTransparency=1; pingText.Text="Ping: 0ms"
pingText.TextColor3=Color3.fromRGB(100,200,255); pingText.TextSize=12; pingText.Font=FONT_TITLE; pingText.Parent=pingFrame; glassText(pingText,0.45)

local fpsCounter,lastFpsTime=0,tick()
RunService.Heartbeat:Connect(function()
    fpsCounter+=1; local now=tick()
    if now-lastFpsTime>=1 then
        local fps=math.floor(fpsCounter/(now-lastFpsTime)); fpsText.Text="FPS: "..fps
        if fps>=60 then fpsText.TextColor3=Color3.fromRGB(100,255,100) elseif fps>=30 then fpsText.TextColor3=Color3.fromRGB(255,255,100) else fpsText.TextColor3=Color3.fromRGB(255,100,100) end
        fpsCounter=0; lastFpsTime=now
    end
    local ok2,ping=pcall(function() return LocalPlayer:GetNetworkPing() end)
    if ok2 and ping then
        local ms=math.floor(ping*1000); pingText.Text=ms.."ms"
        if ms<100 then pingText.TextColor3=Color3.fromRGB(100,255,100) elseif ms<200 then pingText.TextColor3=Color3.fromRGB(255,255,100) else pingText.TextColor3=Color3.fromRGB(255,100,100) end
    end
end)

local MainFrame=Instance.new("Frame"); MainFrame.Size=UDim2.new(0,700,0,450); MainFrame.Position=UDim2.new(0.5,-350,0.5,-225)
MainFrame.Active=true; MainFrame.Draggable=true; MainFrame.Parent=ScreenGui; MainFrame.ClipsDescendants=true
applyLiquidGlass(MainFrame,15,0.6)
local ContentGroup=Instance.new("CanvasGroup"); ContentGroup.Size=UDim2.new(1,0,1,0); ContentGroup.Position=UDim2.new(0,0,0,0)
ContentGroup.BackgroundTransparency=1; ContentGroup.GroupTransparency=0; ContentGroup.ZIndex=2; ContentGroup.Parent=MainFrame

local TitleBar=Instance.new("Frame"); TitleBar.Size=UDim2.new(1,0,0,50); TitleBar.ZIndex=50; TitleBar.Parent=MainFrame
applyLiquidGlass(TitleBar,15,0.65)
local TitleLabel=Instance.new("TextLabel"); TitleLabel.Size=UDim2.new(0,200,1,0); TitleLabel.Position=UDim2.new(0,15,0,0)
TitleLabel.BackgroundTransparency=1; TitleLabel.Text="MAYAMI"; TitleLabel.TextColor3=Color3.fromRGB(255,255,255)
TitleLabel.TextSize=18; TitleLabel.Font=FONT_TITLE; TitleLabel.TextXAlignment=Enum.TextXAlignment.Left; TitleLabel.ZIndex=51; TitleLabel.Parent=TitleBar; glassText(TitleLabel,0.45)
local tlGrad=Instance.new("UIGradient"); tlGrad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(100,180,255)),ColorSequenceKeypoint.new(0.5,Color3.fromRGB(255,255,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(100,180,255))}); tlGrad.Parent=TitleLabel
task.spawn(function() while tlGrad and tlGrad.Parent do tlGrad.Offset=Vector2.new(math.sin(tick()*1.5)*0.5,0); task.wait() end end)
local CloseBtn=Instance.new("TextButton"); CloseBtn.Size=UDim2.new(0,25,0,25); CloseBtn.Position=UDim2.new(1,-35,0.5,-12)
CloseBtn.BackgroundColor3=Color3.fromRGB(180,60,60); CloseBtn.Text="X"; CloseBtn.TextColor3=Color3.fromRGB(255,255,255)
CloseBtn.TextSize=12; CloseBtn.Font=FONT_TITLE; CloseBtn.BorderSizePixel=0; CloseBtn.ZIndex=52; CloseBtn.Parent=TitleBar
local cbc=Instance.new("UICorner"); cbc.CornerRadius=UDim.new(1,0); cbc.Parent=CloseBtn

local SideMenu=Instance.new("Frame"); SideMenu.Size=UDim2.new(0,500,0,50); SideMenu.Position=UDim2.new(0.5,-250,1,-55)
SideMenu.Parent=ContentGroup; applyLiquidGlass(SideMenu,12,0.65)
local tabs,tabButtons,tabBasePositions={},{},{}
local function createTab(name)
    local t=Instance.new("Frame"); t.Size=UDim2.new(1,-20,0,335); t.Position=UDim2.new(0,10,0,55)
    t.BackgroundTransparency=1; t.BorderSizePixel=0; t.Visible=false; t.Parent=ContentGroup
    tabs[name]=t; return t
end
local function resetTabButton(b,bp)
    TweenService:Create(b,TweenInfo.new(0.25,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(0,110,0,35),Position=bp}):Play()
    b.BackgroundTransparency=dens(0.65)
    local s=b:FindFirstChildOfClass("UIStroke"); if s then s.Color=Color3.fromRGB(255,255,255); s.Transparency=0.4 end
    b.TextColor3=Color3.fromRGB(235,238,242)
end
local function activateTabButton(b)
    TweenService:Create(b,TweenInfo.new(0.25,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(0,120,0,38)}):Play()
    b.BackgroundTransparency=dens(0.4)
    local s=b:FindFirstChildOfClass("UIStroke"); if s then s.Color=Color3.fromRGB(120,200,255); s.Transparency=0.25 end
    b.TextColor3=Color3.fromRGB(255,255,255)
end
local function createTabButton(name,text,pos)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(0,110,0,35); b.Position=pos
    b.BackgroundColor3=GLASS_TINT; b.BackgroundTransparency=dens(0.65)
    b.Text=text; b.TextColor3=Color3.fromRGB(235,238,242); b.TextSize=13; b.Font=FONT_TITLE
    b.BorderSizePixel=0; b.Parent=SideMenu; glassText(b,0.55)
    glassPanel(b,8,0.65)
    tabBasePositions[name]=pos
    b.MouseEnter:Connect(function()
        if currentTab~=name then
            TweenService:Create(b,TweenInfo.new(0.2,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=UDim2.new(0,125,0,42),Position=UDim2.new(pos.X.Scale,pos.X.Offset,pos.Y.Scale,pos.Y.Offset-7)}):Play()
            b.BackgroundTransparency=dens(0.45)
            local s=b:FindFirstChildOfClass("UIStroke"); if s then s.Color=Color3.fromRGB(160,220,255); s.Transparency=0.3 end
            b.TextColor3=Color3.fromRGB(255,255,255)
        end
    end)
    b.MouseLeave:Connect(function() if currentTab~=name then resetTabButton(b,pos) end end)
    b.MouseButton1Click:Connect(function()
        if currentTab==name then return end
        currentTab=name
        for bn,bo in pairs(tabButtons) do resetTabButton(bo,tabBasePositions[bn]) end
        activateTabButton(b)
        for tn,t in pairs(tabs) do t.Visible=(tn==name) end
    end)
    tabButtons[name]=b
end
createTab("combat"); createTab("visuals"); createTab("misc"); createTab("advanced")
createTabButton("combat","Combat",UDim2.new(0,5,0,7)); createTabButton("visuals","Visuals",UDim2.new(0,130,0,7))
createTabButton("misc","Misc",UDim2.new(0,255,0,7)); createTabButton("advanced","Advanced",UDim2.new(0,380,0,7))
tabs["combat"].Visible=true; activateTabButton(tabButtons["combat"])

local function createButtonContainer(parent)
    local g=Instance.new("Frame"); g.Size=UDim2.new(1,-10,0,280); g.Position=UDim2.new(0,5,0,5)
    g.Parent=parent; glassPanel(g,8,0.7)
    local gl=Instance.new("UIGridLayout"); gl.CellSize=UDim2.new(0.5,-5,0,35); gl.CellPadding=UDim2.new(0,2,0,2)
    gl.FillDirection=Enum.FillDirection.Horizontal; gl.SortOrder=Enum.SortOrder.LayoutOrder; gl.Parent=g
    local pd=Instance.new("UIPadding"); pd.PaddingTop=UDim.new(0,5); pd.PaddingLeft=UDim.new(0,5); pd.PaddingRight=UDim.new(0,5); pd.PaddingBottom=UDim.new(0,5); pd.Parent=g
    local sc=Instance.new("Frame"); sc.Size=UDim2.new(1,-10,0,45); sc.Position=UDim2.new(0,5,0,290)
    sc.Parent=parent; sc.Visible=false; glassPanel(sc,8,0.65)
    return g,sc
end
local function createMiniSlider(parent,label,mn,mx,def,onChange)
    for _,ch in ipairs(parent:GetChildren()) do if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end end
    local tl=Instance.new("TextLabel"); tl.Size=UDim2.new(0.3,0,0,20); tl.Position=UDim2.new(0,5,0,5); tl.BackgroundTransparency=1
    tl.Text=label..": "..def; tl.TextColor3=Color3.fromRGB(255,255,255); tl.TextSize=10; tl.Font=FONT_TITLE; tl.TextXAlignment=Enum.TextXAlignment.Left; tl.Parent=parent; glassText(tl,0.55)
    local tr=Instance.new("Frame"); tr.Size=UDim2.new(0.6,0,0,8); tr.Position=UDim2.new(0.32,0,0,10)
    tr.BackgroundColor3=GLASS_TINT; tr.BackgroundTransparency=dens(0.5); tr.BorderSizePixel=0; tr.Parent=parent
    local trc=Instance.new("UICorner"); trc.CornerRadius=UDim.new(1,0); trc.Parent=tr
    local ir=(def-mn)/(mx-mn)
    local fi=Instance.new("Frame"); fi.Size=UDim2.new(ir,0,1,0); fi.BackgroundColor3=Color3.fromRGB(120,200,255); fi.BackgroundTransparency=0.3; fi.BorderSizePixel=0; fi.Parent=tr
    local fic=Instance.new("UICorner"); fic.CornerRadius=UDim.new(1,0); fic.Parent=fi
    local kn=Instance.new("Frame"); kn.Size=UDim2.new(0,14,0,14); kn.Position=UDim2.new(ir,-7,0.5,-7); kn.BackgroundColor3=GLASS_LIGHT; kn.BackgroundTransparency=dens(0.2); kn.BorderSizePixel=0; kn.Parent=tr
    local knc=Instance.new("UICorner"); knc.CornerRadius=UDim.new(1,0); knc.Parent=kn
    local drag=false
    local function upd(mx2)
        local rel=math.clamp((mx2-tr.AbsolutePosition.X)/tr.AbsoluteSize.X,0,1); local val=math.floor(mn+(mx-mn)*rel)
        fi.Size=UDim2.new(rel,0,1,0); kn.Position=UDim2.new(rel,-7,0.5,-7); tl.Text=label..": "..val
        if onChange then onChange(val) end
    end
    kn.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true end end)
    tr.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true; upd(i.Position.X) end end)
    UserInputService.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)
    UserInputService.InputChanged:Connect(function(i) if drag and i.UserInputType==Enum.UserInputType.MouseMovement then upd(i.Position.X) end end)
end
local function createToggleButton(parent,name,callback)
    local bc=Instance.new("Frame"); bc.Size=UDim2.new(1,0,1,0); bc.BackgroundTransparency=1; bc.BorderSizePixel=0; bc.Parent=parent
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(0.6,0,1,0); lb.Position=UDim2.new(0,5,0,0); lb.BackgroundTransparency=1
    lb.Text=name; lb.TextColor3=Color3.fromRGB(235,238,242); lb.TextSize=11; lb.Font=FONT_ITALIC; lb.TextXAlignment=Enum.TextXAlignment.Left; lb.Parent=bc; glassText(lb,0.55)
    local tbg=Instance.new("Frame"); tbg.Size=UDim2.new(0,30,0,16); tbg.Position=UDim2.new(1,-35,0.5,-8)
    tbg.Parent=bc; glassPanel(tbg,8,0.6)
    local tkn=Instance.new("Frame"); tkn.Size=UDim2.new(0,12,0,12); tkn.Position=UDim2.new(0,2,0.5,-6)
    tkn.BackgroundColor3=GLASS_LIGHT; tkn.BackgroundTransparency=dens(0.3); tkn.BorderSizePixel=0; tkn.Parent=tbg
    local tknc=Instance.new("UICorner"); tknc.CornerRadius=UDim.new(1,0); tknc.Parent=tkn
    local en=false
    local function setVisual(state)
        en = state
        local s=tbg:FindFirstChildOfClass("UIStroke")
        if en then
            tbg.BackgroundColor3=Color3.fromRGB(80,220,140); tbg.BackgroundTransparency=dens(0.35)
            if s then s.Color=Color3.fromRGB(80,220,140); s.Transparency=0.25 end
            tkn.Position=UDim2.new(1,-14,0.5,-6); lb.TextColor3=Color3.fromRGB(160,255,200)
        else
            tbg.BackgroundColor3=GLASS_TINT; tbg.BackgroundTransparency=dens(0.6)
            if s then s.Color=Color3.fromRGB(255,255,255); s.Transparency=0.4 end
            tkn.Position=UDim2.new(0,2,0.5,-6); lb.TextColor3=Color3.fromRGB(235,238,242)
        end
    end
    tbg.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then
            setVisual(not en)
            if callback then callback(en) end
        end
    end)
    return bc,lb,tbg,tkn,setVisual
end
local combatButtons,combatSlider=createButtonContainer(tabs["combat"])
local miscButtons,miscSlider=createButtonContainer(tabs["misc"])
local advancedButtons,advancedSlider=createButtonContainer(tabs["advanced"])

-- VISUALS TAB
local visualsTab=tabs["visuals"]
local vBasic=Instance.new("Frame"); vBasic.Size=UDim2.new(1,-10,0,112); vBasic.Position=UDim2.new(0,5,0,5)
vBasic.Parent=visualsTab; glassPanel(vBasic,8,0.7)
local vbl=Instance.new("UIGridLayout"); vbl.CellSize=UDim2.new(0.333,-4,0,32); vbl.CellPadding=UDim2.new(0,2,0,2)
vbl.FillDirection=Enum.FillDirection.Horizontal; vbl.SortOrder=Enum.SortOrder.LayoutOrder; vbl.Parent=vBasic
local vbp=Instance.new("UIPadding"); vbp.PaddingTop=UDim.new(0,5); vbp.PaddingLeft=UDim.new(0,5); vbp.PaddingRight=UDim.new(0,5); vbp.PaddingBottom=UDim.new(0,5); vbp.Parent=vBasic
local vHeader=Instance.new("Frame"); vHeader.Size=UDim2.new(1,-10,0,28); vHeader.Position=UDim2.new(0,5,0,122)
vHeader.Parent=visualsTab; glassPanel(vHeader,8,0.6)
local vht=Instance.new("TextLabel"); vht.Size=UDim2.new(1,-40,1,0); vht.Position=UDim2.new(0,10,0,0); vht.BackgroundTransparency=1
vht.Text="VISUALS"; vht.TextColor3=Color3.fromRGB(255,255,255); vht.TextSize=13; vht.Font=FONT_TITLE; vht.TextXAlignment=Enum.TextXAlignment.Left; vht.Parent=vHeader; glassText(vht,0.55)
local vArrow=Instance.new("TextButton"); vArrow.Size=UDim2.new(0,24,0,24); vArrow.Position=UDim2.new(1,-30,0.5,-12)
vArrow.BackgroundColor3=GLASS_TINT; vArrow.BackgroundTransparency=dens(0.5); vArrow.Text="▼"; vArrow.TextColor3=Color3.fromRGB(255,255,255); vArrow.TextSize=14; vArrow.Font=FONT_TITLE; vArrow.BorderSizePixel=0; vArrow.Parent=vHeader; glassText(vArrow,0.55)
local vac=Instance.new("UICorner"); vac.CornerRadius=UDim.new(0,6); vac.Parent=vArrow
local vAura=Instance.new("Frame"); vAura.Size=UDim2.new(1,-10,0,0); vAura.Position=UDim2.new(0,5,0,155)
vAura.ClipsDescendants=true; vAura.Parent=visualsTab; glassPanel(vAura,8,0.7)
local vScroll=Instance.new("ScrollingFrame"); vScroll.Size=UDim2.new(1,0,1,0); vScroll.Position=UDim2.new(0,0,0,0)
vScroll.BackgroundTransparency=1; vScroll.BorderSizePixel=0; vScroll.ScrollBarThickness=4; vScroll.ScrollBarImageColor3=Color3.fromRGB(230,230,235)
vScroll.CanvasSize=UDim2.new(0,0,0,0); vScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; vScroll.ScrollingDirection=Enum.ScrollingDirection.Y; vScroll.Parent=vAura
local vgrid=Instance.new("UIGridLayout"); vgrid.CellSize=UDim2.new(0.333,-6,0,110); vgrid.CellPadding=UDim2.new(0,4,0,4)
vgrid.FillDirection=Enum.FillDirection.Horizontal; vgrid.SortOrder=Enum.SortOrder.LayoutOrder; vgrid.Parent=vScroll
local vpad=Instance.new("UIPadding"); vpad.PaddingTop=UDim.new(0,5); vpad.PaddingLeft=UDim.new(0,5); vpad.PaddingRight=UDim.new(0,5); vpad.PaddingBottom=UDim.new(0,5); vpad.Parent=vScroll
local visualsExpanded=false
local function setVisualsExpanded(state)
    visualsExpanded=state
    TweenService:Create(vAura,TweenInfo.new(0.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(1,-10,0,state and 140 or 0)}):Play()
    TweenService:Create(vArrow,TweenInfo.new(0.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Rotation=state and 180 or 0}):Play()
end
vArrow.MouseButton1Click:Connect(function() setVisualsExpanded(not visualsExpanded) end)
vHeader.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then setVisualsExpanded(not visualsExpanded) end end)

-- WORLD toggles (взаимоисключающие, состояние хранится в states.worldMode)
local worldSetters = {}
local function makeWorldToggle(name)
    local _,_,_,_,setter = createToggleButton(vBasic, name, function(en)
        if en then
            states.worldMode = name
            for n, s in pairs(worldSetters) do if n ~= name then s(false) end end
            worldCleanup()
            worldApply()
        else
            if states.worldMode == name then
                states.worldMode = nil
                worldCleanup()
            end
        end
    end)
    worldSetters[name] = setter
end
makeWorldToggle("Sunset")
makeWorldToggle("Night")
makeWorldToggle("Day")
makeWorldToggle("Fog")

createToggleButton(vBasic,"Trail",function(en)
    states.trail = en
    if en then createTrail(); createColorPicker() else removeTrail(); closeColorPicker() end
end)
createToggleButton(vBasic,"NightVision",function(en) if en then startNightVision() else stopNightVision() end end)
createToggleButton(vBasic,"Zoom",function(en)
    states.zoom = en
    if en then workspace.CurrentCamera.FieldOfView=90 else workspace.CurrentCamera.FieldOfView=70 end
end)
local colorBtn=Instance.new("TextButton"); colorBtn.Size=UDim2.new(1,0,1,0); colorBtn.BackgroundTransparency=1; colorBtn.BorderSizePixel=0
colorBtn.Text="Aura Color"; colorBtn.TextColor3=Color3.fromRGB(235,238,242); colorBtn.TextSize=11; colorBtn.Font=FONT_ITALIC; colorBtn.Parent=vBasic; glassText(colorBtn,0.55)
colorBtn.MouseButton1Click:Connect(function() openAuraColorPicker() end)
local styleBtn=Instance.new("TextButton"); styleBtn.Size=UDim2.new(1,0,1,0); styleBtn.BackgroundTransparency=1; styleBtn.BorderSizePixel=0
styleBtn.Text="Style: "..states.auraStyle; styleBtn.TextColor3=Color3.fromRGB(235,238,242); styleBtn.TextSize=11; styleBtn.Font=FONT_ITALIC; styleBtn.Parent=vBasic; glassText(styleBtn,0.55)
styleBtn.MouseButton1Click:Connect(function()
    styleIndex=(styleIndex%#auraStyles)+1; states.auraStyle=auraStyles[styleIndex]
    styleBtn.Text="Style: "..states.auraStyle
    if states.aura then createAura() end
end)

-- КАРТОЧКИ АУР
local auraDefs={
    {kind="Halo",toggle=function(en) toggleHalo(en) end},
    {kind="Orbs",toggle=function(en) toggleAura(en) end},
    {kind="Wings",toggle=function(en) toggleWings(en) end},
    {kind="Particles",toggle=function(en) toggleAuraParticles(en) end},
    {kind="ColorCorrection",toggle=function(en) toggleColorCorrection(en) end},
    {kind="Bloom",toggle=function(en) toggleBloom(en) end},
    {kind="Nebulae",toggle=function(en) toggleNebula(en) end},
}
for _,d in ipairs(extraAuraDefs) do table.insert(auraDefs,{kind=d.name,toggle=function(en) toggleExtra(d.name,en) end}) end
for _,def in ipairs(auraDefs) do
    local card=Instance.new("TextButton")
    card.Text=""; card.AutoButtonColor=false
    card.Parent=vScroll
    local cardStroke=glassPanel(card,8,0.6)
    cardStroke.Transparency=1
    local vp=Instance.new("ViewportFrame"); vp.Size=UDim2.new(1,0,1,0); vp.Position=UDim2.new(0,0,0,0)
    vp.BackgroundTransparency=1; vp.BorderSizePixel=0; vp.Parent=card
    local upd=buildPreview(vp,def.kind); if upd then table.insert(previewUpdates,upd) end
    local en=false
    card.MouseButton1Click:Connect(function()
        en=not en
        if en then
            cardStroke.Color=Color3.fromRGB(255,255,255); cardStroke.Transparency=0; cardStroke.Thickness=1.5
        else
            cardStroke.Transparency=1; cardStroke.Thickness=1
        end
        def.toggle(en)
    end)
    card.MouseEnter:Connect(function() if not en then cardStroke.Color=Color3.fromRGB(255,255,255); cardStroke.Transparency=0.7 end end)
    card.MouseLeave:Connect(function() if not en then cardStroke.Transparency=1 end end)
end
previewConn=RunService.RenderStepped:Connect(function() local t=tick(); for _,f in ipairs(previewUpdates) do f(t) end end)

-- ESP watchdog
states.espLoop = RunService.Heartbeat:Connect(function()
    if not states.esp then return end
    espUpdate()
end)

-- =============================================
-- VISUALS WATCHDOG: восстанавливает всё после смерти / смены карты
-- =============================================
local lastVisualCheck = 0
visualWatchConn = RunService.Heartbeat:Connect(function()
    -- мир и NightVision держим каждый кадр (игра может сбрасывать Lighting)
    worldApply()
    nvApply()

    local cam = workspace.CurrentCamera
    if cam and states.zoom and cam.FieldOfView ~= 90 then cam.FieldOfView = 90 end

    -- тяжёлые проверки раз в 0.3 сек
    local now = tick()
    if now - lastVisualCheck < 0.3 then return end
    lastVisualCheck = now

    if not getRoot() then return end

    -- Trail
    if states.trail then
        local r = getRoot()
        if not states.trailObj or not states.trailObj.Parent or states.trailObj.Parent ~= r then
            createTrail()
        end
    end

    -- Ауры
    if states.halo then
        local p = visualInstances.haloParts[1]
        if not p or not p.Parent then createHalo() end
    end
    if states.aura then
        local p = visualInstances.auraParts[1]
        if not p or not p.Parent then createAura() end
    end
    if states.wings then
        local w = visualInstances.wingsModels[1]
        local p = w and w.feathers[1] and w.feathers[1].part
        if not p or not p.Parent then createWings() end
    end
    if states.auraParticles then
        local e = visualInstances.particlesEmitter
        if not e or not e.Parent then createAuraParticles() end
    end
    if states.nebula then
        local nb = visualInstances.nebula
        if not nb or not nb.cloud or not nb.cloud.Parent
            or not nb.groundAnchor or not nb.groundAnchor.Parent then
            createNebula()
        end
    end
    if states.colorCorrection then
        local cc = visualInstances.ccEffect
        if not cc or not cc.Parent then createColorCorrection() end
    end
    if states.bloom then
        local b = visualInstances.bloomEffect
        if not b or not b.Parent then createBloom() end
    end

    local rebuild = {}
    for name, ex in pairs(visualInstances.extra) do
        local bad = false
        if not ex.geo or not ex.geo.parts[1] or not ex.geo.parts[1].Parent then bad = true end
        local def = extraByName[name]
        if def and def.emit and (not ex.emitter or not ex.emitter.Parent) then bad = true end
        if bad then table.insert(rebuild, name) end
    end
    for _, name in ipairs(rebuild) do createExtra(name) end
end)

-- COMBAT
createToggleButton(combatButtons,"Fly",function(en)
    if en then
        combatSlider.Visible=true; createMiniSlider(combatSlider,"Fly Speed",10,200,states.flySpeed,function(v) states.flySpeed=v end)
        local c=LocalPlayer.Character; if not c then return end
        local r=c:FindFirstChild("HumanoidRootPart"); local h=c:FindFirstChildOfClass("Humanoid"); if not r or not h then return end
        h.PlatformStand=true
        states.flyGyro=Instance.new("BodyGyro"); states.flyGyro.P=9e4; states.flyGyro.MaxTorque=Vector3.new(9e9,9e9,9e9); states.flyGyro.CFrame=r.CFrame; states.flyGyro.Parent=r
        states.flyVel=Instance.new("BodyVelocity"); states.flyVel.Velocity=Vector3.zero; states.flyVel.MaxForce=Vector3.new(9e9,9e9,9e9); states.flyVel.Parent=r
        states.flyConn=RunService.RenderStepped:Connect(function()
            if not states.flyVel or not states.flyGyro then return end
            local cam=workspace.CurrentCamera; if not cam then return end
            local d=Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then d+=cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then d-=cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then d-=cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then d+=cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then d+=Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then d-=Vector3.yAxis end
            if d.Magnitude>0 then d=d.Unit*states.flySpeed end
            states.flyVel.Velocity=d; states.flyGyro.CFrame=cam.CFrame
        end)
    else
        combatSlider.Visible=false
        if states.flyConn then states.flyConn:Disconnect() end
        if states.flyGyro then states.flyGyro:Destroy() end
        if states.flyVel then states.flyVel:Destroy() end
        states.flyConn,states.flyGyro,states.flyVel=nil,nil,nil
        local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid"); if h then h.PlatformStand=false end
    end
end)
createToggleButton(combatButtons,"Noclip",function(en)
    if en then
        states.noclipConn=RunService.Stepped:Connect(function() if LocalPlayer.Character then for _,p in ipairs(LocalPlayer.Character:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end end)
    else
        if states.noclipConn then states.noclipConn:Disconnect() end; states.noclipConn=nil
        local c=LocalPlayer.Character; if c then for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=true end end end
    end
end)
createToggleButton(combatButtons,"Teleport",function(en)
    if en then
        states.teleportConn=UserInputService.InputBegan:Connect(function(i,gp)
            if gp then return end
            if i.UserInputType==Enum.UserInputType.MouseButton1 then
                local c=LocalPlayer.Character; if not c then return end
                local hrp=c:FindFirstChild("HumanoidRootPart"); if not hrp then return end
                local m=LocalPlayer:GetMouse(); if m.Target then hrp.CFrame=CFrame.new(m.Hit.Position+Vector3.new(0,3,0)) end
            end
        end)
    else if states.teleportConn then states.teleportConn:Disconnect() end; states.teleportConn=nil end
end)
createToggleButton(combatButtons,"ESP",function(en)
    if en then espEnable() else espDisable() end
end)
createToggleButton(combatButtons,"Aimbot",function(en) states.aimbot=en; if en then startAimbot() else stopAimbot() end end)
createToggleButton(combatButtons,"Autoaim",function(en) states.autoaim=en; if en then startAutoaim() else stopAutoaim() end end)
createToggleButton(combatButtons,"Speed",function(en)
    if en then
        combatSlider.Visible=true; createMiniSlider(combatSlider,"WalkSpeed",16,200,states.currentSpeed,function(v)
            states.currentSpeed=v; local c=LocalPlayer.Character; if c then local h=c:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=v end end
        end)
        local c=LocalPlayer.Character; if not c then return end
        local h=c:FindFirstChildOfClass("Humanoid"); if not h then return end
        states.savedSpeed=h.WalkSpeed; h.WalkSpeed=states.savedSpeed*states.speedMult
    else
        combatSlider.Visible=false
        local c=LocalPlayer.Character; if c then local h=c:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=states.savedSpeed end end
    end
end)
createToggleButton(combatButtons,"Blackbox",function(en)
    if en then
        states.bbConn=RunService.Heartbeat:Connect(function()
            local c=LocalPlayer.Character; if not c then return end
            local r=c:FindFirstChild("HumanoidRootPart"); local h=c:FindFirstChildOfClass("Humanoid"); if not r or not h or h.Health<=0 then return end
            if h.FloorMaterial==Enum.Material.Air then
                local p=Instance.new("Part"); p.Size=Vector3.new(6,0.5,6); p.Position=r.Position+Vector3.new(0,-3,0)
                p.Anchored=true; p.CanCollide=true; p.Transparency=0.5; p.Material=Enum.Material.SmoothPlastic; p.Color=Color3.fromRGB(200,220,255)
                p.Parent=workspace; Debris:AddItem(p,3)
            end
        end)
    else if states.bbConn then states.bbConn:Disconnect() end; states.bbConn=nil end
end)
createToggleButton(combatButtons,"Invisible",function(en)
    if en then
        local c=LocalPlayer.Character; if not c then return end
        for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then states.invisData[p]=p.Transparency; p.Transparency=1 end end
    else
        for p,tr in pairs(states.invisData) do if p and p.Parent then p.Transparency=tr end end
        states.invisData={}
    end
end)
createToggleButton(combatButtons,"3rdPerson",function(en) if en then enableThirdPerson() else disableThirdPerson() end end)

-- MISC
createToggleButton(miscButtons,"NoclipWalk",function(en)
    if en then local c=LocalPlayer.Character; if not c then return end; for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end
    else local c=LocalPlayer.Character; if c then for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=true end end end end
end)
createToggleButton(miscButtons,"X-Ray",function(en)
    if en then for _,v in ipairs(workspace:GetDescendants()) do if v:IsA("BasePart") and v.Transparency<1 then v.Transparency=0.5 end end
    else for _,v in ipairs(workspace:GetDescendants()) do if v:IsA("BasePart") and v.Transparency==0.5 then v.Transparency=0 end end end
end)
createToggleButton(miscButtons,"AntiAFK",function(en)
    if en then states.afkConn=LocalPlayer.Idled:Connect(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
    else if states.afkConn then states.afkConn:Disconnect() end; states.afkConn=nil end
end)
createToggleButton(miscButtons,"InfJump",function(en)
    if en then
        states.infJumpConn=UserInputService.JumpRequest:Connect(function() local c=LocalPlayer.Character; if c then local h=c:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end end)
    else if states.infJumpConn then states.infJumpConn:Disconnect() end; states.infJumpConn=nil end
end)
createToggleButton(miscButtons,"TP(T)",function(en)
    if en then
        states.tpConn=UserInputService.InputBegan:Connect(function(i,gp)
            if gp then return end
            if i.KeyCode==Enum.KeyCode.T then
                local mr=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"); if not mr then return end
                local cl,cd=nil,math.huge
                for _,pl in ipairs(Players:GetPlayers()) do if pl~=LocalPlayer then local c=pl.Character; local r=c and c:FindFirstChild("HumanoidRootPart"); if r then local d=(mr.Position-r.Position).Magnitude; if d<cd then cl=r; cd=d end end end end
                if cl then mr.CFrame=cl.CFrame+Vector3.new(0,3,0) end
            end
        end)
    else if states.tpConn then states.tpConn:Disconnect() end; states.tpConn=nil end
end)
createToggleButton(miscButtons,"Jump",function(en)
    if en then
        miscSlider.Visible=true; createMiniSlider(miscSlider,"JumpPower",50,300,states.currentJump,function(v)
            states.currentJump=v; local c=LocalPlayer.Character; if c then local h=c:FindFirstChildOfClass("Humanoid"); if h then h.JumpPower=v end end
        end)
    else
        miscSlider.Visible=false
        local c=LocalPlayer.Character; if c then local h=c:FindFirstChildOfClass("Humanoid"); if h then h.JumpPower=50 end end
    end
end)
createToggleButton(miscButtons,"ChatSpam",function(en) if en then openChatSpamWindow() else if chatspamGui then chatspamGui:Destroy() end; chatspamGui=nil end end)
createToggleButton(miscButtons,"TP Random",function(en)
    if en then
        local op={}
        for _,pl in ipairs(Players:GetPlayers()) do if pl~=LocalPlayer then table.insert(op,pl) end end
        if #op>0 then
            local rp=op[math.random(1,#op)]; local tc=rp.Character; local tr=tc and tc:FindFirstChild("HumanoidRootPart")
            local mr=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if tr and mr then mr.CFrame=tr.CFrame+Vector3.new(0,3,0) end
        end
    end
end)
createToggleButton(miscButtons,"Freecam",function(en) states.freecam=en; if en then startFreecam() else stopFreecam() end end)
createToggleButton(miscButtons,"FOV",function(en) if en then openFOVChanger() else if fovGui then fovGui:Destroy() end; fovGui=nil end end)
createToggleButton(miscButtons,"Time",function(en) if en then openTimeChanger() else if timeGui then timeGui:Destroy() end; timeGui=nil end end)

-- ADVANCED
createToggleButton(advancedButtons,"AutoClick",function(en)
    states.autoClick=en
    if en then states.autoClickConn=task.spawn(function() while states.autoClick do task.wait(1/states.autoClickSpeed); VirtualUser:ClickButton1(Vector2.new()) end end)
    else if states.autoClickConn then task.cancel(states.autoClickConn) end; states.autoClickConn=nil end
end)
createToggleButton(advancedButtons,"Stalk",function(en)
    states.stalk=en
    if en then
        states.stalkConn=RunService.Heartbeat:Connect(function()
            if not states.stalkTarget then
                local mr=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"); if not mr then return end
                local cl,cd=nil,math.huge
                for _,pl in ipairs(Players:GetPlayers()) do if pl~=LocalPlayer then local c=pl.Character; local r=c and c:FindFirstChild("HumanoidRootPart"); if r then local d=(mr.Position-r.Position).Magnitude; if d<cd then cl=pl; cd=d end end end end
                states.stalkTarget=cl
            end
            if states.stalkTarget then
                local tc=states.stalkTarget.Character; local tr=tc and tc:FindFirstChild("HumanoidRootPart")
                local mr=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if tr and mr then mr.CFrame=tr.CFrame+Vector3.new(0,3,0) end
            end
        end)
    else if states.stalkConn then states.stalkConn:Disconnect() end; states.stalkConn=nil; states.stalkTarget=nil end
end)
createToggleButton(advancedButtons,"Emotes",function(en) if en then openEmotesMenu() else stopCurrentEmote(); if states.emotesGui then states.emotesGui:Destroy() end; states.emotesGui=nil end end)
createToggleButton(advancedButtons,"ServerHop",function(en)
    if en then
        task.spawn(function()
            local pid=game.PlaceId; local sv={}
            pcall(function()
                local cur=""
                repeat
                    local resp=HttpService:JSONDecode(HttpService:GetAsync("https://games.roblox.com/v1/games/"..pid.."/servers/Public?sortOrder=Asc&limit=100&cursor="..cur))
                    for _,s in ipairs(resp.data) do if s.playing<s.maxPlayers then table.insert(sv,s.id) end end
                    cur=resp.nextPageCursor or ""
                until cur==""
            end)
            if #sv>0 then TeleportService:TeleportToPlaceInstance(pid,sv[math.random(1,#sv)],LocalPlayer) end
        end)
    end
end)
createToggleButton(advancedButtons,"Rejoin",function(en) if en then TeleportService:Teleport(game.PlaceId,LocalPlayer) end end)
createToggleButton(advancedButtons,"Spectate",function(en) if en then openSpectateList() else stopSpectate(); if spectateGui then spectateGui:Destroy() end; spectateGui=nil end end)
createToggleButton(advancedButtons,"Spinbot",function(en)
    states.spinbot=en
    if en then
        states.spinbotConn=RunService.RenderStepped:Connect(function()
            if not states.spinbot then return end
            local c=LocalPlayer.Character; if not c then return end
            local r=c:FindFirstChild("HumanoidRootPart"); if r then r.CFrame=r.CFrame*CFrame.Angles(0,math.rad(15),0) end
        end)
    else if states.spinbotConn then states.spinbotConn:Disconnect() end; states.spinbotConn=nil end
end)
createToggleButton(advancedButtons,"NameTag",function(en) if en then openNameChangeWindow() else removeNameTag(); if nameChangeGui then nameChangeGui:Destroy() end; nameChangeGui=nil end end)
createToggleButton(advancedButtons,"3rdPerson2",function(en) if en then enableThirdPerson() else disableThirdPerson() end end)
createToggleButton(advancedButtons,"ChatSpy",function(en) if en then startChatSpy() else stopChatSpy() end end)
createToggleButton(advancedButtons,"AntiKick",function(en) if en then startAntiKick() else stopAntiKick() end end)

-- СВОРАЧИВАНИЕ / ЗАКРЫТИЕ
local FULL_HEIGHT,MIN_HEIGHT=450,50
local function ToggleMinimize()
    isMinimized=not isMinimized; local dur=0.3
    if isMinimized then
        TweenService:Create(ContentGroup,TweenInfo.new(dur,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{GroupTransparency=1}):Play()
        TweenService:Create(MainFrame,TweenInfo.new(dur,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(0,700,0,MIN_HEIGHT)}):Play()
        task.delay(dur,function() if isMinimized then ContentGroup.Visible=false end end)
    else
        ContentGroup.Visible=true; SideMenu.Visible=true; tabs[currentTab].Visible=true
        TweenService:Create(ContentGroup,TweenInfo.new(dur,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{GroupTransparency=0}):Play()
        TweenService:Create(MainFrame,TweenInfo.new(dur,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(0,700,0,FULL_HEIGHT)}):Play()
    end
end
UserInputService.InputBegan:Connect(function(i) if i.KeyCode==Enum.KeyCode.LeftAlt or i.KeyCode==Enum.KeyCode.RightAlt then ToggleMinimize() end end)
local function closeAll()
    if visualWatchConn then visualWatchConn:Disconnect(); visualWatchConn=nil end
    if states.flyConn then states.flyConn:Disconnect() end
    if states.noclipConn then states.noclipConn:Disconnect() end
    if states.teleportConn then states.teleportConn:Disconnect() end
    if states.espLoop then states.espLoop:Disconnect(); states.espLoop=nil end
    espDisable()
    if states.bbConn then states.bbConn:Disconnect() end
    if states.afkConn then states.afkConn:Disconnect() end
    if states.infJumpConn then states.infJumpConn:Disconnect() end
    if states.tpConn then states.tpConn:Disconnect() end
    if states.autoClickConn then task.cancel(states.autoClickConn) end
    if states.stalkConn then states.stalkConn:Disconnect() end
    if states.spinbotConn then states.spinbotConn:Disconnect() end
    if states.chatspamConn then task.cancel(states.chatspamConn) end
    if states.antikickConn then states.antikickConn:Disconnect() end
    if states.freecamConn then states.freecamConn:Disconnect() end
    if states.freecamMouseConn then states.freecamMouseConn:Disconnect() end
    if states.chatspyConn then states.chatspyConn:Disconnect() end
    if previewConn then previewConn:Disconnect() end
    stopAimbot(); stopAutoaim(); disableThirdPerson(); stopSpectate(); stopCurrentEmote()
    removeNameTag(); states.trail=false; removeTrail(); stopChatSpy(); stopNightVision(); closeColorPicker()
    states.worldMode=nil; worldCleanup()
    removeAllVisuals()
    if topLabel then topLabel:Destroy() end
    if auraColorGui then auraColorGui:Destroy() end
    if states.emotesGui then states.emotesGui:Destroy() end
    if nameChangeGui then nameChangeGui:Destroy() end
    if spectateGui then spectateGui:Destroy() end
    if chatspamGui then chatspamGui:Destroy() end
    if fovGui then fovGui:Destroy() end
    if timeGui then timeGui:Destroy() end
    ScreenGui:Destroy()
end
CloseBtn.MouseButton1Click:Connect(closeAll)
ContentGroup.GroupTransparency=1
MainFrame.Size=UDim2.new(0,0,0,0); MainFrame.Position=UDim2.new(0.5,0,0.5,0)
TweenService:Create(MainFrame,TweenInfo.new(0.5,Enum.EasingStyle.Back),{Size=UDim2.new(0,700,0,FULL_HEIGHT),Position=UDim2.new(0.5,-350,0.5,-225)}):Play()
TweenService:Create(ContentGroup,TweenInfo.new(0.5,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{GroupTransparency=0}):Play()
print("[MAYAMI] v6.9 Loaded! Alt to minimize")