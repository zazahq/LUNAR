--[[
    Zex Hub - Rob Rush Integrated
    Merged: PrismHub features (silent aim, ESP, aimbot, triggerbot, fly, tracers, hit feedback, etc.)
    into Zex Hub UI (LinoriaLib). Optimized render loops, cached targets, batched UI updates.
]]

local repo = "https://raw.githubusercontent.com/SETHHHX/Zex-Ui-Lib/main/"

-- Re-executing leaves the previous window parented. Stacked 5k-instance UIs
-- are the real frame eater, so drop old copies before building a new one.
do
    local holders = {}
    if gethui then holders[#holders + 1] = gethui() end
    holders[#holders + 1] = game:GetService("CoreGui")
    local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
    if pg then holders[#holders + 1] = pg end
    for _, holder in ipairs(holders) do
        for _, gui in ipairs(holder:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Name == "Obsidian" then
                pcall(function() gui:Destroy() end)
            end
        end
    end
end

local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()

-- Load icons async to not block UI
task.spawn(function()
    if not Library:GetIcon("user") then
        pcall(function()
            local source = game:HttpGet("https://raw.githubusercontent.com/notpoiu/lucide-roblox-direct/refs/heads/main/source.lua")
            local icons = loadstring(source)()
            if type(icons) == "table" and type(icons.GetAsset) == "function" then
                Library:SetIconModule(icons)
            end
        end)
    end
end)

local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

local Window = Library:CreateWindow({
    Title = "LUNAR",
    Subtitle = "Rob Rush",
    Footer = "LUNAR",
    Icon = 99631978572502,
    NotifySide = "Right",
    ShowCustomCursor = false,
    DisableSearch = true,
    DisableNotificationBell = true,
    Center = true,
    AutoShow = true,
    Closable = true,
    Minimizable = true,
    MobileToggleIcon = 99631978572502,
    MobileToggleSize = 54,
    ShowMobileButtons = true,
    Snow = true,
    SnowCount = 28,
})

-- ============================================================
-- CONFIG
-- ============================================================
local CFG = {
    CfgVersion      = 8,
    MenuKey         = Enum.KeyCode.RightShift,
    AccentColor     = Color3.fromRGB(255, 79, 216),

    -- Whitelist (names ignored by ESP, silent aim, aimbot and triggerbot)
    WhitelistOn     = true,
    Whitelist       = {},

    -- Silent Aim
    SilentEnabled   = false,
    SilentKey       = Enum.KeyCode.LeftAlt,
    SilentPart      = "Head",
    SilentFOV       = 120,
    SilentVisible   = true,
    SilentTeamCheck = false,
    SilentPredict   = 0.12,
    SilentCircle    = true,
    SilentHitChance = 100,
    SilentMaxDist   = 0,
    SilentUseFOV    = false,
    SilentTargetMode = false,
    SilentTargetKey = "G",
    SilentTargetToggle = true,
    SilentTargetRadius = 260,
    SilentTargetLine = true,
    SilentDotSize = 10,

    -- Target roles for silent aim, aimbot, triggerbot and auto shoot
    TargetRoles      = { "Civilians", "Criminals", "Police" },
    IgnoreDowned     = true,

    -- Avatar skin (local)
    AvatarSkin = "Tung Tung Tung Sahur",
    AvatarSkinOn = false,
    AvatarFit = 1,

    -- Aimbot (Mouse)
    AimBotEnabled   = false,
    AimBotKeyHold   = true,
    AimBotKey       = Enum.KeyCode.Q,
    AimBotPart      = "Head",
    AimBotFOV       = 350,
    AimBotSmooth    = 50,
    AimBotPredict   = 0.10,
    AimBotVisible   = false,
    AimBotTeam      = false,
    AimBotCircle    = true,
    AimBotMaxDist   = 0,
    AimBotStrength  = 320,
    AimBotMenuPause = true,

    -- Triggerbot
    TrigEnabled     = false,
    TrigUseFov      = false,
    TrigPart        = "Chest",
    TrigReaction    = 0.08,
    TrigDelay       = 0.12,
    TrigTeam        = false,
    TrigWall        = true,

    -- Auto Shoot (fires any visible player in weapon range)
    AutoShootEnabled = false,
    AutoShootKeyHold = true,
    AutoShootKey     = Enum.KeyCode.H,
    AutoShootMaxDist = 0,
    AutoShootDelay   = 0,

    -- Instant Steal (fires the nearest ready RRLootPrompt)
    StealEnabled     = false,
    StealAuto        = false,
    StealKey         = Enum.KeyCode.T,
    StealRange       = 6,
    StealBreakGlass  = true,
    BagPanel         = false,
    BagPanelMode     = "Carried",
    BagHoverRadius   = 120,
    BagHoldLast      = true,
    BagHoldTime      = 5,
    WalkSpeedEnabled = false,
    WalkSpeed        = 3,
    AntiRagdoll      = false,
    NoClipPlayer     = false,

    -- Gun Mods
    NoRecoil        = false,
    NoCameraKick    = false,
    NoSpread        = false,

    -- Rapid Fire (local cadence override)
    RapidFireEnabled = false,
    RapidFireScale   = 0.7,

    -- Bullet Tracers
    TracerEnabled   = false,
    TracerColor     = Color3.fromRGB(255, 226, 122),
    TracerDuration  = 1.5,
    TracerThickness = 2,
    TracerFade      = 0.67,
    TracerGlow      = 0,

    -- FOV Rings
    FovEnabled      = true,
    FovMethod       = "Circle",
    FovThickness    = 2,
    FovColor1       = Color3.fromRGB(0, 229, 255),
    FovColor2       = Color3.fromRGB(255, 255, 255),
    FovBaseRotation = 0,
    FovSpin         = false,
    FovSpinSpeed    = 45,
    FovFill         = false,
    FovFillColor1   = Color3.fromRGB(0, 229, 255),
    FovFillColor2   = Color3.fromRGB(160, 245, 255),
    FovFillTransparency = 0.92,
    FovFillRotate   = 0,
    FovOutline      = true,
    FovOutlineColor = Color3.fromRGB(235, 250, 255),
    FovOutlineThickness = 1,
    FovOutlineRotation = 0,

    -- ESP (box / health / skeleton / chams / team colors)
    EspEnabled      = false,
    EspBox          = true,
    EspSkeleton     = true,
    EspHealth       = true,
    EspName         = true,
    EspBoxStyle     = "Corner",
    EspBoxOutline   = true,
    EspBoxFill      = true,
    EspBoxFillAlpha = 0.86,
    EspHeadDot      = false,
    EspHealthText   = true,
    EspDistance     = true,
    EspRoleTag      = true,
    EspWeaponIcon   = true,
    EspWeaponText   = true,
    EspSnaplines    = false,
    EspSnapOrigin   = "Bottom",
    EspOOFArrows    = true,
    EspOOFRadius    = 210,
    EspNameColor    = Color3.fromRGB(255, 255, 255),
    EspRoleColors   = false,
    EspRoleFilter   = "All",
    EspChams        = false,
    EspChamsVisible  = Color3.fromRGB(60, 255, 120),
    EspChamsHidden   = Color3.fromRGB(255, 55, 55),
    EspChamsVisAlpha = 0.55,
    EspChamsHideAlpha= 0.65,
    EspChamsOutline  = true,
    EspSmooth       = 120,
    EspOccludeDim   = 0,
    EspBoxColor     = Color3.fromRGB(255, 255, 255),
    EspSkellyColor  = Color3.fromRGB(255, 255, 255),
    EspHealthHigh   = Color3.fromRGB(62, 214, 110),
    EspHealthMid    = Color3.fromRGB(255, 176, 32),
    EspHealthLow    = Color3.fromRGB(232, 64, 64),
    EspMaxDist      = 500,
    EspRolePolice   = Color3.fromRGB(58, 140, 255),
    EspRoleCriminal = Color3.fromRGB(255, 72, 72),
    EspRoleCivilian = Color3.fromRGB(96, 220, 130),

    -- Hit Feedback
    Hitmarker       = false,
    HitOverlay      = false,
    HitOverlayColor1= Color3.fromRGB(255, 79, 216),
    HitOverlayColor2= Color3.fromRGB(120, 90, 255),
    HitOverlayLife  = 0.45,
    HitOverlayTransparency = 0.3,
    HitOverlaySize  = 140,
    HitOverlayFadeIn= 0.06,
    HitOverlayFadeOut = 0.2,
    HitSound        = false,
    HitSoundChoice  = "Moan",
    HitSoundVolume  = 0.5,

    -- Self Chams
    SelfChams       = false,
    SelfChamsColor  = Color3.fromRGB(80, 160, 255),
    SelfChamsTransparency = 0.35,

    -- World Lighting
    WorldLightEnabled = false,
    LightFullbright = false,
    LightAmbient    = Color3.fromRGB(150, 150, 165),
    LightOutdoor    = Color3.fromRGB(140, 140, 160),
    LightBrightness = 2,
    LightClockTime  = 14,
    LightFogColor   = Color3.fromRGB(190, 190, 200),
    LightFogEnd     = 1000,
    LightFogStart   = 0,
    LightGlobalShadows = true,
    LightExposure   = 0,
    LightEnvDiffuse = 1,
    LightEnvSpecular= 1,

    -- Post Effects
    PostEnabled     = false,
    ColorCorrection = false,
    CCTint          = Color3.fromRGB(255, 255, 255),
    CCBrightness    = 0,
    CCContrast      = 0,
    CCSaturation    = 0,
    Bloom           = false,
    BloomIntensity  = 0.8,
    BloomSize       = 24,
    BloomThreshold  = 0.9,
    MotionBlur      = false,
    BlurAmount      = 12,

    -- Potato Graphics
    PotatoGraphics  = false,

    -- Fly
    FlySpeed        = 45,

    -- Radar
    RadarEnabled    = false,
    RadarPosition   = "Top Left",
    RadarSize       = 220,
    RadarRange      = 500,
    RadarBgAlpha    = 0.35,
    RadarRotate     = true,
    RadarNames      = true,
    RadarDistance   = true,
    RadarRoleColors = true,
    RadarFilter     = "All",
    RadarEnemiesOnly= false,
    RadarBlipSize   = 7,
    RadarSweep      = true,

    -- Vehicles
    VehSpeedBoost   = false,
    VehExtraSpeed   = 0,
    VehHandling     = false,
    VehSpeedMult    = 1,
    VehGrip         = 1,
    VehFastReverse  = false,
    VehSafeExit     = true,
    VehPaint        = false,
    VehPaintColor   = Color3.fromRGB(255, 79, 216),
    VehPaintMode    = "Body",
    VehPaintStyle   = "Solid",
    VehPaintGlow    = 2,
    VehPaintTransparency = 0,
    VehPaintReflectance = 0,

    -- Rainbow Guns
    GunRainbow       = false,
    GunRainbowStyle  = "Chroma",
    GunRainbowSpeed  = 1,
    GunRainbowSat    = 0.85,
    GunRainbowVal    = 1,
    GunRainbowNeon   = true,
    GunRainbowAura   = true,

    -- Spinbot
    SpinEnabled     = false,
    SpinSpeed       = 720,
}

local CFG_DEFAULTS = {}
for k, v in pairs(CFG) do CFG_DEFAULTS[k] = v end

local CONFIG_FILE = "zexhub_robrush_config.lua"

local function cfgEmit(v)
    local t = typeof(v)
    if t == "boolean" then return v and "true" or "false" end
    if t == "number"  then return string.format("%.6g", v) end
    if t == "string"  then return string.format("%q", v) end
    if t == "Color3" then
        return string.format("Color3.fromRGB(%d, %d, %d)",
            math.floor(v.R * 255 + 0.5), math.floor(v.G * 255 + 0.5), math.floor(v.B * 255 + 0.5))
    end
    if t == "table" then
        local parts = {}
        for _, item in ipairs(v) do
            local s = cfgEmit(item)
            if not s then return nil end
            parts[#parts + 1] = s
        end
        return "{ " .. table.concat(parts, " | ") .. " }"
    end
    if t == "EnumItem" then
        local enumName, itemName = tostring(v):match("^Enum%.([%w_]+)%.([%w_]+)$")
        if enumName and itemName then
            return "Enum." .. enumName .. "." .. itemName
        end
    end
    return nil
end

local function cfgSerialize()
    local keys = {}
    for k in pairs(CFG) do keys[#keys + 1] = k end
    table.sort(keys)
    local out = { "-- Zex Hub Rob Rush config", "return {" }
    for _, k in ipairs(keys) do
        local line = cfgEmit(CFG[k])
        if line then out[#out + 1] = string.format("    %s = %s,", k, line) end
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

local function cfgSave()
    local wf = writefile
    if type(wf) ~= "function" then return end
    local ok, src = pcall(cfgSerialize)
    if not ok or type(src) ~= "string" then return end
    pcall(wf, CONFIG_FILE, src)
end
((getgenv and getgenv()) or _G).__ZEX_CFG_SAVE = cfgSave

local function cfgLoad()
    if not (readfile and isfile) then return end
    local okExists, exists = pcall(isfile, CONFIG_FILE)
    if not okExists or not exists then return end
    local okRead, src = pcall(readfile, CONFIG_FILE)
    if not okRead or type(src) ~= "string" then return end
    local loader = loadstring or load
    local chunk = loader and loader(src)
    if type(chunk) ~= "function" then return end
    local okRun, saved = pcall(chunk)
    if not okRun or type(saved) ~= "table" then return end
    local savedVer = tonumber(saved.CfgVersion) or -1
    local migrated = false
    if tonumber(saved.CfgVersion) ~= CFG.CfgVersion then
        local ver = tonumber(saved.CfgVersion) or 0
        if ver < 2 then
            -- v2: new visual defaults. Old pink FOV and unset glow/fill carry over badly,
            -- so those keys migrate once and everything else is kept.
            saved.CfgVersion = CFG.CfgVersion
            saved.FovColor1 = CFG.FovColor1
            saved.FovColor2 = CFG.FovColor2
            saved.FovFillColor1 = CFG.FovFillColor1
            saved.FovFillColor2 = CFG.FovFillColor2
            saved.FovFillTransparency = CFG.FovFillTransparency
            saved.FovOutlineColor = CFG.FovOutlineColor
            saved.EspBoxColor = CFG.EspBoxColor
            saved.EspSkellyColor = CFG.EspSkellyColor
            saved.EspRoleColors = CFG.EspRoleColors
            saved.EspRoleFilter = CFG.EspRoleFilter
            saved.EspMaxDist = CFG.EspMaxDist
            saved.EspRolePolice = CFG.EspRolePolice
            saved.EspRoleCriminal = CFG.EspRoleCriminal
            saved.EspRoleCivilian = CFG.EspRoleCivilian
            migrated = true
        end
        if ver < 3 then
            -- v3: infinite ESP range by default (0 = no limit)
            saved.CfgVersion = CFG.CfgVersion
            saved.EspMaxDist = CFG.EspMaxDist
            migrated = true
        end
        if ver < 4 then
            -- v4: silent aim respects line of sight (the server rejects wall shots),
            -- ESP is rebuilt lean and rapid fire is gone.
            saved.CfgVersion = CFG.CfgVersion
            saved.SilentVisible = true
            migrated = true
        end
        if ver < 5 then
            -- v5: name + weapon labels return, without backgrounds.
            saved.CfgVersion = CFG.CfgVersion
            saved.EspName = true
            saved.EspRoleColors = true
            saved.EspNameColor = CFG.EspNameColor
            migrated = true
        end
        if ver < 8 then
            -- v8: the aimbot sliders are owned by CFG, not the UI save file,
            -- so this pass sets the new defaults and caps FOV once.
            saved.CfgVersion = CFG.CfgVersion
            saved.AimBotFOV = math.min(tonumber(saved.AimBotFOV) or CFG.AimBotFOV, 350)
            saved.AimBotSmooth = CFG.AimBotSmooth
            migrated = true
        end
        if not migrated then
            pcall(function() delfile(CONFIG_FILE) end)
            cfgSave()
            return
        end
    end
    -- Slider ranges are authoritative: old configs can hold values past them.
    saved.AimBotFOV = math.clamp(tonumber(saved.AimBotFOV) or CFG.AimBotFOV, 0, 350)
    saved.AimBotSmooth = math.clamp(tonumber(saved.AimBotSmooth) or CFG.AimBotSmooth, 1, 100)
    for k, v in pairs(saved) do
        local cur = CFG[k]
        if cur ~= nil and typeof(v) == typeof(cur) then
            rawset(CFG, k, v)
        end
    end
    if migrated then cfgSave() end
    ((getgenv and getgenv()) or _G).__ZEX_CFG_MIG = { ver = savedVer, migrated = migrated, smooth = saved.AimBotSmooth, fov = saved.AimBotFOV }
end

cfgLoad()

if CFG.SilentEnabled then CFG.AimBotEnabled = false end
if isfile and not isfile(CONFIG_FILE) then cfgSave() end

-- ============================================================
-- GUN CONFIG RESTORE
-- ============================================================
-- Rapid fire is gone: the server enforces the per-weapon rr.cd, so a client
-- that fires faster only feeds the rate limiter. This repairs any cd/rpm a
-- previous 9999 RPM instance left behind; stock values only.
local GUN_CD = {
    ["rc556_m1"] = 0.0909, ["rc556_m2"] = 0.0909, ["rc556_m3"] = 0.0909,
    ["kl545_m1"] = 0.1, ["kl545_m2"] = 0.1, ["kl545_m3"] = 0.1,
    ["starh_m1"] = 0.1111, ["starh_m2"] = 0.1111, ["starh_m3"] = 0.1111,
    ["srreaper_m1"] = 0.0833, ["srreaper_m2"] = 0.0833, ["srreaper_m3"] = 0.0833,
    ["drm14_m1"] = 0.2, ["drm14_m2"] = 0.2, ["drm14_m3"] = 0.2,
    ["lmg_m2"] = 0.0857,
    ["jp7_m1"] = 0.0706, ["jp7_m2"] = 0.0706, ["jp7_m3"] = 0.0706,
    ["cb45_m1"] = 0.1, ["cb45_m2"] = 0.1, ["cb45_m3"] = 0.1,
    ["pdw90_m1"] = 0.0667, ["pdw90_m2"] = 0.0667, ["pdw90_m3"] = 0.0667,
    ["apscalar_m1"] = 0.06, ["apscalar_m2"] = 0.06, ["apscalar_m3"] = 0.06,
    ["mc10_m1"] = 0.0632, ["mc10_m2"] = 0.0632, ["mc10_m3"] = 0.0632,
    ["harris500_m1"] = 0.8571, ["harris500_m2"] = 0.8571, ["harris500_m3"] = 0.8571,
    ["ordr12_m1"] = 0.4, ["ordr12_m2"] = 0.4, ["ordr12_m3"] = 0.4,
    ["tag12k_m1"] = 0.2, ["tag12k_m2"] = 0.2, ["tag12k_m3"] = 0.2,
    ["dp9_m1"] = 0.15, ["dp9_m2"] = 0.15,
    ["lbr44_m1"] = 0.4,
    ["vulture50_m1"] = 0.2727, ["vulture50_m2"] = 0.2727,
}

pcall(function()
    local cfg = require(game:GetService("ReplicatedStorage"):WaitForChild("RobRushWeapons"):WaitForChild("Config"))
    for id, cd in pairs(GUN_CD) do
        local w = cfg[id]
        if type(w) == "table" and type(w.rr) == "table" then
            local cur = tonumber(w.rr.cd)
            local rpm = tonumber(w.rpm)
            if not cur or cur <= 0.02 or cur > 2 or (rpm and rpm >= 2000) then
                w.rr.cd = cd
                w.rpm = 60 / cd
            end
        end
    end
end)

-- ============================================================
-- SERVICES & GLOBALS
-- ============================================================
local cloneref = cloneref or clonereference or function(i) return i end
local Players          = cloneref(game:GetService("Players"))
local RunService       = cloneref(game:GetService("RunService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local Workspace        = cloneref(game:GetService("Workspace"))
local ReplicatedStorage= cloneref(game:GetService("ReplicatedStorage"))
local Lighting         = cloneref(game:GetService("Lighting"))
local SoundService     = cloneref(game:GetService("SoundService"))
local CoreGui          = cloneref(game:GetService("CoreGui"))

local LocalPlayer = Players.LocalPlayer

local GENV = getgenv and getgenv() or _G
GENV.__ZEX_CFG = CFG
GENV.__ZEX_STATS = GENV.__ZEX_STATS or { castCalls = 0, rewrites = 0, lastAim = 0 }
local DIAG = GENV.__ZEX_DIAG or {}
GENV.__ZEX_DIAG = DIAG

-- ============================================================
-- RIG CACHE & HITBOXES
-- ============================================================
local AIM_PARTS = {
    Head  = "RRHitHead",
    Chest = "Hitbox_Chest",
    Legs  = "Hitbox_Legs",
    Neck  = "RRHitHead",  -- aimed below the head centre, see aimPointOf
    fallback = { "RRHitHead", "Hitbox_Chest", "Hitbox_Legs", "Head", "HumanoidRootPart" },
}
local AIM_PART_ORDER = { "Head", "Chest", "Legs", "Neck", "Closest" }
local function aimPartDefault(v)
    for i, k in ipairs(AIM_PART_ORDER) do if k == v then return i end end
    return 1
end

local RIG_CACHE = setmetatable({}, { __mode = "k" })
local function rigInfo(char)
    local cached = RIG_CACHE[char]
    if cached then return cached end
    local isR15 = char:FindFirstChild("UpperTorso") ~= nil
    cached = { r15 = isR15, parts = {} }
    RIG_CACHE[char] = cached
    return cached
end

local function getChar(player)
    local char = player.Character
    if not char or not char:IsDescendantOf(Workspace) then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    if hum:GetState() == Enum.HumanoidStateType.Dead then return nil end
    return char, hum
end

local function rigPart(char, info, name)
    local p = info.parts[name]
    if p and p.Parent == char then return p end
    p = char:FindFirstChild(name)
    info.parts[name] = p
    return p
end

local function hitboxOf(char, choice)
    local wanted = AIM_PARTS[choice or CFG.SilentPart]
    if wanted then
        local part = char:FindFirstChild(wanted)
        if part then return part end
    end
    for _, name in ipairs(AIM_PARTS.fallback) do
        local part = char:FindFirstChild(name)
        if part then return part end
    end
    return nil
end

-- ============================================================
-- CAMERA & PROJECTION (CACHED PER FRAME)
-- ============================================================
local CAM_FRAME = nil
local function currentCamera()
    return CAM_FRAME or Workspace.CurrentCamera
end

local function w2s(pos)
    local cam = currentCamera()
    if not cam then return nil, false end
    local sp, onScreen = cam:WorldToViewportPoint(pos)
    if sp.Z <= 0 then return nil, false end
    return Vector2.new(sp.X, sp.Y), onScreen
end

local function viewport()
    local cam = currentCamera()
    return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

local GuiService = cloneref(game:GetService("GuiService"))

-- Aim resolution. Neck aims at the seam between head and chest; Closest
-- picks whichever hitbox point lands nearest the reference screen point.
local AIM_CHOICES = { "Head", "Chest", "Legs", "Neck" }

local function cursorRef()
    local ok, m = pcall(function() return UserInputService:GetMouseLocation() end)
    if not ok or typeof(m) ~= "Vector2" then
        local vp = viewport()
        return Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    end
    local okInset, inset = pcall(function() return GuiService:GetGuiInset() end)
    if okInset and typeof(inset) == "Vector2" then m = m - inset end
    return m
end

local function aimPointOf(part, choice)
    if choice ~= "Neck" then return part.Position end
    local char = part.Parent
    local chest = char and char:FindFirstChild("Hitbox_Chest")
    local y = part.Position.Y - part.Size.Y * 0.5
    if chest then
        local top = chest.Position.Y + chest.Size.Y * 0.5
        y = math.max((y + top) * 0.5, top - chest.Size.Y * 0.25)
    end
    return Vector3.new(part.Position.X, y, part.Position.Z)
end

local function aimSolve(char, choice, ref)
    if choice == "Closest" then
        local bestPart, bestPoint, bestDist
        for _, key in ipairs(AIM_CHOICES) do
            local p = hitboxOf(char, key)
            if p then
                local pt = aimPointOf(p, key)
                local sp = w2s(pt)
                if sp then
                    local d = (sp - ref).Magnitude
                    if not bestDist or d < bestDist then bestPart, bestPoint, bestDist = p, pt, d end
                end
            end
        end
        return bestPart, bestPoint
    end
    local p = hitboxOf(char, choice)
    if not p then return nil end
    return p, aimPointOf(p, choice)
end

-- ============================================================
-- TARGET VALIDATION (SHARED)
-- ============================================================
local TARGET = {}
TARGET.params = RaycastParams.new()
TARGET.params.FilterType = Enum.RaycastFilterType.Exclude
TARGET.params.IgnoreWater = true

function TARGET.sameTeam(plr)
    local mine, theirs = LocalPlayer.Team, plr.Team
    return mine ~= nil and theirs ~= nil and mine == theirs
end

local CarHitModule
local function carHitModule()
    if CarHitModule ~= nil then return CarHitModule or nil end
    local ok, mod = pcall(function()
        local folder = ReplicatedStorage:FindFirstChild("RobRunCharacter")
        local carScript = folder and folder:FindFirstChild("CarHit")
        return carScript and require(carScript)
    end)
    CarHitModule = (ok and type(mod) == "table") and mod or false
    return CarHitModule or nil
end

function TARGET.carPerson(inst, origin, delta, targetChar)
    if typeof(inst) ~= "Instance" or typeof(origin) ~= "Vector3" then return nil end
    if typeof(delta) ~= "Vector3" or delta.Magnitude < 0.5 then return nil end
    local carHit = carHitModule()
    if not carHit or type(carHit.carOf) ~= "function" or type(carHit.cast) ~= "function" then return nil end
    local ok, car, shape = pcall(carHit.carOf, inst)
    if not ok or not car then return nil end
    local chassis = car:FindFirstChild("Chassis")
    if not chassis or not chassis:IsA("BasePart") then return nil end
    local cf = chassis.CFrame
    local ok2, kind, _, person = pcall(carHit.cast, car, shape, cf,
        cf:PointToObjectSpace(origin), cf:VectorToObjectSpace(delta.Unit),
        delta.Magnitude, LocalPlayer.Character)
    if not ok2 or kind ~= "person" or type(person) ~= "table" then return nil end
    local pInst = person.Instance
    if typeof(pInst) ~= "Instance" then return nil end
    if targetChar and not pInst:IsDescendantOf(targetChar) then return nil end
    return person, car
end

function TARGET.seatCar(char)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local seat = hum and hum.SeatPart
    local node = seat
    while node and node ~= Workspace do
        if node:IsA("Model") then return node end
        node = node.Parent
    end
    return nil
end

-- Knocked / arrested / surrendered players lie on the ground waiting for a
-- revive. They cannot fight back, so aim features must not spend shots on
-- them while a standing target is available.
function TARGET.downed(char)
    if not char then return false end
    local state = char:GetAttribute("RRState")
    return state ~= nil and state ~= ""
end

-- A player sitting in a car is protected by the chassis and harder to hit.
-- Auto shoot treats anyone on foot as the better target and only falls back to
-- occupants when there is no standing, visible player.
function TARGET.seated(char)
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.SeatPart ~= nil
end

TARGET.SEATED_PENALTY = 50000

-- Sort key offset for auto shoot. Distance is added on top, so a lower number
-- always wins; the constants are far larger than any practical map distance.
function TARGET.penalty(char)
    local p = 0
    if TARGET.downed and TARGET.downed(char) then p = p + 100000 end
    if TARGET.seated and TARGET.seated(char) then p = p + TARGET.SEATED_PENALTY end
    return p
end

-- Windows are shootable: the game shatters them when a bullet lands. They must
-- not count as cover for the visibility check or the silent rewrite, or a
-- player standing behind a pane is ignored by auto shoot and silent aim.
function TARGET.glass(inst)
    if typeof(inst) ~= "Instance" or not inst:IsA("BasePart") then return false end
    if inst.Material == Enum.Material.Glass then return true end
    if string.find(string.lower(inst.Name), "glass", 1, true) then return true end
    return false
end

-- The map also lays invisible wall tops (RRWallTops) over fences; they never
-- render, so they must not block either.
function TARGET.phased(inst)
    if typeof(inst) ~= "Instance" then return false end
    if inst.Name == "WallTop" or inst:FindFirstAncestor("RRWallTops") then return true end
    return TARGET.glass(inst)
end

function TARGET.rayThrough(origin, direction, params)
    local total = direction.Magnitude
    if total < 0.01 then return nil end
    local unit = direction.Unit
    local traveled = 0
    for _ = 1, 8 do
        local hit = Workspace:Raycast(origin + unit * traveled, unit * (total - traveled), params)
        if not hit then return nil end
        if TARGET.phased(hit.Instance) then
            traveled = traveled + hit.Distance + 0.05
            if traveled >= total then return nil end
        else
            return hit
        end
    end
    return nil
end

function TARGET.canSeePoint(char, point)
    local cam = currentCamera()
    if not cam or not char or typeof(point) ~= "Vector3" then return false end
    local filter = { char }
    local myChar = LocalPlayer.Character
    if myChar and myChar ~= char then filter[#filter + 1] = myChar end
    local myCar = myChar and TARGET.seatCar(myChar)
    if myCar and myCar ~= char then filter[#filter + 1] = myCar end
    local params = TARGET.params
    params.FilterDescendantsInstances = filter
    local own = TARGET.seatCar(char)
    local function clear(from)
        local delta = point - from
        if delta.Magnitude < 0.5 then return true end
        local hit = TARGET.rayThrough(from, delta, params)
        if not hit then return true end
        if TARGET.carPerson(hit.Instance, from, delta, char) ~= nil then return true end
        if own and hit.Instance:IsDescendantOf(own) then return true end
        return false
    end
    if clear(cam.CFrame.Position) then return true end
    -- third person: the camera can sit behind cover while the muzzle is exposed
    local head = myChar and (myChar:FindFirstChild("RRHitHead") or myChar:FindFirstChild("Head") or myChar:FindFirstChild("HumanoidRootPart"))
    if head and (head.Position - point).Magnitude >= 0.5 then return clear(head.Position) end
    return false
end

function TARGET.canSee(plr, char, part)
    if not part then return false end
    return TARGET.canSeePoint(char, part.Position)
end

TARGET.SEE_PARTS = { "RRHitHead", "Hitbox_Chest", "Hitbox_Legs", "Head", "HumanoidRootPart" }
TARGET.SEE_OFFSETS = { { 0.34, 0 }, { -0.34, 0 }, { 0, 0.34 }, { 0, -0.34 } }

-- First body part with a clear line. Door frames graze the centre ray, so the
-- head and chest get edge samples before the target counts as hidden.
function TARGET.seeAny(char)
    if not char then return nil end
    for i = 1, #TARGET.SEE_PARTS do
        local p = char:FindFirstChild(TARGET.SEE_PARTS[i])
        if p and TARGET.canSee(nil, char, p) then return p, p.Position end
    end
    local cam = currentCamera()
    local right = cam and cam.CFrame.RightVector or Vector3.new(1, 0, 0)
    local up = cam and cam.CFrame.UpVector or Vector3.new(0, 1, 0)
    for i = 1, 2 do
        local p = char:FindFirstChild(TARGET.SEE_PARTS[i])
        if p then
            local s = p.Size
            for k = 1, #TARGET.SEE_OFFSETS do
                local o = TARGET.SEE_OFFSETS[k]
                local pt = p.Position + right * (s.X * o[1]) + up * (s.Y * o[2])
                if TARGET.canSeePoint(char, pt) then return p, pt end
            end
        end
    end
    return nil
end

local function whitelisted(plr)
    if not CFG.WhitelistOn then return false end
    local list = CFG.Whitelist
    if type(list) ~= "table" or #list == 0 then return false end
    local name = string.lower(tostring(plr.Name))
    local display = plr.DisplayName and string.lower(plr.DisplayName) or name
    for i = 1, #list do
        local entry = list[i]
        if type(entry) == "string" then
            entry = string.lower(entry)
            if entry == name or entry == display then return true end
        end
    end
    return false
end
GENV.__ZEX_WHITELISTED = whitelisted

function TARGET.valid(plr, part, teamCheck, seeFn, char, hum, ignoreRoles, ignoreDowned)
    if plr == LocalPlayer then return false end
    if whitelisted(plr) then return false end
    if not ignoreRoles and TARGET.roleAllowed and not TARGET.roleAllowed(plr) then return false end
    if not char then char, hum = getChar(plr) elseif not hum then hum = char:FindFirstChildOfClass("Humanoid") end
    if not char or not hum or not char:IsDescendantOf(Workspace) then return false end
    if not ignoreDowned and CFG.IgnoreDowned and TARGET.downed and TARGET.downed(char) then return false end
    if hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then return false end
    if not part or not part:IsDescendantOf(char) then return false end
    if teamCheck and TARGET.sameTeam(plr) then return false end
    if seeFn and not seeFn(plr, char, part) then return false end
    return true
end
GENV.__ZEX_TARGET = TARGET

-- ============================================================
-- VISIBILITY CACHE (SHARED, RATE LIMITED)
-- ============================================================
local VIS = { cache = {}, budget = 0, interval = 0.15, perFrame = 12 }

local function visSample(char)
    local root = char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("UpperTorso")
    if not root then return true end
    return TARGET.canSee(nil, char, root)
end

function TARGET.cachedSee(plr, char)
    local entry = VIS.cache[plr]
    local now = os.clock()
    if entry and now - entry.at < VIS.interval then return entry.visible end
    if VIS.budget <= 0 then return entry and entry.visible or true end
    VIS.budget = VIS.budget - 1
    local ok, visible = pcall(visSample, char)
    if not ok then visible = true end
    VIS.cache[plr] = { visible = visible == true, at = now }
    return visible == true
end

-- ============================================================
-- INPUT STATE (EVENT-DRIVEN)
-- ============================================================
local KEY_DOWN = {}

UserInputService.InputBegan:Connect(function(input)
    KEY_DOWN[input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode or input.UserInputType] = true
end)
UserInputService.InputEnded:Connect(function(input)
    local key = input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode or input.UserInputType
    KEY_DOWN[key] = nil
end)
UserInputService.WindowFocusReleased:Connect(function() table.clear(KEY_DOWN) end)
UserInputService.TextBoxFocusReleased:Connect(function() table.clear(KEY_DOWN) end)

local function keyHeld(key)
    if typeof(key) ~= "EnumItem" then return false end
    if KEY_DOWN[key] == true then return true end
    if key.EnumType == Enum.KeyCode then return UserInputService:IsKeyDown(key) end
    if key.EnumType == Enum.UserInputType then return UserInputService:IsMouseButtonPressed(key) end
    return false
end

local function keyName(value)
    if typeof(value) == "EnumItem" then return value.Name end
    if type(value) == "table" then
        for k, v in pairs(value) do
            if v == true then return keyName(k) end
            if type(k) == "number" then return keyName(v) end
        end
        return ""
    end
    if type(value) == "boolean" then return "" end
    local s = tostring(value or "")
    s = s:gsub("^Enum%.KeyCode%.", ""):gsub("^Enum%.UserInputType%.", "")
    if s == "" or s == "None" or s == "Unknown" then return "" end
    return s
end

local function keyHeldValue(value)
    if typeof(value) == "EnumItem" then return keyHeld(value) end
    local name = keyName(value)
    if name ~= "" then
        local ok, code = pcall(function() return Enum.KeyCode[name] end)
        if ok and code then return keyHeld(code) end
        local ok2, btn = pcall(function() return Enum.UserInputType[name] end)
        if ok2 and btn then return keyHeld(btn) end
    end
    return false
end

local function pickerValue(id)
    local o = Options and Options[id]
    local v = o and o.Value
    if v ~= nil then return v end
    return nil
end

local function liveKey(cfgValue, pickerId)
    local v = pickerValue(pickerId)
    if v ~= nil and keyName(v) ~= "" then return v end
    return cfgValue
end

-- Hold mode: the key is the trigger. Toggle mode: the key flips the aimbot
-- on and off, and a latch keeps one press from flipping it twice per frame.
local function aimbotKeyDown()
    local st = GENV.__ZEX_AIM_KEY
    if not st then
        st = { toggled = false, wasDown = false }
        GENV.__ZEX_AIM_KEY = st
    end
    local down = keyHeldValue(liveKey(CFG.AimBotKey, "AimBotKey"))
    local wasDown = st.wasDown
    st.wasDown = down
    if CFG.AimBotKeyHold then
        st.toggled = false
        return down
    end
    local blocked = UserInputService:GetFocusedTextBox() ~= nil
        or (CFG.AimBotMenuPause and Library and Library.Open)
    if down and not wasDown and not blocked then
        st.toggled = not st.toggled
    end
    return st.toggled == true
end

local function resolveAimKey(value)
    if typeof(value) == "EnumItem" then return value end
    local ok, code = pcall(function() return Enum.KeyCode[value] end)
    if ok and code then return code end
    local ok2, btn = pcall(function() return Enum.UserInputType[value] end)
    if ok2 and btn and btn.Name:find("Mouse") then return btn end
    for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do
        if item.Name == value then return item end
    end
    return Enum.KeyCode.LeftAlt
end

GENV.__ZEX_KEYS = KEY_DOWN

-- ============================================================
-- ESP RENDERER - BOX / HEALTH / SKELETON / CHAMS
-- ============================================================
local ESP_Z = { box = 2, health = 3, skeleton = 3 }
local ESP_GUI = nil
local ESP_CACHE = {}
GENV.__ZEX_ESP = ESP_CACHE

-- Re-execution scrub: kill the previous instance's render loop, its screen
-- guis and its chams so two builds can never paint over each other.
do
    local old = GENV.__ZEX_RENDER_CONN
    if old then pcall(function() old:Disconnect() end) end
    GENV.__ZEX_RENDER_CONN = nil
    pcall(function() RunService:UnbindFromRenderStep("ZEX_SPRINT_FIX") end)
    if GENV.__ZEX_SPRINT_HB then pcall(function() GENV.__ZEX_SPRINT_HB:Disconnect() end) end
    GENV.__ZEX_SPRINT_HB = nil
    -- a previous instance may have died mid-burst with the trigger held
    if type(mouse1release) == "function" then pcall(mouse1release) end
    local parent = (gethui and gethui()) or CoreGui
    for _, sg in ipairs(parent:GetChildren()) do
        if sg:IsA("ScreenGui") and (sg.Name == "ZEX_ESP" or sg.Name == "ZEX_LOOT_ESP" or sg.Name == "ZEX_OVERLAY" or sg.Name == "ZEX_SILENT" or sg.Name == "ZEX_TRACER") then
            pcall(function() sg:Destroy() end)
        end
    end
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("Highlight") and (d.Name == "ZEX_Chams" or d.Name == "ZEX_ChamsVisible" or d.Name == "ZEX_ChamsHidden") then
            pcall(function() d:Destroy() end)
        end
    end
end

local function espGui()
    if ESP_GUI and ESP_GUI.Parent then return ESP_GUI end
    local parent = (gethui and gethui()) or CoreGui
    for _, sg in ipairs(parent:GetChildren()) do
        if sg:IsA("ScreenGui") and sg.Name == "ZEX_ESP" then pcall(function() sg:Destroy() end) end
    end
    for key in pairs(ESP_CACHE) do ESP_CACHE[key] = nil end
    ESP_GUI = Instance.new("ScreenGui")
    ESP_GUI.Name = "ZEX_ESP"
    ESP_GUI.ResetOnSpawn = false
    ESP_GUI.IgnoreGuiInset = true
    ESP_GUI.DisplayOrder = 1000
    ESP_GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ESP_GUI.Enabled = true
    ESP_GUI.Parent = parent
    return ESP_GUI
end

local function espBox(parent, name, z)
    local f = Instance.new("Frame")
    f.Name = name
    f.BackgroundColor3 = Color3.new(1, 1, 1)
    f.BorderSizePixel = 0
    f.Visible = false
    f.ZIndex = z
    f.Parent = parent
    return f
end

local function setColor(obj, prop, color)
    if obj[prop] ~= color then obj[prop] = color end
end

local function setVisible(obj, visible)
    if obj.Visible ~= visible then obj.Visible = visible end
end

local function setEnabled(obj, enabled)
    if obj.Enabled ~= enabled then obj.Enabled = enabled end
end

local function placeLine(frame, ax, ay, bx, by, thickness)
    local dx, dy = bx - ax, by - ay
    local len = math.sqrt(dx * dx + dy * dy)
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.fromOffset((ax + bx) * 0.5, (ay + by) * 0.5)
    frame.Size = UDim2.fromOffset(math.max(len, 1), thickness)
    frame.Rotation = math.deg(math.atan2(dy, dx))
end

local function dim(color, fade)
    if not color then return Color3.new(1, 1, 1) end
    if not fade or fade <= 0 then return color end
    return color:Lerp(Color3.new(0, 0, 0), fade)
end

local function healthColor(frac)
    local low = CFG.EspHealthLow
    local mid = CFG.EspHealthMid
    local high = CFG.EspHealthHigh
    if typeof(low) ~= "Color3" then low = Color3.fromRGB(232, 64, 64) end
    if typeof(mid) ~= "Color3" then mid = Color3.fromRGB(255, 176, 32) end
    if typeof(high) ~= "Color3" then high = Color3.fromRGB(62, 214, 110) end
    if frac < 0.35 then return low:Lerp(mid, math.clamp(frac / 0.35, 0, 1)) end
    return mid:Lerp(high, math.clamp((frac - 0.35) / 0.65, 0, 1))
end

-- Player:GetAttribute("RRRole") is replicated for every player.
local ROLE_FILTER_MAP = { Criminals = "Criminal", Police = "Police", Civilians = "Civilian" }

local function roleOf(player)
    local role = player:GetAttribute("RRRole")
    if role == "Police" or role == "Criminal" or role == "Civilian" then return role end
    return "Civilian"
end

local function roleColor(role)
    if role == "Police" then return CFG.EspRolePolice or Color3.fromRGB(58, 140, 255) end
    if role == "Criminal" then return CFG.EspRoleCriminal or Color3.fromRGB(255, 72, 72) end
    return CFG.EspRoleCivilian or Color3.fromRGB(96, 220, 130)
end

local function roleAllowed(player)
    local filter = CFG.EspRoleFilter
    if not filter or filter == "All" then return true end
    local want = ROLE_FILTER_MAP[filter]
    if not want then return true end
    return roleOf(player) == want
end

-- Aim target filter: checked by silent aim, aimbot, triggerbot and auto shoot.
-- An empty selection means every role is targetable.
TARGET.ROLE_MAP = { Civilians = "Civilian", Criminals = "Criminal", Police = "Police" }
function TARGET.roleAllowed(player)
    local roles = CFG.TargetRoles
    if type(roles) ~= "table" or #roles == 0 then return true end
    local role = roleOf(player)
    for i = 1, #roles do
        if TARGET.ROLE_MAP[roles[i]] == role then return true end
    end
    return false
end

-- Joint pairs per rig. R15 joints come from the rig attachments: the body
-- parts in this game are bone-driven and their CFrame axes do not follow the
-- limb, so part-edge math scatters the skeleton. Attachments sit exactly on
-- the joint in every pose. R6 keeps the part-edge math.
local R15_BONES = {
    { "headTop", "head" }, { "neck", "pelvis" },
    { "neck", "lShoulder" }, { "lShoulder", "lElbow" }, { "lElbow", "lWrist" }, { "lWrist", "lHand" },
    { "neck", "rShoulder" }, { "rShoulder", "rElbow" }, { "rElbow", "rWrist" }, { "rWrist", "rHand" },
    { "pelvis", "lHip" }, { "lHip", "lKnee" }, { "lKnee", "lAnkle" }, { "lAnkle", "lFoot" },
    { "pelvis", "rHip" }, { "rHip", "rKnee" }, { "rKnee", "rAnkle" }, { "rAnkle", "rFoot" },
}
local R6_BONES = {
    { "headTop", "head" }, { "neck", "pelvis" },
    { "neck", "lShoulder" }, { "lShoulder", "lHand" },
    { "neck", "rShoulder" }, { "rShoulder", "rHand" },
    { "pelvis", "lHip" }, { "lHip", "lFoot" },
    { "pelvis", "rHip" }, { "rHip", "rFoot" },
}
local MAX_BONES = math.max(#R15_BONES, #R6_BONES)

local function edge(part, top)
    if not part then return nil end
    return part.CFrame * Vector3.new(0, (top and 1 or -1) * part.Size.Y * 0.5, 0)
end

local function rigJoints(char, info)
    local j = {}
    if info.r15 then
        -- Attachment specs live on R15_BONES: the main chunk is already at the
        -- 200-local limit and function locals do not count against it.
        local specs = R15_BONES.attachSpecs
        if not specs then
            specs = {
                head = { "Head", "NeckRigAttachment" },
                headTop = { "Head", "HatAttachment", "HairAttachment" },
                neck = { "UpperTorso", "NeckRigAttachment" },
                lShoulder = { "UpperTorso", "LeftShoulderRigAttachment" },
                lElbow = { "LeftUpperArm", "LeftElbowRigAttachment" },
                lWrist = { "LeftLowerArm", "LeftWristRigAttachment" },
                lHand = { "LeftHand", "LeftGripAttachment" },
                rShoulder = { "UpperTorso", "RightShoulderRigAttachment" },
                rElbow = { "RightUpperArm", "RightElbowRigAttachment" },
                rWrist = { "RightLowerArm", "RightWristRigAttachment" },
                rHand = { "RightHand", "RightGripAttachment" },
                lHip = { "LowerTorso", "LeftHipRigAttachment" },
                lKnee = { "LeftUpperLeg", "LeftKneeRigAttachment" },
                lAnkle = { "LeftLowerLeg", "LeftAnkleRigAttachment" },
                lFoot = { "LeftFoot", "LeftFootAttachment" },
                rHip = { "LowerTorso", "RightHipRigAttachment" },
                rKnee = { "RightUpperLeg", "RightKneeRigAttachment" },
                rAnkle = { "RightLowerLeg", "RightAnkleRigAttachment" },
                rFoot = { "RightFoot", "RightFootAttachment" },
            }
            R15_BONES.attachSpecs = specs
        end
        local cache = R15_BONES.attachCache
        if not cache then
            cache = setmetatable({}, { __mode = "k" })
            R15_BONES.attachCache = cache
        end
        local map = cache[char]
        if not map then
            map = {}
            local found = 0
            for key, spec in pairs(specs) do
                local part = char:FindFirstChild(spec[1])
                if part then
                    for i = 2, #spec do
                        local att = part:FindFirstChild(spec[i])
                        if att and att:IsA("Attachment") then
                            map[key] = att
                            found = found + 1
                            break
                        end
                    end
                end
            end
            map.__found = found
            if found >= 16 then cache[char] = map end
        end
        if (map.__found or 0) >= 12 then
            for key, att in pairs(map) do
                if key ~= "__found" and att then j[key] = att.WorldPosition end
            end
            if j.lHip and j.rHip then
                j.pelvis = (j.lHip + j.rHip) * 0.5
            elseif j.lHip then
                j.pelvis = j.lHip
            elseif j.rHip then
                j.pelvis = j.rHip
            end
        end
        -- fill anything the attachments did not provide
        local head = char:FindFirstChild("Head")
        local upper = char:FindFirstChild("UpperTorso")
        local lower = char:FindFirstChild("LowerTorso")
        local luarm = char:FindFirstChild("LeftUpperArm")
        local llarm = char:FindFirstChild("LeftLowerArm")
        local lhand = char:FindFirstChild("LeftHand")
        local ruarm = char:FindFirstChild("RightUpperArm")
        local rlarm = char:FindFirstChild("RightLowerArm")
        local rhand = char:FindFirstChild("RightHand")
        local luleg = char:FindFirstChild("LeftUpperLeg")
        local llleg = char:FindFirstChild("LeftLowerLeg")
        local lfoot = char:FindFirstChild("LeftFoot")
        local ruleg = char:FindFirstChild("RightUpperLeg")
        local rlleg = char:FindFirstChild("RightLowerLeg")
        local rfoot = char:FindFirstChild("RightFoot")
        j.head = j.head or (head and (head.CFrame * Vector3.new(0, -head.Size.Y * 0.5, 0)))
        j.headTop = j.headTop or edge(head, true)
        j.neck = j.neck or (upper and (upper.CFrame * Vector3.new(0, upper.Size.Y * 0.5, 0)))
        j.chest = j.neck
        j.pelvis = j.pelvis or (lower and (lower.CFrame * Vector3.new(0, -lower.Size.Y * 0.5, 0)))
        j.lShoulder = j.lShoulder or edge(luarm, true)
        j.lElbow = j.lElbow or edge(luarm, false)
        j.lWrist = j.lWrist or edge(llarm, false)
        j.lHand = j.lHand or (lhand and lhand.Position)
        j.rShoulder = j.rShoulder or edge(ruarm, true)
        j.rElbow = j.rElbow or edge(ruarm, false)
        j.rWrist = j.rWrist or edge(rlarm, false)
        j.rHand = j.rHand or (rhand and rhand.Position)
        j.lHip = j.lHip or edge(luleg, true)
        j.lKnee = j.lKnee or edge(luleg, false)
        j.lAnkle = j.lAnkle or edge(llleg, false)
        j.lFoot = j.lFoot or (lfoot and lfoot.Position)
        j.rHip = j.rHip or edge(ruleg, true)
        j.rKnee = j.rKnee or edge(ruleg, false)
        j.rAnkle = j.rAnkle or edge(rlleg, false)
        j.rFoot = j.rFoot or (rfoot and rfoot.Position)
    else
        local head = char:FindFirstChild("Head")
        local torso = char:FindFirstChild("Torso")
        local larm = char:FindFirstChild("Left Arm")
        local rarm = char:FindFirstChild("Right Arm")
        local lleg = char:FindFirstChild("Left Leg")
        local rleg = char:FindFirstChild("Right Leg")
        j.head = head and (head.CFrame * Vector3.new(0, -head.Size.Y * 0.5, 0))
        j.headTop = edge(head, true)
        j.neck = torso and (torso.CFrame * Vector3.new(0, torso.Size.Y * 0.5, 0))
        j.chest = j.neck
        j.pelvis = torso and (torso.CFrame * Vector3.new(0, -torso.Size.Y * 0.5, 0))
        j.lShoulder = edge(larm, true)
        j.lHand = edge(larm, false)
        j.rShoulder = edge(rarm, true)
        j.rHand = edge(rarm, false)
        j.lHip = edge(lleg, true)
        j.lFoot = edge(lleg, false)
        j.rHip = edge(rleg, true)
        j.rFoot = edge(rleg, false)
    end
    return j
end

-- Chams
local CHAMS = {}
GENV.__ZEX_CHAMS = CHAMS

local function makeChams(player)
    local c = {}
    c.hl = Instance.new("Highlight")
    c.hl.Name = "ZEX_Chams"
    c.hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    c.hl.Enabled = false
    c.hl.Parent = Workspace
    CHAMS[player] = c
    return c
end

local function destroyChams(player)
    local c = CHAMS[player]
    if not c then return end
    CHAMS[player] = nil
    if c.hl then pcall(function() c.hl:Destroy() end) end
    if c.hlVis then pcall(function() c.hlVis:Destroy() end) end
    if c.hlHide then pcall(function() c.hlHide:Destroy() end) end
end

local function updateChams(player, isVis)
    local c = CHAMS[player]
    local off = (not CFG.EspEnabled) or (not CFG.EspChams)
    if off then
        if c and c.hl and c.hl.Enabled then
            c.hl.Adornee = nil
            c.hl.Enabled = false
        end
        return
    end
    local char = getChar(player)
    if not char then
        if c and c.hl then c.hl.Adornee = nil; c.hl.Enabled = false end
        return
    end
    c = c or makeChams(player)
    local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local dist = (root and myRoot) and (root.Position - myRoot.Position).Magnitude or 0
    local on = root ~= nil and (CFG.EspMaxDist <= 0 or dist <= CFG.EspMaxDist) and roleAllowed(player)
    local outline = CFG.EspChamsOutline and 0.1 or 1
    local visAlpha = math.clamp(tonumber(CFG.EspChamsVisAlpha) or 0.55, 0, 0.95)
    local hideAlpha = math.clamp(tonumber(CFG.EspChamsHideAlpha) or 0.65, 0, 0.95)
    local visible = (isVis ~= nil) and isVis or TARGET.cachedSee(player, char)
    local col = visible and CFG.EspChamsVisible or CFG.EspChamsHidden
    local alpha = visible and visAlpha or hideAlpha
    local adornee = on and char or nil
    if c.hl.Adornee ~= adornee then c.hl.Adornee = adornee end
    setColor(c.hl, "FillColor", col)
    setColor(c.hl, "OutlineColor", col)
    if c.hl.FillTransparency ~= alpha then c.hl.FillTransparency = alpha end
    if c.hl.OutlineTransparency ~= outline then c.hl.OutlineTransparency = outline end
    setEnabled(c.hl, on)
end

-- Loot carries the weapon art (atlas sheet + rect) the HUD uses.
local ESP_LOOT = nil
pcall(function()
    ESP_LOOT = require(ReplicatedStorage:WaitForChild("RobRushCharacter", 10):WaitForChild("Loot", 10))
end)

local function weaponIconInfo(char)
    local id = char and char:GetAttribute("Weapon")
    if not id or id == "" or not ESP_LOOT or not ESP_LOOT.ITEMS then return nil end
    local item = ESP_LOOT.ITEMS[id]
    if not item or not item.rect then return nil end
    return {
        sheet = item.sheet or ESP_LOOT.ICONS,
        rect = item.rect,
        name = item.name or item.displayName or id,
    }
end

function ESP_Z.formatWeapon(wid)
    if not wid or wid == "" then return nil end
    if ESP_LOOT and ESP_LOOT.ITEMS and ESP_LOOT.ITEMS[wid] then
        local item = ESP_LOOT.ITEMS[wid]
        if item.displayName or item.name then return tostring(item.displayName or item.name) end
    end
    local clean = tostring(wid):gsub("_", " ")
    return clean
end

function ESP_Z.placeSeg(f, x, y, w, h, col, outlineOn)
    f.Position = UDim2.fromOffset(x, y)
    f.Size = UDim2.fromOffset(math.max(w, 1), math.max(h, 1))
    setColor(f, "BackgroundColor3", col)
    if f:FindFirstChild("Stroke") then
        if f.Stroke.Enabled ~= outlineOn then f.Stroke.Enabled = outlineOn end
    end
    setVisible(f, true)
end

local function makeLabel(parent, name, z, font, size)
    local t = Instance.new("TextLabel")
    t.Name = name
    t.BackgroundTransparency = 1
    t.BorderSizePixel = 0
    t.AnchorPoint = Vector2.new(0.5, 1)
    t.Size = UDim2.fromOffset(0, (size or 12) + 2)
    t.AutomaticSize = Enum.AutomaticSize.X
    t.Font = font or Enum.Font.GothamSemibold
    t.TextSize = size or 12
    t.TextColor3 = Color3.new(1, 1, 1)
    t.TextStrokeTransparency = 0.15
    t.TextStrokeColor3 = Color3.new(0, 0, 0)
    t.Visible = false
    t.ZIndex = z
    t.Parent = parent
    return t
end

local function makeEsp(player)
    local e = { lines = {}, corners = {}, sm = {}, hpSmooth = 1 }
    local parent = espGui()

    e.roleLabel = makeLabel(parent, "role", ESP_Z.box + 2, Enum.Font.GothamBold, 11)
    e.roleLabel.AnchorPoint = Vector2.new(0.5, 1)
    e.name = makeLabel(parent, "name", ESP_Z.box + 2, Enum.Font.Code, 12)
    e.name.AnchorPoint = Vector2.new(0.5, 1)

    e.info = makeLabel(parent, "info", ESP_Z.box + 2, Enum.Font.GothamMedium, 11)
    e.info.AnchorPoint = Vector2.new(0.5, 0)
    e.info.TextColor3 = Color3.fromRGB(220, 225, 235)

    e.wicon = Instance.new("ImageLabel")
    e.wicon.Name = "wicon"
    e.wicon.BackgroundTransparency = 1
    e.wicon.BorderSizePixel = 0
    e.wicon.AnchorPoint = Vector2.new(0.5, 1)
    e.wicon.ScaleType = Enum.ScaleType.Fit
    e.wicon.Size = UDim2.fromOffset(52, 20)
    e.wicon.Visible = false
    e.wicon.ZIndex = ESP_Z.box + 2
    e.wicon.Parent = parent

    -- Outer dark outline frame for Full / Rounded box modes
    e.boxOuter = espBox(parent, "boxOuter", ESP_Z.box - 1)
    e.boxOuter.BackgroundTransparency = 1
    local outerStroke = Instance.new("UIStroke")
    outerStroke.Thickness = 2.6
    outerStroke.Color = Color3.new(0, 0, 0)
    outerStroke.Transparency = 0.25
    outerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    outerStroke.Parent = e.boxOuter
    e.outerStroke = outerStroke
    local outerCorner = Instance.new("UICorner")
    outerCorner.CornerRadius = UDim.new(0, 0)
    outerCorner.Parent = e.boxOuter
    e.outerCorner = outerCorner

    -- Main box frame + gradient fill
    e.box = espBox(parent, "box", ESP_Z.box)
    e.box.BackgroundTransparency = 1
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.25
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = e.box
    e.stroke = stroke
    local boxCorner = Instance.new("UICorner")
    boxCorner.CornerRadius = UDim.new(0, 0)
    boxCorner.Parent = e.box
    e.boxCorner = boxCorner

    e.boxFill = espBox(e.box, "fill", ESP_Z.box - 1)
    e.boxFill.Size = UDim2.fromScale(1, 1)
    e.boxFill.Position = UDim2.fromOffset(0, 0)
    e.boxFill.BackgroundTransparency = 0
    local fillGrad = Instance.new("UIGradient")
    fillGrad.Rotation = 90
    fillGrad.Parent = e.boxFill
    e.fillGrad = fillGrad
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(0, 0)
    fillCorner.Parent = e.boxFill
    e.fillCorner = fillCorner

    -- 8 corner segments for Corner box mode
    for i = 1, 8 do
        local seg = espBox(parent, "c" .. i, ESP_Z.box)
        local cs = Instance.new("UIStroke")
        cs.Name = "Stroke"
        cs.Thickness = 1
        cs.Color = Color3.new(0, 0, 0)
        cs.Transparency = 0.25
        cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        cs.Parent = seg
        e.corners[i] = seg
    end

    -- Health bar + dark outline + numeric HP
    e.hpBg = espBox(parent, "hpbg", ESP_Z.health)
    e.hp = espBox(parent, "hp", ESP_Z.health + 1)
    e.hpBg.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
    e.hpBg.BackgroundTransparency = 0.25
    local hpStroke = Instance.new("UIStroke")
    hpStroke.Thickness = 1
    hpStroke.Color = Color3.new(0, 0, 0)
    hpStroke.Transparency = 0.2
    hpStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    hpStroke.Parent = e.hpBg
    local bgCorner = Instance.new("UICorner"); bgCorner.CornerRadius = UDim.new(0, 2); bgCorner.Parent = e.hpBg
    local hpCorner = Instance.new("UICorner"); hpCorner.CornerRadius = UDim.new(0, 2); hpCorner.Parent = e.hp
    local hpGrad = Instance.new("UIGradient"); hpGrad.Rotation = 90; hpGrad.Parent = e.hp; e.hpGrad = hpGrad

    e.hpText = makeLabel(parent, "hptxt", ESP_Z.health + 2, Enum.Font.GothamBold, 10)
    e.hpText.AnchorPoint = Vector2.new(1, 0.5)

    -- Head dot
    e.headDot = espBox(parent, "hdot", ESP_Z.skeleton + 1)
    e.headDot.AnchorPoint = Vector2.new(0.5, 0.5)
    e.headDot.BackgroundTransparency = 0.55
    local hdCorner = Instance.new("UICorner"); hdCorner.CornerRadius = UDim.new(1, 0); hdCorner.Parent = e.headDot
    local hdStroke = Instance.new("UIStroke")
    hdStroke.Thickness = 1.25
    hdStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    hdStroke.Parent = e.headDot
    e.headStroke = hdStroke

    -- Snapline
    e.snap = espBox(parent, "snap", ESP_Z.box - 1)
    e.snap.AnchorPoint = Vector2.new(0, 0.5)

    -- Off-screen chevron arrows (2 segments)
    e.oofA = espBox(parent, "oofA", ESP_Z.box + 3)
    e.oofA.AnchorPoint = Vector2.new(0.5, 0.5)
    local oaS = Instance.new("UIStroke"); oaS.Thickness = 1; oaS.Color = Color3.new(0, 0, 0); oaS.Transparency = 0.25; oaS.Parent = e.oofA
    e.oofB = espBox(parent, "oofB", ESP_Z.box + 3)
    e.oofB.AnchorPoint = Vector2.new(0.5, 0.5)
    local obS = Instance.new("UIStroke"); obS.Thickness = 1; obS.Color = Color3.new(0, 0, 0); obS.Transparency = 0.25; obS.Parent = e.oofB

    for i = 1, MAX_BONES do
        local f = espBox(parent, "sk" .. i, ESP_Z.skeleton)
        f.AnchorPoint = Vector2.new(0, 0.5)
        e.lines[i] = f
    end
    ESP_CACHE[player] = e
    return e
end

function ESP_Z.hideOnScreen(e)
    if not e then return end
    if e.box then e.box.Visible = false end
    if e.boxOuter then e.boxOuter.Visible = false end
    if e.boxFill then e.boxFill.Visible = false end
    if e.corners then for i = 1, #e.corners do e.corners[i].Visible = false end end
    if e.roleLabel then e.roleLabel.Visible = false end
    if e.name then e.name.Visible = false end
    if e.info then e.info.Visible = false end
    if e.wicon then e.wicon.Visible = false end
    if e.hpBg then e.hpBg.Visible = false end
    if e.hp then e.hp.Visible = false end
    if e.hpText then e.hpText.Visible = false end
    if e.headDot then e.headDot.Visible = false end
    if e.snap then e.snap.Visible = false end
    if e.lines then for i = 1, #e.lines do e.lines[i].Visible = false end end
end

local function hideEsp(e)
    if not e then return end
    if not e.hidden then
        e.hidden = true
        ESP_Z.hideOnScreen(e)
    end
    if e.oofA then e.oofA.Visible = false end
    if e.oofB then e.oofB.Visible = false end
end

local function destroyEsp(player)
    VIS.cache[player] = nil
    local e = ESP_CACHE[player]
    if not e then destroyChams(player); return end
    ESP_CACHE[player] = nil
    if e.box then pcall(function() e.box:Destroy() end) end
    if e.boxOuter then pcall(function() e.boxOuter:Destroy() end) end
    if e.corners then for i = 1, #e.corners do pcall(function() e.corners[i]:Destroy() end) end end
    if e.roleLabel then pcall(function() e.roleLabel:Destroy() end) end
    if e.name then pcall(function() e.name:Destroy() end) end
    if e.info then pcall(function() e.info:Destroy() end) end
    if e.wicon then pcall(function() e.wicon:Destroy() end) end
    if e.hpBg then pcall(function() e.hpBg:Destroy() end) end
    if e.hp then pcall(function() e.hp:Destroy() end) end
    if e.hpText then pcall(function() e.hpText:Destroy() end) end
    if e.headDot then pcall(function() e.headDot:Destroy() end) end
    if e.snap then pcall(function() e.snap:Destroy() end) end
    if e.oofA then pcall(function() e.oofA:Destroy() end) end
    if e.oofB then pcall(function() e.oofB:Destroy() end) end
    if e.lines then for i = 1, #e.lines do pcall(function() e.lines[i]:Destroy() end) end end
    destroyChams(player)
end

local function smoothAlpha(dt)
    local rate = 120
    return 1 - math.exp(-rate * math.max(dt or 0.016, 0.001))
end

local SNAP_PX = 26
local CORNERS = {
    Vector3.new(-1, -1, -1), Vector3.new(-1, -1, 1),
    Vector3.new(-1,  1, -1), Vector3.new(-1,  1, 1),
    Vector3.new( 1, -1, -1), Vector3.new( 1, -1, 1),
    Vector3.new( 1,  1, -1), Vector3.new( 1,  1, 1),
}

local function rigBox(char, info, root)
    local now = os.clock()
    if not info.boxSize or now - (info.boxAt or 0) > 2 then
        local cf, size = char:GetBoundingBox()
        info.boxSize = size
        info.boxYOff = cf.Position.Y - root.Position.Y
        info.boxAt = now
    end
    local p = root.Position
    return p.X, p.Y + (info.boxYOff or 0), p.Z, info.boxSize
end

local function updateEsp(player, dt)
    local e = ESP_CACHE[player]
    if e and (not e.box or not e.box.Parent) then ESP_CACHE[player] = nil; e = nil end
    if not CFG.EspEnabled then if e then hideEsp(e) end return end
    local char, hum = getChar(player)
    if not char then if e then hideEsp(e) end return end
    local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
    if not root or not TARGET.valid(player, root, false, nil, char, hum, true, true) then if e then hideEsp(e) end return end
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local dist = myRoot and (root.Position - myRoot.Position).Magnitude or 0
    DIAG.dist = math.floor(dist)
    if CFG.EspMaxDist > 0 and dist > CFG.EspMaxDist then if e then hideEsp(e) end if CHAMS[player] then updateChams(player) end return end
    if not roleAllowed(player) then if e then hideEsp(e) end if CHAMS[player] then updateChams(player) end return end
    e = e or makeEsp(player)
    local info = rigInfo(char)
    info.bones = info.bones or (info.r15 and R15_BONES or R6_BONES)
    local cx, cy, cz, size = rigBox(char, info, root)
    local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    local anyOnScreen = false
    for i = 1, 8 do
        local c = CORNERS[i]
        local sp, onScreen = w2s(Vector3.new(cx + hx * c.X, cy + hy * c.Y, cz + hz * c.Z))
        if sp then
            if onScreen then anyOnScreen = true end
            if sp.X < minX then minX = sp.X end
            if sp.X > maxX then maxX = sp.X end
            if sp.Y < minY then minY = sp.Y end
            if sp.Y > maxY then maxY = sp.Y end
        end
    end
    local vp = viewport()
    local visible = TARGET.cachedSee(player, char)
    local fade = 0
    if CFG.EspMaxDist > 0 then
        if dist > CFG.EspMaxDist * 0.7 then fade = math.min(1, fade + 0.35) end
    else
        fade = math.min(1, fade + math.clamp((dist - 400) / 2600, 0, 0.45) + math.clamp((dist - 1200) / 4000, 0, 0.2))
    end
    local role = roleOf(player)
    local roleCol = roleColor(role)
    local boxColor = dim(CFG.EspBoxColor, fade)

    local w, h = maxX - minX, maxY - minY
    local offScreen = (minX == math.huge) or (not anyOnScreen) or (w > vp.X * 3 or h > vp.Y * 3)
    if not offScreen then
        local now = os.clock()
        local jump = e.sm.x and (math.abs(minX - e.sm.x) > SNAP_PX or math.abs(minY - e.sm.y) > SNAP_PX or math.abs(w - e.sm.w) > SNAP_PX or math.abs(h - e.sm.h) > SNAP_PX)
        if not e.sm.at or now - e.sm.at > 0.4 or jump then
            e.sm.x, e.sm.y, e.sm.w, e.sm.h = minX, minY, w, h
        else
            local k = smoothAlpha(dt)
            e.sm.x = e.sm.x + (minX - e.sm.x) * k
            e.sm.y = e.sm.y + (minY - e.sm.y) * k
            e.sm.w = e.sm.w + (w - e.sm.w) * k
            e.sm.h = e.sm.h + (h - e.sm.h) * k
        end
        e.sm.at = now
        local x, y = e.sm.x, e.sm.y
        local bw, bh = math.max(e.sm.w, 1), math.max(e.sm.h, 1)
        e.hidden = false
        setVisible(e.oofA, false)
        setVisible(e.oofB, false)

        local hpFrac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        e.hpSmooth = e.hpSmooth + (hpFrac - e.hpSmooth) * math.min(1, smoothAlpha(dt) * 1.1)
        local style = CFG.EspBoxStyle or "Corner"
        local outlineOn = CFG.EspBoxOutline ~= false

        -- Box & Fill
        if CFG.EspBox then
            if style == "Corner" then
                setVisible(e.box, CFG.EspBoxFill)
                setVisible(e.boxOuter, false)
                e.stroke.Transparency = 1
                e.boxCorner.CornerRadius = UDim.new(0, 0)
                e.fillCorner.CornerRadius = UDim.new(0, 0)
                if CFG.EspBoxFill then
                    e.box.Position = UDim2.fromOffset(x, y)
                    e.box.Size = UDim2.fromOffset(bw, bh)
                end
                local len = math.clamp(math.min(bw, bh) * 0.25, 4, 18)
                local thick = 1.5
                ESP_Z.placeSeg(e.corners[1], x, y, len, thick, boxColor, outlineOn)
                ESP_Z.placeSeg(e.corners[2], x, y, thick, len, boxColor, outlineOn)
                ESP_Z.placeSeg(e.corners[3], x + bw - len, y, len, thick, boxColor, outlineOn)
                ESP_Z.placeSeg(e.corners[4], x + bw - thick, y, thick, len, boxColor, outlineOn)
                ESP_Z.placeSeg(e.corners[5], x, y + bh - thick, len, thick, boxColor, outlineOn)
                ESP_Z.placeSeg(e.corners[6], x, y + bh - len, thick, len, boxColor, outlineOn)
                ESP_Z.placeSeg(e.corners[7], x + bw - len, y + bh - thick, len, thick, boxColor, outlineOn)
                ESP_Z.placeSeg(e.corners[8], x + bw - thick, y + bh - len, thick, len, boxColor, outlineOn)
            else
                for i = 1, 8 do setVisible(e.corners[i], false) end
                local rad = (style == "Rounded") and 4 or 0
                e.boxCorner.CornerRadius = UDim.new(0, rad)
                e.outerCorner.CornerRadius = UDim.new(0, rad)
                e.fillCorner.CornerRadius = UDim.new(0, rad)
                e.stroke.Transparency = 0
                e.box.Position = UDim2.fromOffset(x, y)
                e.box.Size = UDim2.fromOffset(bw, bh)
                setColor(e.stroke, "Color", boxColor)
                setVisible(e.box, true)
                setVisible(e.boxOuter, outlineOn)
                if outlineOn then
                    e.boxOuter.Position = UDim2.fromOffset(x, y)
                    e.boxOuter.Size = UDim2.fromOffset(bw, bh)
                end
            end
            setVisible(e.boxFill, CFG.EspBoxFill)
            if CFG.EspBoxFill then
                local fa = math.clamp(tonumber(CFG.EspBoxFillAlpha) or 0.86, 0.4, 0.96)
                setColor(e.boxFill, "BackgroundColor3", boxColor)
                if e.lastFillAlpha ~= fa then e.lastFillAlpha = fa; e.fillGrad.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, math.clamp(fa - 0.08, 0.25, 0.98)),
                    NumberSequenceKeypoint.new(1, math.clamp(fa + 0.07, 0.35, 0.99)),
                }) end
            end
        else
            setVisible(e.box, false)
            setVisible(e.boxOuter, false)
            setVisible(e.boxFill, false)
            for i = 1, 8 do setVisible(e.corners[i], false) end
        end

        -- Health bar
        local hpCol = healthColor(e.hpSmooth)
        setVisible(e.hpBg, CFG.EspHealth)
        setVisible(e.hp, CFG.EspHealth)
        if CFG.EspHealth then
            local fillH = math.max(bh * e.hpSmooth, 1)
            local topY = y + bh - fillH
            e.hpBg.Position = UDim2.fromOffset(x - 7, y)
            e.hpBg.Size = UDim2.fromOffset(3, math.max(bh, 1))
            e.hp.Position = UDim2.fromOffset(x - 7, topY)
            e.hp.Size = UDim2.fromOffset(3, fillH)
            setColor(e.hp, "BackgroundColor3", Color3.new(1, 1, 1))
            local hi, mi, lo = CFG.EspHealthHigh, CFG.EspHealthMid, CFG.EspHealthLow
            if e.hpHi ~= hi or e.hpMi ~= mi or e.hpLo ~= lo then
                e.hpHi, e.hpMi, e.hpLo = hi, mi, lo
                e.hpGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hi), ColorSequenceKeypoint.new(0.5, mi), ColorSequenceKeypoint.new(1, lo) })
            end
            if CFG.EspHealthText and hpFrac < 0.99 then
                local hpVal = tostring(math.max(0, math.floor(hum.Health + 0.5)))
                if e.hpText.Text ~= hpVal then e.hpText.Text = hpVal end
                e.hpText.Position = UDim2.fromOffset(x - 10, math.clamp(topY, y, y + bh))
                setColor(e.hpText, "TextColor3", hpCol)
                setVisible(e.hpText, true)
            else
                setVisible(e.hpText, false)
            end
        else
            setVisible(e.hpText, false)
        end

        -- Role tag above username
        if CFG.EspRoleTag then
            local rTxt = string.upper(role)
            if e.roleLabel.Text ~= rTxt then e.roleLabel.Text = rTxt end
            e.roleLabel.Position = UDim2.fromOffset(x + bw * 0.5, y - (CFG.EspName and 16 or 3))
            setColor(e.roleLabel, "TextColor3", roleCol)
            setVisible(e.roleLabel, true)
        else
            setVisible(e.roleLabel, false)
        end
        -- Name above box
        if CFG.EspName then
            if e.name.Text ~= player.Name then e.name.Text = player.Name end
            e.name.Position = UDim2.fromOffset(x + bw * 0.5, y - 3)
            setColor(e.name, "TextColor3", CFG.EspNameColor)
            setVisible(e.name, true)
        else
            setVisible(e.name, false)
        end

        -- Weapon icon cleanly above name
        local wid = char:GetAttribute("Weapon") or ""
        if e.wid ~= wid then
            e.wid = wid
            e.wiconInfo = weaponIconInfo(char)
            local icon = e.wiconInfo
            if icon then
                local iw, ih = icon.rect[3], icon.rect[4]
                e.wicon.Image = icon.sheet
                e.wicon.ImageRectOffset = Vector2.new(icon.rect[1], icon.rect[2])
                e.wicon.ImageRectSize = Vector2.new(iw, ih)
                e.wicon.Size = UDim2.fromOffset(54, 54 * (ih / math.max(iw, 1)))
            end
        end
        local icon = e.wiconInfo
        local iconOn = false
        if CFG.EspWeaponIcon and icon then
            local iconOffset = (CFG.EspName and 16 or 3) + (CFG.EspRoleTag and 14 or 0)
            e.wicon.Position = UDim2.fromOffset(x + bw * 0.5, y - iconOffset)
            e.wicon.ImageTransparency = 0.02 + fade * 0.28
            iconOn = true
        end
        setVisible(e.wicon, iconOn)

        -- Bottom metadata: [Role] Â· 42m Â· Weapon
        if CFG.EspDistance or CFG.EspRoleTag or CFG.EspWeaponText then
            local parts = {}
            if CFG.EspDistance then parts[#parts + 1] = tostring(math.floor(dist)) .. "m" end
            if CFG.EspWeaponText and wid ~= "" then
                local wn = ESP_Z.formatWeapon(wid)
                if wn then parts[#parts + 1] = wn end
            end
            if #parts > 0 then
                local txt = table.concat(parts, " | ")
                if e.info.Text ~= txt then e.info.Text = txt end
                e.info.Position = UDim2.fromOffset(x + bw * 0.5, y + bh + 3)
                setVisible(e.info, true)
            else
                setVisible(e.info, false)
            end
        else
            setVisible(e.info, false)
        end

        -- Head dot
        if CFG.EspHeadDot then
            local head = char:FindFirstChild("Head")
            local hp2 = head and w2s(head.Position)
            if hp2 then
                local dsz = math.clamp(bw * 0.16, 4, 14)
                e.headDot.Position = UDim2.fromOffset(hp2.X, hp2.Y)
                e.headDot.Size = UDim2.fromOffset(dsz, dsz)
                setColor(e.headDot, "BackgroundColor3", boxColor)
                setColor(e.headStroke, "Color", boxColor)
                setVisible(e.headDot, true)
            else
                setVisible(e.headDot, false)
            end
        else
            setVisible(e.headDot, false)
        end

        -- Snapline
        if CFG.EspSnaplines then
            local origY = vp.Y
            if CFG.EspSnapOrigin == "Center" then origY = vp.Y * 0.5
            elseif CFG.EspSnapOrigin == "Top" then origY = 0 end
            placeLine(e.snap, vp.X * 0.5, origY, x + bw * 0.5, y + bh, 1.25)
            setColor(e.snap, "BackgroundColor3", boxColor)
            setVisible(e.snap, true)
        else
            setVisible(e.snap, false)
        end

        -- Skeleton
        local skelColor = dim(CFG.EspSkellyColor, fade)
        local limitX, limitY = vp.X * 2, vp.Y * 2
        local bones = info.bones
        local joints = CFG.EspSkeleton and rigJoints(char, info) or nil
        for i = 1, MAX_BONES do
            local line = e.lines[i]
            local bone = bones[i]
            local va, vb = bone and joints and joints[bone[1]], bone and joints and joints[bone[2]]
            local pa = va and w2s(va)
            local pb = vb and w2s(vb)
            if pa and pb and pa.X > -vp.X and pa.X < limitX and pa.Y > -vp.Y and pa.Y < limitY and pb.X > -vp.X and pb.X < limitX and pb.Y > -vp.Y and pb.Y < limitY then
                placeLine(line, pa.X, pa.Y, pb.X, pb.Y, 1.5)
                setColor(line, "BackgroundColor3", skelColor)
                setVisible(line, true)
            else
                setVisible(line, false)
            end
        end
        DIAG.skelShown = #bones
    else
        ESP_Z.hideOnScreen(e)
        e.hidden = true
        local cam = currentCamera()
        if CFG.EspOOFArrows and cam then
            local rel = cam.CFrame:PointToObjectSpace(root.Position)
            local ang = math.atan2(-rel.Y, rel.X)
            local r = math.clamp(tonumber(CFG.EspOOFRadius) or 210, 80, math.min(vp.X, vp.Y) * 0.45)
            local cx2, cy2 = vp.X * 0.5 + math.cos(ang) * r, vp.Y * 0.5 + math.sin(ang) * r
            local deg = math.deg(ang)
            local backX, backY = -math.cos(ang) * 4, -math.sin(ang) * 4
            local perpX, perpY = -math.sin(ang) * 3.5, math.cos(ang) * 3.5
            e.oofA.Position = UDim2.fromOffset(cx2 + backX + perpX, cy2 + backY + perpY)
            e.oofA.Size = UDim2.fromOffset(10, 2)
            e.oofA.Rotation = deg + 35
            setColor(e.oofA, "BackgroundColor3", boxColor)
            setVisible(e.oofA, true)
            e.oofB.Position = UDim2.fromOffset(cx2 + backX - perpX, cy2 + backY - perpY)
            e.oofB.Size = UDim2.fromOffset(10, 2)
            e.oofB.Rotation = deg - 35
            setColor(e.oofB, "BackgroundColor3", boxColor)
            setVisible(e.oofB, true)
        else
            setVisible(e.oofA, false)
            setVisible(e.oofB, false)
        end
    end
    DIAG.visible = visible and 1 or 0
    updateChams(player, visible)
end
GENV.__ZEX_ESP_RENDER = updateEsp
GENV.__ZEX_ESP_HIDE = hideEsp
GENV.__ZEX_ESP_CACHE = ESP_CACHE

-- ============================================================
-- SILENT AIM (HOOKS GunFeel.castPellet)
-- ============================================================
local AIM_ACTIVE_STATES = {
    [Enum.HumanoidStateType.Running] = true, [Enum.HumanoidStateType.RunningNoPhysics] = true,
    [Enum.HumanoidStateType.Jumping] = true, [Enum.HumanoidStateType.Landed] = true,
    [Enum.HumanoidStateType.Freefall] = true,
}

local WeaponConfig = nil
pcall(function()
    WeaponConfig = require(ReplicatedStorage:WaitForChild("RobRushWeapons", 10):WaitForChild("Config", 10))
end)

-- The server drops shots whose hit point is past the weapon's range. The old
-- target picker had no range gate, so "infinite" silent aim kept locking players
-- 800-3000 studs away and every one of those shots was discarded.
local function weaponRange()
    local char = LocalPlayer.Character
    local id = char and char:GetAttribute("Weapon")
    local w = id and WeaponConfig and WeaponConfig[id]
    local r = w and tonumber(w.range)
    return (r and r > 0) and r or 650
end

-- ============================================================
-- SILENT TARGET LOCK - keybind select, marker on target
-- ============================================================
local SILENT_TARGET = nil
local SILENT_HL = nil

local function silentTargetValid(plr, origin, partOverride, pointOverride)
    if not plr or not plr.Parent or not plr.Parent:IsA("Players") then return false end
    local char, hum = getChar(plr)
    if not char then return false end
    local part, point = partOverride, pointOverride
    if not part or not point then part, point = aimSolve(char, CFG.SilentPart, cursorRef()) end
    if not part or not point then return false end
    if hum and hum.SeatPart then
        local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
        if torso and torso:IsA("BasePart") then
            part = torso
            local ping = 0.05
            pcall(function() ping = math.clamp(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() / 1000, 0.015, 0.085) end)
            point = part.Position + part.AssemblyLinearVelocity * ping
        end
        if not TARGET.canSeePoint(char, point) then
            local vp, vpp = TARGET.seeAny(char)
            if vp then part, point = vp, vpp end
        end
    elseif CFG.SilentVisible and not TARGET.canSeePoint(char, point) then
        local vp, vpp = TARGET.seeAny(char)
        if vp then part, point = vp, vpp end
    end
    local seeFn = nil
    if CFG.SilentVisible then seeFn = TARGET.canSee end
    if seeFn then
        if partOverride and pointOverride then
            if not TARGET.canSeePoint(char, pointOverride) then return false end
        else
            local vp, vpp = TARGET.seeAny(char)
            if not vp then return false end
            part, point = vp, vpp
        end
        seeFn = nil
    end
    if not TARGET.valid(plr, part, CFG.SilentTeamCheck, seeFn, char, hum) then return false end
    return true
end

-- Locks the player nearest to the mouse cursor; a second press clears it.
local function selectSilentTarget()
    local cam = currentCamera(); if not cam then return end
    local vp = cam.ViewportSize
    local cursor = UserInputService:GetMouseLocation()
    local radius = math.clamp(tonumber(CFG.SilentTargetRadius) or 260, 20, 1600) * (vp.Y / 1080)
    local seeFn = nil
    if CFG.SilentVisible then seeFn = TARGET.canSee end
    local best, bestScore
    local fallback, fallbackScore
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and not whitelisted(plr) then
            local char, hum = getChar(plr)
            local part, point
            if char then part, point = aimSolve(char, CFG.SilentPart, cursor) end
            if part and point and seeFn then
                local vp2, vpp2 = TARGET.seeAny(char)
                if vp2 then part, point = vp2, vpp2 else part, point = nil, nil end
            end
            if part and point
                and TARGET.valid(plr, part, CFG.SilentTeamCheck, nil, char, hum) then
                local sp = w2s(point)
                if sp then
                    local d = (sp - cursor).Magnitude
                    if d <= radius and (not bestScore or d < bestScore) then best, bestScore = plr, d end
                    if not fallbackScore or d < fallbackScore then fallback, fallbackScore = plr, d end
                end
            end
        end
    end
    if not best then best = fallback end
    if best and best ~= SILENT_TARGET then
        SILENT_TARGET = best
    else
        SILENT_TARGET = nil
    end
end

local SILENT_CHECK_AT = 0

-- Rainbow dot above the locked player's head. One BillboardGui: a thin ring
-- that cycles hue and a core with a rotating rainbow gradient, both pulsing.
local RAINBOW = ColorSequence.new({
    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 64, 64)),
    ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 156, 42)),
    ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 230, 66)),
    ColorSequenceKeypoint.new(0.50, Color3.fromRGB(72, 232, 110)),
    ColorSequenceKeypoint.new(0.67, Color3.fromRGB(58, 214, 255)),
    ColorSequenceKeypoint.new(0.84, Color3.fromRGB(130, 96, 255)),
    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 64, 64)),
})

local function silentHighlight()
    if SILENT_HL and SILENT_HL.Parent then return SILENT_HL end
    local parent = (gethui and gethui()) or CoreGui
    for _, sg in ipairs(parent:GetChildren()) do
        if sg:IsA("ScreenGui") and sg.Name == "ZEX_MARK" then pcall(function() sg:Destroy() end) end
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = "ZEX_MARK"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 1002
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent

    local root = Instance.new("Frame")
    root.Name = "ZEX_RETICLE"
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Size = UDim2.fromOffset(36, 36)
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Visible = false
    root.Parent = gui

    local diamond = Instance.new("Frame")
    diamond.Name = "Diamond"
    diamond.AnchorPoint = Vector2.new(0.5, 0.5)
    diamond.Position = UDim2.fromScale(0.5, 0.5)
    diamond.Size = UDim2.fromScale(0.68, 0.68)
    diamond.BackgroundTransparency = 1
    diamond.BorderSizePixel = 0
    diamond.Rotation = 45
    diamond.Parent = root
    local dStroke = Instance.new("UIStroke")
    dStroke.Thickness = 1.8
    dStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    dStroke.Color = Color3.new(1, 1, 1)
    dStroke.Parent = diamond
    local dGrad = Instance.new("UIGradient")
    dGrad.Color = RAINBOW
    dGrad.Parent = dStroke

    local ring = Instance.new("Frame")
    ring.Name = "Ring"
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.fromScale(0.5, 0.5)
    ring.Size = UDim2.fromScale(1, 1)
    ring.BackgroundTransparency = 1
    ring.BorderSizePixel = 0
    ring.Parent = root
    local rCorner = Instance.new("UICorner")
    rCorner.CornerRadius = UDim.new(1, 0)
    rCorner.Parent = ring
    local rStroke = Instance.new("UIStroke")
    rStroke.Thickness = 1.2
    rStroke.Transparency = 0.25
    rStroke.Color = Color3.new(1, 1, 1)
    rStroke.Parent = ring
    local rGrad = Instance.new("UIGradient")
    rGrad.Color = RAINBOW
    rGrad.Parent = rStroke

    local tag = Instance.new("TextLabel")
    tag.Name = "Tag"
    tag.AnchorPoint = Vector2.new(0.5, 0)
    tag.Position = UDim2.new(0.5, 0, 1, 4)
    tag.Size = UDim2.fromOffset(0, 12)
    tag.AutomaticSize = Enum.AutomaticSize.X
    tag.BackgroundTransparency = 1
    tag.Font = Enum.Font.GothamBold
    tag.TextSize = 10
    tag.Text = "LOCKED"
    tag.TextColor3 = Color3.new(1, 1, 1)
    tag.TextStrokeTransparency = 0.15
    tag.TextStrokeColor3 = Color3.new(0, 0, 0)
    tag.Parent = root

    SILENT_HL = root
    return root
end

local function hideSilentLine()
    local root = SILENT_HL
    if not root then return end
    if root.Visible then root.Visible = false end
end

local function updateSilentTargetVisual()
    if CFG.SilentUseFOV or not CFG.SilentTargetLine then hideSilentLine(); return end
    if not SILENT_TARGET then hideSilentLine(); return end
    local char = SILENT_TARGET.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum or hum.Health <= 0 then SILENT_TARGET = nil; hideSilentLine(); return end
    local aimPart = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
    if not aimPart then hideSilentLine(); return end
    local sp, onScreen = w2s(aimPart.Position)
    if not sp or not onScreen then hideSilentLine(); return end

    local root = silentHighlight()
    local px = math.clamp(tonumber(CFG.SilentDotSize) or 10, 6, 22) * 3.2
    root.Position = UDim2.fromOffset(sp.X, sp.Y)
    root.Size = UDim2.fromOffset(px, px)
    if not root.Visible then root.Visible = true end

    local now = os.clock()
    local diamond = root:FindFirstChild("Diamond")
    local ring = root:FindFirstChild("Ring")
    if diamond then
        diamond.Rotation = (now * 75) % 360
        local ds = diamond:FindFirstChildOfClass("UIStroke")
        local dg = ds and ds:FindFirstChildOfClass("UIGradient")
        if dg then dg.Rotation = (now * 140) % 360 end
    end
    if ring then
        local pulse = 0.92 + math.sin(now * 5) * 0.08
        ring.Size = UDim2.fromScale(pulse, pulse)
        local rs = ring:FindFirstChildOfClass("UIStroke")
        local rg = rs and rs:FindFirstChildOfClass("UIGradient")
        if rg then rg.Rotation = (-now * 110) % 360 end
    end

    if now - SILENT_CHECK_AT >= 0.25 then
        SILENT_CHECK_AT = now
        if not silentTargetValid(SILENT_TARGET) then SILENT_TARGET = nil; hideSilentLine(); return end
    end
end
GENV.__ZEX_SILENT_TARGET = function() return SILENT_TARGET end
GENV.__ZEX_SILENT_SELECT = selectSilentTarget
GENV.__ZEX_SILENT_VISUAL = updateSilentTargetVisual
GENV.__ZEX_WEAPON_RANGE = weaponRange
GENV.__ZEX_AIM_SOLVE = aimSolve

do
    pcall(silentHighlight)
end

local AIM_CACHE = { at = -1, mode = nil }

local function silentAimPoint(origin)
    if not CFG.SilentEnabled then return nil end
    if UserInputService:GetFocusedTextBox() then return nil end
    -- exclusive modes: FOV sweep, or the locked target only. No blend.
    local mode = CFG.SilentUseFOV and "fov" or "target"
    local now = os.clock()
    -- all pellets of one shot resolve against the same solution
    if AIM_CACHE.mode == mode and now - AIM_CACHE.at < 0.03 then
        return AIM_CACHE.point, AIM_CACHE.part, AIM_CACHE.char
    end
    AIM_CACHE.mode, AIM_CACHE.at, AIM_CACHE.point, AIM_CACHE.part, AIM_CACHE.char = mode, now, nil, nil, nil
    if not CFG.SilentUseFOV then
        if not SILENT_TARGET then return nil end
        local char, hum = getChar(SILENT_TARGET)
        local part, point
        local auto = GENV.__ZEX_AIMBOT and GENV.__ZEX_AIMBOT.auto
        local autoOn = auto and auto.armed and auto.target == SILENT_TARGET
            and auto.part and auto.part.Parent == char
        if autoOn then
            part = auto.part
            point = part.CFrame * (auto.offsetLocal or Vector3.zero)
        elseif char then
            part, point = aimSolve(char, CFG.SilentPart, cursorRef())
        end
        if not part or not point then SILENT_TARGET = nil; return nil end
        if not autoOn and CFG.SilentVisible
            and not TARGET.canSee(SILENT_TARGET, char, part) then
            local vp, vpp = TARGET.seeAny(char)
            if vp then part, point = vp, vpp end
        end
        if not silentTargetValid(SILENT_TARGET, origin, part, point) then
            SILENT_TARGET = nil
            return nil
        end
        local root = char:FindFirstChild("HumanoidRootPart")
        if hum.SeatPart then point = point + Vector3.new(0, part.Size.Y * 0.35, 0) end
        if root and CFG.SilentPredict > 0 and AIM_ACTIVE_STATES[hum:GetState()] then
            point = point + root.AssemblyLinearVelocity * CFG.SilentPredict
        end
        AIM_CACHE.point, AIM_CACHE.part, AIM_CACHE.char = point, part, char
        return point, part, char
    end
    local cam = currentCamera(); if not cam then return nil end
    local vp = cam.ViewportSize
    local centre = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local fovPx = (tonumber(CFG.SilentFOV) or 360) * (vp.Y / 1080)
    local maxDist = tonumber(CFG.SilentMaxDist) or 0
    if maxDist <= 0 then maxDist = math.huge end
    local best, bestPart, bestChar, bestScore
    local seeOn = CFG.SilentVisible
    for _, player in ipairs(Players:GetPlayers()) do
        if not whitelisted(player) then
            local char, hum = getChar(player)
            if char then
                local part, base
                if seeOn then part, base = TARGET.seeAny(char) else part, base = aimSolve(char, CFG.SilentPart, centre) end
                if part and base and (maxDist <= 0 or (base - origin).Magnitude <= maxDist)
                    and TARGET.valid(player, part, CFG.SilentTeamCheck, nil, char, hum) then
                    local point = base
                    local root = char:FindFirstChild("HumanoidRootPart")
                    if hum.SeatPart then point = point + Vector3.new(0, part.Size.Y * 0.35, 0) end
                    if root and CFG.SilentPredict > 0 and AIM_ACTIVE_STATES[hum:GetState()] then point = point + root.AssemblyLinearVelocity * CFG.SilentPredict end
                    local sp = w2s(point)
                    local score = sp and (sp - centre).Magnitude or nil
                    if score and score <= fovPx and (not bestScore or score < bestScore) then best, bestPart, bestChar, bestScore = point, part, char, score end
                end
            end
        end
    end
    if not best then return nil end
    AIM_CACHE.point, AIM_CACHE.part, AIM_CACHE.char = best, bestPart, bestChar
    return best, bestPart, bestChar
end
GENV.__ZEX_SILENT_AIM = silentAimPoint

local GunFeel
pcall(function()
    GunFeel = require(ReplicatedStorage:WaitForChild("RobRushWeapons", 10):WaitForChild("GunFeel", 10))
end)

local ORIGINAL_CAST = nil
if GunFeel then
    -- keep the real original on the module so re-execution replaces the hook
    -- instead of wrapping the previous one (stacked hooks = stutter on shoot)
    GunFeel.__ZEX_ORIG_CAST = GunFeel.__ZEX_ORIG_CAST or GunFeel.castPellet
    ORIGINAL_CAST = GunFeel.__ZEX_ORIG_CAST
end
local bulletEmit


local function baseCast(spec, pelletDir)
    local dir = pelletDir
    if CFG.NoSpread and type(spec) == "table" and typeof(spec.dir) == "Vector3" then dir = spec.dir end
    local hit, origin = ORIGINAL_CAST(spec, dir)
    if bulletEmit then bulletEmit(spec, dir, hit) end
    return hit, origin
end

local function rawCastPellet(spec, pelletDir)
    local stats = GENV.__ZEX_STATS
    if stats then stats.castCalls = stats.castCalls + 1 end
    if not CFG.SilentEnabled then return baseCast(spec, pelletDir) end
    if type(spec) ~= "table" or typeof(pelletDir) ~= "Vector3" then return baseCast(spec, pelletDir) end
    local range = spec.range
    if typeof(range) ~= "number" or range <= 0 then return baseCast(spec, pelletDir) end
    local origin = spec.origin + pelletDir * spec.start
    local aim, hitbox, targetChar = silentAimPoint(origin)
    if not aim then return baseCast(spec, pelletDir) end
    local chance = math.clamp(tonumber(CFG.SilentHitChance) or 100, 0, 100)
    if chance < 100 and math.random() * 100 > chance then return baseCast(spec, pelletDir) end
    local delta = aim - origin
    local dist = delta.Magnitude
    -- the server casts from the muzzle, so the camera origin must stay short of the cap
    if dist < 0.5 or dist > (range - 5) then return baseCast(spec, pelletDir) end
    local dir = delta.Unit * range
    local params = RaycastParams.new(); params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {}
    local myChar = LocalPlayer.Character
    if myChar then
        table.insert(ignore, myChar)
        local myCar = TARGET.seatCar(myChar)
        if myCar then table.insert(ignore, myCar) end
    end
    params.FilterDescendantsInstances = ignore
    local hit = TARGET.rayThrough(origin, dir, params)
    if hit then local person = TARGET.carPerson(hit.Instance, origin, dir, targetChar); if person then hit = person end end
    if hit and hit.Instance and targetChar and hit.Instance:IsDescendantOf(targetChar) then
        if stats then stats.rewrites = stats.rewrites + 1 end
        if bulletEmit then pcall(bulletEmit, spec, dir, hit) end
        return hit, origin
    end
    -- the hitbox is not queryable, so the rewrite ray can sail past the target
    -- into geometry behind it. only hits in front of the aim point are cover.
    local blocked = hit and ((hit.Position - origin).Magnitude < dist - 0.5)
    -- seated targets: the client ray hits the car body, but the server only counts
    -- hits on the player, so keep aiming at the character instead of the vehicle
    local seated = false
    do
        local th = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
        seated = th ~= nil and th.SeatPart ~= nil
    end
    if CFG.SilentVisible and not seated and blocked then
        if hit then if bulletEmit then pcall(bulletEmit, spec, dir, hit) end return hit, origin end
        return baseCast(spec, pelletDir)
    end
    if stats then stats.rewrites = stats.rewrites + 1; stats.lastAim = math.floor(dist) end
    local aimed = { Position = aim, Instance = hitbox, Normal = -delta.Unit, Material = Enum.Material.Plastic, Distance = dist }
    if bulletEmit then pcall(bulletEmit, spec, dir, aimed) end
    return aimed, origin
end

local function patchedCastPellet(spec, pelletDir)
    local ok, a, b = pcall(rawCastPellet, spec, pelletDir)
    if ok then return a, b end
    DIAG.castErr = tostring(a)
    local ok2, c, d = pcall(ORIGINAL_CAST, spec, pelletDir)
    if ok2 then if bulletEmit then pcall(bulletEmit, spec, pelletDir, c) end return c, d end
    DIAG.castErr2 = tostring(c)
    local origin; if type(spec) == "table" and typeof(spec.origin) == "Vector3" and typeof(pelletDir) == "Vector3" then origin = spec.origin + pelletDir * (tonumber(spec.start) or 0) end
    return nil, origin
end

local HOOK_INSTALLED = false
if GunFeel and ORIGINAL_CAST then
    local ok, err = pcall(function()
        GunFeel.castPellet = patchedCastPellet
    end)
    HOOK_INSTALLED = ok
    if not ok then warn("[Zex Hub] silent aim hook failed: " .. tostring(err)) end
end

-- ============================================================
-- NO RECOIL / NO KICK / NO SPREAD
-- ============================================================
local RECOIL_HOOKED = 0
local RECOIL_ORIG = {}
if GunFeel then
    GunFeel.__ZEX_ORIG_RECOIL = GunFeel.__ZEX_ORIG_RECOIL or {
        recoilStep = GunFeel.recoilStep,
        recoilShot = GunFeel.recoilShot,
        kickShot = GunFeel.kickShot,
    }
    RECOIL_ORIG = GunFeel.__ZEX_ORIG_RECOIL
    local originalStep = RECOIL_ORIG.recoilStep
    local originalShot = RECOIL_ORIG.recoilShot
    local originalKick = RECOIL_ORIG.kickShot
    local function install(name, fn)
        local ok = pcall(function() GunFeel[name] = fn end)
        if ok then RECOIL_HOOKED = RECOIL_HOOKED + 1 else warn("[Zex Hub] " .. name .. " hook failed") end
    end
    if type(originalStep) == "function" then install("recoilStep", function(a1, a2) if CFG.NoRecoil then return Vector2.zero end return originalStep(a1, a2) end) end
    if type(originalShot) == "function" then install("recoilShot", function(a1) if CFG.NoRecoil then return end return originalShot(a1) end) end
    if type(originalKick) == "function" then install("kickShot", function(a1) if CFG.NoRecoil or CFG.NoCameraKick then return end return originalKick(a1) end) end
end

GENV.__ZEX_HOOKS = { cast = HOOK_INSTALLED, recoil = RECOIL_HOOKED }

-- ============================================================
-- AIMBOT (MOUSE)
-- ============================================================
local AIMBOT = { target = nil, part = nil, char = nil, ticks = 0, maxStep = 320, sentX = 0, sentY = 0 }
GENV.__ZEX_AIMBOT = AIMBOT

-- ============================================================
-- RAPID FIRE
-- ============================================================
-- CombatClient reads Config[id].rr.cd on every shot. Scaling that value on
-- the equipped weapon raises the local cadence. The server keeps its own
-- config, so shots that arrive faster than it allows are dropped: the scale
-- stays moderate on purpose.
AIMBOT.rapid = { base = GENV.__ZEX_RAPID_BASE or {}, active = nil }
GENV.__ZEX_RAPID_BASE = AIMBOT.rapid.base
AIMBOT.rapidRestore = function()
    local R = AIMBOT.rapid
    for id, cd in pairs(R.base) do
        local w = WeaponConfig and WeaponConfig[id]
        if w and type(w.rr) == "table" then w.rr.cd = cd end
    end
    R.active = nil
end
AIMBOT.rapidStep = function()
    local R = AIMBOT.rapid
    if not CFG.RapidFireEnabled then
        if R.active then AIMBOT.rapidRestore() end
        return
    end
    local char = LocalPlayer.Character
    local id = char and char:GetAttribute("Weapon")
    local w = id and WeaponConfig and WeaponConfig[id]
    if not w or type(w.rr) ~= "table" or type(w.rr.cd) ~= "number" then return end
    if R.base[id] == nil then R.base[id] = w.rr.cd end
    if R.active and R.active ~= id then
        local prev = WeaponConfig[R.active]
        if prev and type(prev.rr) == "table" and R.base[R.active] then prev.rr.cd = R.base[R.active] end
    end
    R.active = id
    local scale = math.clamp(tonumber(CFG.RapidFireScale) or 0.7, 0.3, 1)
    local target = math.max(R.base[id] * scale, 0.05)
    if math.abs(w.rr.cd - target) > 0.0001 then w.rr.cd = target end
end

local function aimbotPick()
    local cam = currentCamera(); if not cam then return nil end
    local vp = cam.ViewportSize; local centre = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local fov = math.clamp(tonumber(CFG.AimBotFOV) or 350, 0, 350) * (vp.Y / 1080)
    local predict = tonumber(CFG.AimBotPredict) or 0
    local maxDist = tonumber(CFG.AimBotMaxDist) or 0
    local camPos = cam.CFrame.Position
    local inCone = 0
    local best, bestPart, bestChar, bestScore, bestScreen
    for _, player in ipairs(Players:GetPlayers()) do
        local char, hum = getChar(player)
        if char then
            local part, base = aimSolve(char, CFG.AimBotPart, centre)
            if part and base and (maxDist <= 0 or (base - camPos).Magnitude <= maxDist) and TARGET.valid(player, part, CFG.AimBotTeam, nil, char, hum) then
                local point = base
                if predict > 0 then point = point + part.AssemblyLinearVelocity * predict end
                local sp, onScreen = cam:WorldToViewportPoint(point)
                if onScreen and sp.Z > 0 then
                    local screen = Vector2.new(sp.X, sp.Y)
                    local score = (screen - centre).Magnitude
                    if score <= fov then
                        inCone = inCone + 1
                        if not bestScore or score < bestScore then
                            if not CFG.AimBotVisible or TARGET.cachedSee(player, char) then
                                best, bestPart, bestChar, bestScore, bestScreen = point, part, char, score, screen
                            end
                        end
                    end
                end
            end
        end
    end
    AIMBOT.inCone = inCone
    if not best then return nil end
    return best, bestPart, bestChar, bestScreen
end

local function aimbotStep(dt)
    AIMBOT.ticks = (AIMBOT.ticks or 0) + 1
    if not CFG.AimBotEnabled then
        AIMBOT.target, AIMBOT.part, AIMBOT.char = nil, nil, nil
        local st = GENV.__ZEX_AIM_KEY; if st then st.toggled = false end
        DIAG.aim = 1; return
    end
    if not aimbotKeyDown() then AIMBOT.target, AIMBOT.part, AIMBOT.char = nil, nil, nil; DIAG.aim = 2; return end
    DIAG.aimAt = os.clock(); DIAG.aimHits = (DIAG.aimHits or 0) + 1
    if UserInputService:GetFocusedTextBox() then DIAG.aim = 3; return end
    if CFG.AimBotMenuPause and Library and Library.Open then DIAG.aim = 4; return end
    local point, part, char, screen = aimbotPick()
    AIMBOT.target, AIMBOT.part, AIMBOT.char = point, part, char
    if not point then DIAG.aim = (AIMBOT.inCone or 0) > 0 and 8 or 6; return end
    local cam = currentCamera(); if not cam then DIAG.aim = 5; return end
    if (point - cam.CFrame.Position).Magnitude < 0.5 then DIAG.aim = 7; return end
    local vp = cam.ViewportSize; local dx, dy = screen.X - vp.X * 0.5, screen.Y - vp.Y * 0.5
    if math.abs(dx) < 0.5 and math.abs(dy) < 0.5 then DIAG.aim = 0; return end
    local smooth = math.clamp(tonumber(CFG.AimBotSmooth) or 50, 1, 100)
    local stepX, stepY
    if smooth >= 100 then stepX, stepY = dx, dy
    else local rate = 2 + (smooth / 100) ^ 2 * 70; local k = 1 - math.exp(-rate * math.clamp(dt, 0, 0.1)); stepX, stepY = dx * k, dy * k end
    local maxStep = math.clamp(tonumber(CFG.AimBotStrength) or AIMBOT.maxStep, 40, 900)
    local mag = math.sqrt(stepX * stepX + stepY * stepY)
    if mag > maxStep then local scale = maxStep / mag; stepX, stepY = stepX * scale, stepY * scale end
    local move = mousemoverel
    if type(move) ~= "function" then DIAG.aim = 9; return end
    DIAG.aim = 0; AIMBOT.sentX, AIMBOT.sentY = stepX, stepY; pcall(move, stepX, stepY)
end

-- ============================================================
-- TRIGGERBOT
-- ============================================================
local TRIG = { player = nil, char = nil, since = 0, nextClick = 0, ticks = 0, sprintUntil = 0 }
GENV.__ZEX_TRIGGER = TRIG

local function triggerPick()
    local cam = currentCamera(); if not cam then return nil end
    local vp = cam.ViewportSize; local centre = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local radius = 28
    if CFG.TrigUseFov then radius = math.max(math.clamp(tonumber(CFG.AimBotFOV) or 350, 0, 350) * (vp.Y / 1080), 8) end
    local best, bestPlayer, bestChar, bestScore
    for _, player in ipairs(Players:GetPlayers()) do
        local char, hum = getChar(player)
        if char then
            local part, point = aimSolve(char, CFG.TrigPart, centre)
            if part and point and TARGET.valid(player, part, CFG.TrigTeam, nil, char, hum) then
                local sp, onScreen = cam:WorldToViewportPoint(point)
                if onScreen and sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - centre).Magnitude
                    if d <= radius and (not bestScore or d < bestScore) then best, bestPlayer, bestChar, bestScore = part, player, char, d end
                end
            end
        end
    end
    if best and CFG.TrigWall and not TARGET.canSee(bestPlayer, bestChar, best) then return nil end
    return best, bestPlayer, bestChar, bestScore
end

local function triggerStep()
    TRIG.ticks = TRIG.ticks + 1
    if not CFG.TrigEnabled then TRIG.player, TRIG.char = nil, nil; DIAG.trig = 1; return end
    if AIMBOT.auto and AIMBOT.auto.armed then DIAG.trig = 9; return end
    if UserInputService:GetFocusedTextBox() then TRIG.player = nil; DIAG.trig = 2; return end
    if Library and Library.Open then TRIG.player = nil; DIAG.trig = 3; return end
    if type(isrbxactive) == "function" then local ok, active = pcall(isrbxactive); if ok and not active then TRIG.player = nil; DIAG.trig = 4; return end end
    local part, player, char, score = triggerPick()
    local now = os.clock()
    if not part then TRIG.player, TRIG.char = nil, nil; DIAG.trig = 5; return end
    if TRIG.player ~= player then TRIG.player, TRIG.char = player, char; TRIG.since = now end
    local reaction = math.clamp(tonumber(CFG.TrigReaction) or 0.08, 0, 0.5)
    if now - TRIG.since < reaction then DIAG.trig = 6; return end
    if now < TRIG.nextClick then DIAG.trig = 7; return end
    local click = mouse1click
    if type(click) ~= "function" then DIAG.trig = 8; return end
    local myChar = LocalPlayer.Character
    if myChar then if myChar:GetAttribute("RRSprint") == true then TRIG.sprintUntil = now + 0.25; DIAG.trigSprint = (DIAG.trigSprint or 0) + 1 end; if now < (TRIG.sprintUntil or 0) then myChar:SetAttribute("RRSprint", false) end end
    TRIG.nextClick = now + math.clamp(tonumber(CFG.TrigDelay) or 0.12, 0.03, 1)
    DIAG.trig = 0; DIAG.trigDist = score and math.floor(score) or 0; pcall(click)
end

-- ============================================================
-- AUTO SHOOT - fires any visible player in weapon range
-- ============================================================
AIMBOT.auto = {
    nextAt = 0, wasDown = false, toggled = false, armed = false, active = false,
    shots = 0, sprintUntil = 0, pickAt = 0, target = nil, announced = false,
    held = false, clickOnly = false, pressAt = 0, castSeen = 0, castAtPress = 0,
    weaponId = nil, reloadUntil = 0,
}

-- Nearest visible player, no screen-space gate: front, back or side. Downed
-- and seated players get a heavy score penalty so a standing target on foot
-- always wins; with Ignore Downed on, TARGET.valid drops downed entirely.
AIMBOT.autoPick = function(origin, maxDist)
    local best, bestPart, bestPoint, bestScore
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and not whitelisted(plr) then
            local char, hum = getChar(plr)
            if char and hum and hum.Health > 0 then
                local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("RRHitHead") or char:FindFirstChild("Head")
                if root and (root.Position - origin).Magnitude <= maxDist + 8 then
                    local part, point = TARGET.seeAny(char)
                    if part and point then
                        local d = (point - origin).Magnitude
                        local score = d + TARGET.penalty(char)
                        if d <= maxDist and TARGET.valid(plr, part, CFG.SilentTeamCheck, nil, char, hum)
                            and (not bestScore or score < bestScore) then
                            best, bestPart, bestPoint, bestScore = plr, part, point, score
                        end
                    end
                end
            end
        end
    end
    return best, bestPart, bestPoint
end

AIMBOT.autoRelease = function()
    local S = AIMBOT.auto
    if not S.held then return end
    S.held = false
    if type(mouse1release) == "function" then pcall(mouse1release) end
end

AIMBOT.autoStep = function(dt)
    local S = AIMBOT.auto
    local now = os.clock()
    local stats = GENV.__ZEX_STATS
    local casts = stats and stats.castCalls or 0
    if casts > (S.castSeen or 0) then
        S.shots = (S.shots or 0) + (casts - (S.castSeen or 0))
        DIAG.autoShots = S.shots
    end
    S.castSeen = casts

    local down = keyHeldValue(liveKey(CFG.AutoShootKey, "AutoShootKey"))
    local wasDown = S.wasDown
    S.wasDown = down
    local blocked = UserInputService:GetFocusedTextBox() ~= nil
    if CFG.AutoShootKeyHold then
        S.toggled = false
    elseif down and not wasDown and not blocked then
        S.toggled = not S.toggled
    end
    local armedInput = CFG.AutoShootKeyHold and down or S.toggled
    local nowOn = (CFG.AutoShootEnabled and armedInput) and true or false
    if nowOn ~= (S.announced or false) then
        S.announced = nowOn
        if Library and Library.Notify then
            pcall(function()
                Library:Notify({
                    Title = "Auto Shoot",
                    Description = nowOn and "ON - firing at visible targets" or "OFF",
                    Type = nowOn and "Success" or "Warning",
                    Time = 2,
                })
            end)
        end
    end
    S.armed, S.active = false, false
    if not CFG.AutoShootEnabled then AIMBOT.autoRelease(); S.target = nil; S.clickOnly = false; DIAG.auto = 1; return end
    if not armedInput then AIMBOT.autoRelease(); S.target = nil; DIAG.auto = 2; return end
    if Library and Library.Open then AIMBOT.autoRelease(); DIAG.auto = 15; return end
    if blocked then AIMBOT.autoRelease(); DIAG.auto = 16; return end
    if not CFG.SilentEnabled or CFG.SilentUseFOV then AIMBOT.autoRelease(); S.target = nil; DIAG.auto = 3; return end
    local cam = currentCamera(); if not cam then AIMBOT.autoRelease(); DIAG.auto = 7; return end
    local origin = cam.CFrame.Position
    local maxDist = tonumber(CFG.AutoShootMaxDist) or 0
    local range = weaponRange()
    if maxDist <= 0 or maxDist > range then maxDist = range end

    local myChar = LocalPlayer.Character
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not myChar or not myHum or myHum.Health <= 0 then AIMBOT.autoRelease(); S.target = nil; DIAG.auto = 17; return end

    local weaponId = myChar:GetAttribute("Weapon")
    if weaponId ~= S.weaponId then
        AIMBOT.autoRelease()
        S.weaponId = weaponId
        S.clickOnly = false
        S.nextAt = 0
        S.reloadUntil = 0
    end
    local w = weaponId and WeaponConfig and WeaponConfig[weaponId]
    if not w then AIMBOT.autoRelease(); S.target = nil; DIAG.auto = 18; return end
    local autoWeapon = (w.rr and w.rr.auto == true) or w.mode == "auto"

    local target = S.target
    local char, hum, part, point
    local myRoot = myChar:FindFirstChild("HumanoidRootPart")
    local myPos = myRoot and myRoot.Position or origin
    if target then
        char, hum = getChar(target)
        if char and hum and hum.Health > 0 then
            if S.part and S.part.Parent == char then
                part = S.part
                point = part.CFrame * (S.offsetLocal or Vector3.zero)
                if not TARGET.canSeePoint(char, point) then
                    part, point = TARGET.seeAny(char)
                end
            else
                part, point = TARGET.seeAny(char)
            end
            if not part or not point or (point - origin).Magnitude > maxDist
                or not TARGET.valid(target, part, CFG.SilentTeamCheck, nil, char, hum) then
                char, hum = nil, nil
            end
        else
            char, hum = nil, nil
        end
        if not char then S.target = nil; target = nil end
    end

    -- Standing lock used to ignore closer players. Re-scan from my position and
    -- hand the lock to a better target instead of waiting for the current one to
    -- die or break line of sight. Scores include the seated/downed penalty, so a
    -- player on foot always takes the lock from someone sitting in a car.
    if target and now >= (S.nearAt or 0) then
        S.nearAt = now + 0.15
        local np, npart, npoint = AIMBOT.autoPick(myPos, maxDist)
        if np and np ~= target and npart and npoint then
            local nchar = getChar(np)
            local curD = (point - myPos).Magnitude
            local newD = (npoint - myPos).Magnitude
            local curScore = curD + TARGET.penalty(char)
            local newScore = newD + TARGET.penalty(nchar)
            -- 15% closer, never less than 2 studs: avoids flapping between two
            -- targets that sit at almost the same distance.
            local margin = math.max(2, curD * 0.15)
            if newScore < curScore - margin then
                target, part, point = np, npart, npoint
                S.target = target
                char, hum = getChar(target)
                S.part, S.offsetLocal = part, part.CFrame:PointToObjectSpace(point)
                DIAG.autoSwap = (DIAG.autoSwap or 0) + 1
            end
        end
    end

    if not target then
        if now < (S.pickAt or 0) then AIMBOT.autoRelease(); DIAG.auto = 4; return end
        S.pickAt = now + 0.05
        local picked, ppart, ppoint = AIMBOT.autoPick(myPos, maxDist)
        if not picked then AIMBOT.autoRelease(); DIAG.auto = 4; return end
        target, part, point = picked, ppart, ppoint
        S.target = target
        char, hum = getChar(target)
        if not char or not hum or not part or not point then S.target = nil; AIMBOT.autoRelease(); DIAG.auto = 6; return end
    end
    S.part, S.offsetLocal = part, part.CFrame:PointToObjectSpace(point)

    SILENT_TARGET = target
    S.armed = true
    DIAG.autoTarget = target.Name
    if myChar:GetAttribute("RRSprint") == true then S.sprintUntil = now + 0.25; myChar:SetAttribute("RRSprint", false) end
    if now < (S.sprintUntil or 0) then
        myChar:SetAttribute("RRSprint", false)
        if myChar:GetAttribute("RRShotInput") ~= true then myChar:SetAttribute("RRShotInput", true) end
    end

    if autoWeapon and not S.clickOnly then
        if not S.held then
            if now < S.reloadUntil then DIAG.auto = 19; return end
            if type(mouse1press) ~= "function" then S.clickOnly = true else
                pcall(mouse1press)
                S.held = true
                S.pressAt = now
                S.castAtPress = casts
                DIAG.auto = 0
                S.active = true
                return
            end
        end
        if S.held then
            -- the press did nothing (blocked input or empty mag): fall back to clicks
            if now - S.pressAt > 0.3 and casts <= (S.castAtPress or 0) then
                AIMBOT.autoRelease()
                S.clickOnly = true
                DIAG.auto = 20
            else
                DIAG.auto = 0
                S.active = true
                return
            end
        end
    end

    if now < S.nextAt then AIMBOT.autoRelease(); DIAG.auto = 11; return end
    local click = mouse1click
    if type(click) ~= "function" then AIMBOT.autoRelease(); DIAG.auto = 13; return end
    local manual = tonumber(CFG.AutoShootDelay) or 0
    local cd = tonumber(w.rr and w.rr.cd) or (tonumber(w.rpm) and 60 / w.rpm) or 0.1
    local delay
    if manual > 0 then
        delay = math.clamp(manual, 0.03, 2)
    else
        delay = math.clamp(cd + 0.03, 0.05, 2)
    end
    S.nextAt = now + delay
    S.active = true
    DIAG.auto = 0
    pcall(click)
end

-- fire() drops every shot while RRSprint is true, and Animate re-stamps that
-- attribute at the end of the frame. Clear it from a later render priority and
-- keep RRShotInput set so Animate keeps the sprint cooldown alive.
AIMBOT.autoSprintFix = function()
    local S = AIMBOT.auto
    if not S or not S.armed then return end
    local ch = LocalPlayer.Character
    if not ch then return end
    if ch:GetAttribute("RRSprint") == true then
        ch:SetAttribute("RRSprint", false)
        S.sprintUntil = os.clock() + 0.25
        DIAG.autoSprint = (DIAG.autoSprint or 0) + 1
    end
    if ch:GetAttribute("RRShotInput") ~= true then ch:SetAttribute("RRShotInput", true) end
end
pcall(function()
    RunService:UnbindFromRenderStep("ZEX_SPRINT_FIX")
    RunService:BindToRenderStep("ZEX_SPRINT_FIX", Enum.RenderPriority.Character.Value + 6, AIMBOT.autoSprintFix)
end)
if GENV.__ZEX_SPRINT_HB then pcall(function() GENV.__ZEX_SPRINT_HB:Disconnect() end) end
GENV.__ZEX_SPRINT_HB = RunService.Heartbeat:Connect(AIMBOT.autoSprintFix)

-- ============================================================
-- FLY
-- ============================================================
local FLY = { on = false, body = nil, root = nil }
FLY.stop = function() FLY.on = false; if FLY.body then pcall(function() FLY.body:Destroy() end) end; FLY.body, FLY.root = nil, nil end
FLY.start = function()
    local char = LocalPlayer.Character; local root = char and char:FindFirstChild("HumanoidRootPart"); local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then return false end; FLY.stop()
    local bv = Instance.new("BodyVelocity"); bv.Name = "ZEX_FLY"; bv.MaxForce = Vector3.new(1e5, 1e5, 1e5); bv.P = 3000; bv.Velocity = Vector3.zero; bv.Parent = root
    FLY.body, FLY.root, FLY.on = bv, root, true; return true
end
FLY.set = function(on)
    if on then if FLY.start() then Library:Notify({Title = "Fly Â· RISKY", Description = "W A S D Â· Space up Â· Left Ctrl down Â· can raise RRACStrikes", Time = 6}); return true else Library:Notify({Title = "Fly Â· RISKY", Description = "No living character. Respawn first.", Time = 4}); return false end end
    FLY.stop(); return false
end
FLY.step = function()
    if not FLY.on then return end
    local root = FLY.root; local char = LocalPlayer.Character
    if not root or not root.Parent or (char and root.Parent ~= char) then FLY.stop(); return end
    local cam = currentCamera(); local look = cam and cam.CFrame.LookVector or Vector3.new(0,0,-1); local right = cam and cam.CFrame.RightVector or Vector3.new(1,0,0)
    local flat = Vector3.new(look.X, 0, look.Z); local flatR = Vector3.new(right.X, 0, right.Z)
    flat = flat.Magnitude > 1e-3 and flat.Unit or Vector3.new(0,0,-1); flatR = flatR.Magnitude > 1e-3 and flatR.Unit or Vector3.new(1,0,0)
    local move = Vector3.zero
    if KEY_DOWN[Enum.KeyCode.W] then move = move + flat end; if KEY_DOWN[Enum.KeyCode.S] then move = move - flat end
    if KEY_DOWN[Enum.KeyCode.D] then move = move + flatR end; if KEY_DOWN[Enum.KeyCode.A] then move = move - flatR end
    if KEY_DOWN[Enum.KeyCode.Space] then move = move + Vector3.new(0,1,0) end; if KEY_DOWN[Enum.KeyCode.LeftControl] then move = move - Vector3.new(0,1,0) end
    if move.Magnitude > 0.01 then move = move.Unit end
    FLY.body.Velocity = move * (tonumber(CFG.FlySpeed) or 45)
end
GENV.__ZEX_FLY = FLY

-- ============================================================
-- SPINBOT
-- ============================================================
local SPIN = { char = nil, hum = nil, angle = 0 }
local function spinRelease()
    if SPIN.hum then pcall(function() SPIN.hum.AutoRotate = true end) end
    SPIN.hum = nil; SPIN.char = nil; SPIN.angle = 0
end
local function spinStep(dt)
    if not CFG.SpinEnabled then spinRelease(); return end
    local char = LocalPlayer.Character; local hum = char and char:FindFirstChildOfClass("Humanoid"); local root = char and char:FindFirstChild("HumanoidRootPart")
    if not char or not hum or not root or hum.Health <= 0 then spinRelease(); return end
    if SPIN.char ~= char then spinRelease(); SPIN.char, SPIN.hum = char, hum; pcall(function() SPIN.hum.AutoRotate = false end) end
    SPIN.angle = (SPIN.angle + (tonumber(CFG.SpinSpeed) or 720) * (dt or 0.016)) % 360
    root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(SPIN.angle), 0)
end

-- ============================================================
-- FOV RINGS (GUI-BASED)
-- ============================================================
local FOV_STYLE = setmetatable({}, { __mode = "k" })
local FOV_CIRCLE, AIM_CIRCLE
local RING_LAST = setmetatable({}, { __mode = "k" })
local OVERLAY_GUI = nil

-- Rings live in their own ScreenGui so the ESP toggle can disable ZEX_ESP
-- without taking the FOV circle down with it.
local function overlayGui()
    if OVERLAY_GUI and OVERLAY_GUI.Parent then return OVERLAY_GUI end
    local parent = (gethui and gethui()) or CoreGui
    for _, sg in ipairs(parent:GetChildren()) do
        if sg:IsA("ScreenGui") and sg.Name == "ZEX_OVERLAY" then pcall(function() sg:Destroy() end) end
    end
    OVERLAY_GUI = Instance.new("ScreenGui")
    OVERLAY_GUI.Name = "ZEX_OVERLAY"
    OVERLAY_GUI.ResetOnSpawn = false
    OVERLAY_GUI.IgnoreGuiInset = true
    OVERLAY_GUI.DisplayOrder = 1001
    OVERLAY_GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    OVERLAY_GUI.Parent = parent
    return OVERLAY_GUI
end

local function fovGradient(parent, c1, c2, rotation)
    local g = Instance.new("UIGradient"); g.Color = ColorSequence.new(c1, c2); g.Rotation = rotation or 0; g.Parent = parent; return g
end

local function buildRing(name)
    local root = Instance.new("Frame"); root.Name = name; root.AnchorPoint = Vector2.new(0.5, 0.5); root.BackgroundTransparency = 1; root.BorderSizePixel = 0; root.ClipsDescendants = false; root.Visible = false; root.ZIndex = 1; root.Parent = overlayGui()
    local fill = Instance.new("Frame"); fill.Name = "fill"; fill.AnchorPoint = Vector2.new(0.5, 0.5); fill.Position = UDim2.fromScale(0.5, 0.5); fill.BackgroundColor3 = Color3.new(1,1,1); fill.BorderSizePixel = 0; fill.Visible = false; fill.Parent = root; local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0.5, 0); fc.Parent = fill; local fg = fovGradient(fill, CFG.FovFillColor1, CFG.FovFillColor2, 0)
    local line = Instance.new("Frame"); line.Name = "line"; line.AnchorPoint = Vector2.new(0.5, 0.5); line.Position = UDim2.fromScale(0.5, 0.5); line.BackgroundTransparency = 1; line.BorderSizePixel = 0; line.Parent = root; local lc = Instance.new("UICorner"); lc.CornerRadius = UDim.new(0.5, 0); lc.Parent = line; local stroke = Instance.new("UIStroke"); stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Thickness = 1; stroke.Color = CFG.FovColor1; stroke.Parent = line; local grad = fovGradient(stroke, CFG.FovColor1, CFG.FovColor2, 0)
    local outline = Instance.new("Frame"); outline.Name = "outline"; outline.AnchorPoint = Vector2.new(0.5, 0.5); outline.Position = UDim2.fromScale(0.5, 0.5); outline.BackgroundTransparency = 1; outline.BorderSizePixel = 0; outline.Visible = false; outline.Parent = root; local oc = Instance.new("UICorner"); oc.CornerRadius = UDim.new(0.5, 0); oc.Parent = outline; local os = Instance.new("UIStroke"); os.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; os.Thickness = 1; os.Color = CFG.FovOutlineColor; os.Parent = outline; local og = fovGradient(os, CFG.FovOutlineColor, Color3.new(0,0,0), 0)
    FOV_STYLE[name] = { root=root, fill=fill, fillCorner=fc, fillGrad=fg, line=line, lineCorner=lc, stroke=stroke, grad=grad, outline=outline, outlineCorner=oc, outlineStroke=os, outlineGrad=og, last={} }
    return root
end

local function placeRing(ring, radius, visible)
    local vp = viewport(); local last = RING_LAST[ring]
    if last and last.r == radius and last.v == visible and last.w == vp.X and last.h == vp.Y then return end
    RING_LAST[ring] = { r=radius, v=visible, w=vp.X, h=vp.Y }
    ring.Position = UDim2.fromOffset(vp.X * 0.5, vp.Y * 0.5); ring.Size = UDim2.fromOffset(radius * 2, radius * 2); ring.Visible = visible
end

local function fovStyle(entry, diameter, spin)
    local last = entry.last
    local method = CFG.FovMethod == "Square" and "Square" or "Circle"
    if last.method ~= method then last.method = method; local corner = method == "Circle" and UDim.new(0.5, 0) or UDim.new(0, 0); entry.lineCorner.CornerRadius = corner; entry.fillCorner.CornerRadius = corner; entry.outlineCorner.CornerRadius = corner end
    local base = tonumber(CFG.FovBaseRotation) or 0
    if last.base ~= base then last.base = base; entry.root.Rotation = base end
    local thickness = math.clamp(tonumber(CFG.FovThickness) or 2, 1, 10)
    if last.thickness ~= thickness then last.thickness = thickness; entry.stroke.Thickness = thickness end
    local fillOn = CFG.FovFill and true or false
    if last.fillOn ~= fillOn then last.fillOn = fillOn; entry.fill.Visible = fillOn end
    local outlineOn = CFG.FovOutline and true or false
    if last.outlineOn ~= outlineOn then last.outlineOn = outlineOn; entry.outline.Visible = outlineOn end
    local outlineThickness = math.clamp(tonumber(CFG.FovOutlineThickness) or 1, 1, 8)
    if last.outlineThickness ~= outlineThickness then last.outlineThickness = outlineThickness; entry.outlineStroke.Thickness = outlineThickness end
    local pad = thickness + outlineThickness * 2
    local outlineDiameter = diameter + pad
    if last.d ~= diameter or last.pad ~= pad then last.d, last.pad = diameter, pad; entry.line.Size = UDim2.fromOffset(diameter, diameter); entry.fill.Size = UDim2.fromOffset(diameter, diameter); entry.outline.Size = UDim2.fromOffset(outlineDiameter, outlineDiameter) end
    entry.outline.Position = UDim2.fromScale(0.5, 0.5); entry.fill.Position = UDim2.fromScale(0.5, 0.5); entry.line.Position = UDim2.fromScale(0.5, 0.5)
    if last.c1 ~= CFG.FovColor1 or last.c2 ~= CFG.FovColor2 then last.c1, last.c2 = CFG.FovColor1, CFG.FovColor2; entry.grad.Color = ColorSequence.new(CFG.FovColor1, CFG.FovColor2); entry.stroke.Color = CFG.FovColor1 end
    local ringRot = (base + (spin or 0)) % 360
    if last.ringRot ~= ringRot then last.ringRot = ringRot; entry.grad.Rotation = ringRot end
    if fillOn then local alpha = math.clamp(tonumber(CFG.FovFillTransparency) or 0.86, 0, 1); if last.fillAlpha ~= alpha then last.fillAlpha = alpha; entry.fill.BackgroundTransparency = alpha end; if last.fc1 ~= CFG.FovFillColor1 or last.fc2 ~= CFG.FovFillColor2 then last.fc1, last.fc2 = CFG.FovFillColor1, CFG.FovFillColor2; entry.fillGrad.Color = ColorSequence.new(CFG.FovFillColor1, CFG.FovFillColor2) end; local fillRot = (tonumber(CFG.FovFillRotate) or 0) % 360; if last.fillRot ~= fillRot then last.fillRot = fillRot; entry.fillGrad.Rotation = fillRot end end
    if outlineOn then local dark = CFG.FovOutlineColor:Lerp(Color3.new(0,0,0), 0.55); if last.oc ~= CFG.FovOutlineColor then last.oc = CFG.FovOutlineColor; entry.outlineStroke.Color = CFG.FovOutlineColor; entry.outlineGrad.Color = ColorSequence.new(CFG.FovOutlineColor, dark) end; local outlineRot = (tonumber(CFG.FovOutlineRotation) or 0) % 360; if last.outlineRot ~= outlineRot then last.outlineRot = outlineRot; entry.outlineGrad.Rotation = outlineRot end end
end

local function updateFovCircle()
    local vp = viewport(); local spin = 0; if CFG.FovSpin then spin = (os.clock() * (tonumber(CFG.FovSpinSpeed) or 45)) % 360 end
    if not FOV_CIRCLE then FOV_CIRCLE = buildRing("fov") end
    local silentRadius = math.min((tonumber(CFG.SilentFOV) or 360) * (vp.Y / 1080), vp.X * 0.5)
    local silentOn = CFG.FovEnabled and CFG.SilentEnabled and CFG.SilentCircle and (tonumber(CFG.SilentFOV) or 360) > 0
    placeRing(FOV_CIRCLE, silentRadius, silentOn)
    if silentOn and FOV_STYLE.fov then fovStyle(FOV_STYLE.fov, silentRadius * 2, spin) end
    if not AIM_CIRCLE then AIM_CIRCLE = buildRing("aimfov") end
    local aimRadius = math.min(math.clamp(tonumber(CFG.AimBotFOV) or 350, 0, 350) * (vp.Y / 1080), vp.X)
    local aimOn = CFG.FovEnabled and CFG.AimBotEnabled and CFG.AimBotCircle
    placeRing(AIM_CIRCLE, aimRadius, aimOn)
    if aimOn and FOV_STYLE.aimfov then fovStyle(FOV_STYLE.aimfov, aimRadius * 2, spin) end
end

-- ============================================================
-- HIT FEEDBACK
-- ============================================================
local HIT = { at = 0, player = nil, char = nil, part = nil, marker = nil, overlay = nil, overlayGrad = nil, lastC1 = nil, lastC2 = nil }
GENV.__ZEX_HIT = HIT

function HIT.note(hit)
    -- hit is a RaycastResult from GunFeel.castPellet, not a plain table:
    -- the old type() gate threw every local hit away.
    local inst = hit and hit.Instance
    DIAG.hitCast = (DIAG.hitCast or 0) + 1
    if typeof(inst) ~= "Instance" then return end
    local char = inst:FindFirstAncestorOfClass("Model")
    local plr = char and Players:GetPlayerFromCharacter(char)
    if not plr or plr == LocalPlayer then return end
    -- The client cast can hit a hitbox through cover; only keep the hit when
    -- there is a clear line from our head to the impact point.
    local myChar = LocalPlayer.Character
    local eye = myChar and (myChar:FindFirstChild("RRHitHead") or myChar:FindFirstChild("Head") or myChar:FindFirstChild("HumanoidRootPart"))
    local point = typeof(hit.Position) == "Vector3" and hit.Position or inst.Position
    if eye then
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignore = { myChar, char }
        -- drive-by: the car we sit in would otherwise block the check at once
        local hum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        local seat = hum and hum.SeatPart
        local car = seat and seat:FindFirstAncestorOfClass("Model")
        if car then ignore[#ignore + 1] = car end
        params.FilterDescendantsInstances = ignore
        params.IgnoreWater = true
        local res = workspace:Raycast(eye.Position, point - eye.Position, params)
        if res and (res.Position - eye.Position).Magnitude < (point - eye.Position).Magnitude - 0.4 then
            DIAG.hitLos = (DIAG.hitLos or 0) + 1
            return
        end
    end
    HIT.trigger(plr, char, inst.Name, false)
end

function HIT.trigger(plr, char, partName, fromServer)
    local now = os.clock()
    HIT.at = now
    HIT.player, HIT.char, HIT.part = plr, char, partName
    if CFG.HitSound then
        -- server confirmation arrives one RTT after the local cast; if the
        -- local path already played this shot, do not stack a second sound
        local dupe = fromServer and HIT.localPlayer == plr and now - (HIT.localAt or 0) < 0.35
        if not dupe and now - (HIT.lastSoundAt or 0) > 0.05 then
            HIT.lastSoundAt = now
            HIT.pendingSound = true
        end
    end
    if not fromServer then HIT.localPlayer, HIT.localAt = plr, now end
end

function HIT.confirm(plr, char, kind)
    if not plr or plr == LocalPlayer or not char then return end
    local partName = kind == "head" and "Head" or kind == "body" and "Body" or tostring(kind or "Hit")
    HIT.trigger(plr, char, partName, true)
end

-- Server-confirmed hits. Signature from CombatClient:
-- Combat("hit", victim, dmg, pos, kind, shooter, dmg, headshot, killed)
task.spawn(function()
    local rs = game:GetService("ReplicatedStorage")
    local combat
    for _ = 1, 30 do
        local weapons = rs:FindFirstChild("RobRushWeapons")
        combat = weapons and weapons:FindFirstChild("Combat")
        if combat then break end
        task.wait(2)
    end
    if not combat then DIAG.hitRemote = "missing"; return end
    DIAG.hitRemote = "ok"
    local prev = GENV.__ZEX_HIT_CONN
    if prev then pcall(function() prev:Disconnect() end) end
    GENV.__ZEX_HIT_CONN = combat.OnClientEvent:Connect(function(action, victim, _, pos, kind, shooter)
        if action ~= "hit" then return end
        DIAG.hitPackets = (DIAG.hitPackets or 0) + 1
        local me = LocalPlayer
        if shooter ~= me and shooter ~= me.Character then return end
        local plr, char
        if typeof(victim) == "Instance" then
            if victim:IsA("Player") then
                plr, char = victim, victim.Character
            else
                char = victim
                plr = Players:GetPlayerFromCharacter(char)
            end
        end
        if not (plr and char and plr ~= me) then return end
        DIAG.hitServer = (DIAG.hitServer or 0) + 1
        HIT.confirm(plr, char, kind)
    end)
end)

local HIT_SOUND_IDS = { Moan = "rbxassetid://88331196455842" }
-- Round-robin pool so rapid hits layer instead of cutting the previous sound.
HIT.sounds = {}
HIT.soundNext = 0
do
    for i = 1, 16 do
        local snd = Instance.new("Sound")
        snd.Name = "ZEX_HitSound" .. i
        snd.SoundId = HIT_SOUND_IDS[CFG.HitSoundChoice] or HIT_SOUND_IDS.Moan
        snd.Volume = math.clamp(tonumber(CFG.HitSoundVolume) or 0.5, 0, 1)
        snd.Parent = SoundService
        HIT.sounds[i] = snd
    end
    pcall(function() SoundService:PreloadAsync(HIT.sounds) end)
end

function HIT.playSound()
    local pool = HIT.sounds
    if #pool == 0 then return end
    HIT.soundNext = (HIT.soundNext % #pool) + 1
    local snd = pool[HIT.soundNext]
    -- SoundId is set once at creation / by setSound. Reassigning it per hit
    -- forces an asset reload and can swallow quick shots.
    snd.Volume = math.clamp(tonumber(CFG.HitSoundVolume) or 0.5, 0, 1)
    snd.TimePosition = 0
    pcall(function() snd:Play() end)
end

function HIT.setSound(id)
    for i = 1, #HIT.sounds do HIT.sounds[i].SoundId = id end
end

function HIT.setVolume(v)
    for i = 1, #HIT.sounds do HIT.sounds[i].Volume = v end
end

local function hitEnsureMarker()
    if HIT.marker then return HIT.marker end
    local parent = espGui(); local m = {}
    for i = 1, 4 do local f = espBox(parent, "hitmark" .. i, 30); f.AnchorPoint = Vector2.new(0, 0.5); f.BackgroundColor3 = Color3.new(1,1,1); f.Visible = false; m[i] = f end
    HIT.marker = m; return m
end

local function hitEnsureOverlay()
    if HIT.overlay and HIT.overlay.Parent then return HIT.overlay end
    local f = Instance.new("Frame"); f.Name = "ZEX_hitoverlay"; f.AnchorPoint = Vector2.new(0.5, 0.5); f.BorderSizePixel = 0; f.Rotation = 45; f.BackgroundColor3 = Color3.new(1,1,1); f.Visible = false; f.ZIndex = 25; f.Parent = espGui()
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0.08, 0); corner.Parent = f
    local grad = Instance.new("UIGradient"); grad.Color = ColorSequence.new(CFG.HitOverlayColor1, CFG.HitOverlayColor2); grad.Parent = f
    HIT.overlay, HIT.overlayGrad = f, grad; return f
end

function HIT.step(dt)
    local now = os.clock()
    if CFG.Hitmarker and HIT.at > 0 and now - HIT.at < 0.22 then
        local m = hitEnsureMarker(); local vp = viewport(); local cx, cy = vp.X * 0.5, vp.Y * 0.5
        local t = (now - HIT.at) / 0.22; local off = 5 + t * 4; local len = 9
        placeLine(m[1], cx - off - len, cy - off - len, cx - off, cy - off, 2)
        placeLine(m[2], cx + off, cy - off, cx + off + len, cy - off - len, 2)
        placeLine(m[3], cx - off - len, cy + off + len, cx - off, cy + off, 2)
        placeLine(m[4], cx + off, cy + off, cx + off + len, cy + off + len, 2)
        local alpha = math.clamp(t * 0.75, 0, 0.8)
        for i = 1, 4 do m[i].BackgroundTransparency = alpha; m[i].Visible = true end
    elseif HIT.marker then for i = 1, 4 do if HIT.marker[i].Visible then HIT.marker[i].Visible = false end end end
    local life = math.clamp(tonumber(CFG.HitOverlayLife) or 0.45, 0.1, 3)
    local ov = HIT.overlay
    if CFG.HitOverlay and HIT.at > 0 and now - HIT.at < life then
        ov = hitEnsureOverlay(); local vp = viewport(); local size = math.clamp(tonumber(CFG.HitOverlaySize) or 140, 20, 600)
        ov.Size = UDim2.fromOffset(size, size); ov.Position = UDim2.fromOffset(vp.X * 0.5, vp.Y * 0.5)
        local e = now - HIT.at; local fi = math.max(tonumber(CFG.HitOverlayFadeIn) or 0.06, 0.001); local fo = math.max(tonumber(CFG.HitOverlayFadeOut) or 0.2, 0.001); local a = 1
        if e < fi then a = e / fi elseif e > life - fo then a = math.max(0, (life - e) / fo) end
        local base = 1 - math.clamp(tonumber(CFG.HitOverlayTransparency) or 0.3, 0, 1); ov.BackgroundTransparency = math.clamp(1 - base * a, 0, 1)
        if HIT.lastC1 ~= CFG.HitOverlayColor1 or HIT.lastC2 ~= CFG.HitOverlayColor2 then HIT.lastC1, HIT.lastC2 = CFG.HitOverlayColor1, CFG.HitOverlayColor2; HIT.overlayGrad.Color = ColorSequence.new(CFG.HitOverlayColor1, CFG.HitOverlayColor2) end
        ov.Visible = true
    elseif ov and ov.Visible then ov.Visible = false end
    if HIT.pendingSound then HIT.pendingSound = false; HIT.playSound() end
    DIAG.hitAt = HIT.at > 0 and os.clock() - HIT.at or nil; DIAG.hitPlayer = HIT.player and HIT.player.Name or nil
end

function HIT.preview() HIT.at = os.clock(); HIT.pendingSound = true end
function HIT.testSound() HIT.playSound() end

-- ============================================================
-- RAINBOW GUNS
-- ============================================================
-- The equipped gun is a client-side clone inside
-- workspace.CurrentCamera.RRWeaponVisuals, named after your character. It is
-- rebuilt on every weapon switch, so the step re-detects the model each frame.
local GUN = { model = nil, saved = {}, hue = 0 }
GENV.__ZEX_GUN = GUN

function GUN.visual()
    local cam = workspace.CurrentCamera
    local char = LocalPlayer.Character
    local names = {}
    if char then names[#names + 1] = char.Name end
    names[#names + 1] = LocalPlayer.Name
    names[#names + 1] = LocalPlayer.DisplayName

    -- the container is created under CurrentCamera at load; if the game swaps
    -- cameras on respawn it can stay under the old one, so fall back to a
    -- global search and cache the folder
    local folder = GUN.folder
    if not (folder and folder.Parent) then
        folder = cam and cam:FindFirstChild("RRWeaponVisuals")
        if not folder then folder = workspace:FindFirstChild("RRWeaponVisuals", true) end
        GUN.folder = folder
    end

    if folder then
        for _, nm in ipairs(names) do
            local m = folder:FindFirstChild(nm)
            if m and m:IsA("Model") then return m end
        end
        local lower = {}
        for _, nm in ipairs(names) do lower[#lower + 1] = string.lower(nm) end
        for _, c in ipairs(folder:GetChildren()) do
            if c:IsA("Model") then
                local ln = string.lower(c.Name)
                for _, nm in ipairs(lower) do
                    if string.find(ln, nm, 1, true) then return c end
                end
            end
        end
        -- proximity: our container sits on our right hand
        local now = os.clock()
        if now - (GUN.scanAt or 0) > 0.5 then
            GUN.scanAt = now
            local ref
            if char then
                local joint = char:FindFirstChild("R_arm_3_jnt", true)
                if joint and joint:IsA("Motor6D") and joint.Part1 then ref = joint.Part1.Position end
                if not ref then
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    ref = hrp and hrp.Position
                end
            end
            if ref then
                local best, bestD
                for _, c in ipairs(folder:GetChildren()) do
                    if c:IsA("Model") then
                        for _, p in ipairs(c:GetChildren()) do
                            if p:IsA("BasePart") then
                                local d = (p.Position - ref).Magnitude
                                if d < (bestD or 14) then best, bestD = c, d end
                                break
                            end
                        end
                    end
                end
                GUN.byHand = best
            end
        end
        if GUN.byHand and GUN.byHand.Parent then return GUN.byHand end
    end

    -- some builds mount the weapon as a real Tool in the character
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool then return tool end
    return nil
end

function GUN.restore()
    for part, rec in pairs(GUN.saved) do
        if part.Parent then
            part.Color = rec.c
            part.Material = rec.m
            if rec.texture then part.TextureID = rec.texture end
            for _, sa in ipairs(rec.sa) do
                if sa.inst.Parent then sa.inst.Color = sa.c end
            end
        end
    end
    GUN.saved = {}
    GUN.model = nil
    if GUN.hl then pcall(function() GUN.hl:Destroy() end); GUN.hl = nil end
end

function GUN.step(dt)
    if not CFG.GunRainbow then
        if GUN.model then GUN.restore() end
        return
    end
    local model = GUN.visual()
    if model ~= GUN.model then
        GUN.restore()
        GUN.model = model
    end
    GUN.found = model ~= nil
    GUN.modelName = model and model.Name or nil
    if not model then return end

    local speed = math.clamp(tonumber(CFG.GunRainbowSpeed) or 1, 0.1, 5)
    GUN.hue = (GUN.hue + dt * 60 * speed) % 360
    local sat = math.clamp(tonumber(CFG.GunRainbowSat) or 0.85, 0, 1)
    local val = math.clamp(tonumber(CFG.GunRainbowVal) or 1, 0, 1)
    local style = CFG.GunRainbowStyle or "Chroma"
    local neon = CFG.GunRainbowNeon ~= false
    local i = 0

    for _, p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") then
            local rec = GUN.saved[p]
            if not rec then
                rec = { c = p.Color, m = p.Material, sa = {} }
                -- SurfaceAppearance overrides Part.Color on textured MeshParts
                for _, d in ipairs(p:GetChildren()) do
                    if d:IsA("SurfaceAppearance") then
                        rec.sa[#rec.sa + 1] = { inst = d, c = d.Color }
                    end
                end
                -- a bare TextureID also hides Part.Color; drop it while rainbow
                if #rec.sa == 0 and p:IsA("MeshPart") and p.TextureID ~= "" then
                    rec.texture = p.TextureID
                    p.TextureID = ""
                end
                GUN.saved[p] = rec
            end
            local hue = GUN.hue
            local v = val
            if style == "Split" then
                hue = (GUN.hue + i * 37) % 360
            elseif style == "Pulse" then
                v = val * (0.78 + 0.22 * math.sin(os.clock() * speed * 4))
            else
                hue = (GUN.hue + i * 14) % 360
            end
            i = i + 1
            local col = Color3.fromHSV(hue / 360, sat, v)
            p.Color = col
            p.Material = neon and Enum.Material.Neon or rec.m
            for k = 1, #rec.sa do rec.sa[k].inst.Color = col end
        end
    end
    GUN.parts = i

    -- aura: guarantees a visible rainbow even on fully textured parts
    local hl = GUN.hl
    if CFG.GunRainbowAura ~= false then
        if not hl or not hl.Parent then
            hl = Instance.new("Highlight")
            hl.Name = "ZEX_GunRainbow"
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillTransparency = 0.62
            hl.OutlineTransparency = 0
            hl.Parent = model
            GUN.hl = hl
        end
        if hl.Adornee ~= model then hl.Adornee = model end
        local aura = Color3.fromHSV((GUN.hue % 360) / 360, sat, 1)
        hl.FillColor = aura
        hl.OutlineColor = aura
    elseif hl then
        pcall(function() hl:Destroy() end)
        GUN.hl = nil
    end
end

-- ============================================================
-- SELF CHAMS
-- ============================================================
local SELF = { hl = nil }
local function selfChamsStep()
    local char = LocalPlayer.Character; local hl = SELF.hl
    if not (CFG.SelfChams and char) then if hl then hl.Enabled = false; hl.Adornee = nil end; return end
    if not hl or not hl.Parent then hl = Instance.new("Highlight"); hl.Name = "ZEX_SelfChams"; hl.DepthMode = Enum.HighlightDepthMode.Occluded; hl.Parent = Workspace; SELF.hl = hl end
    if hl.Adornee ~= char then hl.Adornee = char end; setColor(hl, "FillColor", CFG.SelfChamsColor); setColor(hl, "OutlineColor", CFG.SelfChamsColor); local alpha = math.clamp(tonumber(CFG.SelfChamsTransparency) or 0.35, 0, 1); if hl.FillTransparency ~= alpha then hl.FillTransparency = alpha end; if hl.OutlineTransparency ~= 0.15 then hl.OutlineTransparency = 0.15 end; setEnabled(hl, true)
end

-- ============================================================
-- WORLD LIGHTING
-- ============================================================
local LIGHT = { saved = nil }
local LIGHT_PROPS = { "Ambient", "OutdoorAmbient", "Brightness", "ClockTime", "FogColor", "FogEnd", "FogStart", "GlobalShadows", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" }
local function lightApply()
    if not CFG.WorldLightEnabled then if LIGHT.saved then for prop, value in pairs(LIGHT.saved) do pcall(function() Lighting[prop] = value end) end; LIGHT.saved = nil end; return end
    if not LIGHT.saved then local snap = {}; for _, prop in ipairs(LIGHT_PROPS) do snap[prop] = Lighting[prop] end; LIGHT.saved = snap end
    local full = CFG.LightFullbright; local shadows = CFG.LightGlobalShadows and true or false; if full then shadows = false end
    local desired = { Ambient = full and Color3.new(1,1,1) or CFG.LightAmbient, OutdoorAmbient = full and Color3.new(1,1,1) or CFG.LightOutdoor, Brightness = full and math.max(tonumber(CFG.LightBrightness) or 2, 2) or (tonumber(CFG.LightBrightness) or 2), ClockTime = tonumber(CFG.LightClockTime) or 14, FogColor = CFG.LightFogColor, FogEnd = tonumber(CFG.LightFogEnd) or 1000, FogStart = tonumber(CFG.LightFogStart) or 0, GlobalShadows = shadows, ExposureCompensation = tonumber(CFG.LightExposure) or 0, EnvironmentDiffuseScale = tonumber(CFG.LightEnvDiffuse) or 1, EnvironmentSpecularScale = tonumber(CFG.LightEnvSpecular) or 1 }
    for prop, value in pairs(desired) do if Lighting[prop] ~= value then pcall(function() Lighting[prop] = value end) end end
end
local function lightRestore() if not LIGHT.saved then return end; for prop, value in pairs(LIGHT.saved) do pcall(function() Lighting[prop] = value end) end; LIGHT.saved = nil end

-- ============================================================
-- POST EFFECTS
-- ============================================================
local POST = {}
do local function postMake(class, name) local existing = Lighting:FindFirstChild(name); if existing and existing.ClassName == class then return existing end; local inst = Instance.new(class); inst.Name = name; inst.Enabled = false; inst.Parent = Lighting; return inst end; POST.cc = postMake("ColorCorrectionEffect", "ZEX_ColorCorrection"); POST.bloom = postMake("BloomEffect", "ZEX_Bloom"); POST.blur = postMake("BlurEffect", "ZEX_MotionBlur") end
local function postApply()
    local on = CFG.PostEnabled and true or false
    if POST.cc then POST.cc.Enabled = on and CFG.ColorCorrection; POST.cc.TintColor = CFG.CCTint; POST.cc.Brightness = tonumber(CFG.CCBrightness) or 0; POST.cc.Contrast = tonumber(CFG.CCContrast) or 0; POST.cc.Saturation = tonumber(CFG.CCSaturation) or 0 end
    if POST.bloom then POST.bloom.Enabled = on and CFG.Bloom; POST.bloom.Intensity = tonumber(CFG.BloomIntensity) or 0.8; POST.bloom.Size = tonumber(CFG.BloomSize) or 24; POST.bloom.Threshold = tonumber(CFG.BloomThreshold) or 0.9 end
    if POST.blur then POST.blur.Enabled = on and CFG.MotionBlur; POST.blur.Size = math.clamp(tonumber(CFG.BlurAmount) or 12, 0, 56) end
end
local function postCleanup() for _, inst in ipairs({ POST.cc, POST.bloom, POST.blur }) do if inst then pcall(function() inst:Destroy() end) end end; POST.cc, POST.bloom, POST.blur = nil, nil, nil end
postApply()
GENV.__ZEX_POST = postApply

-- ============================================================
-- BULLET TRACERS
-- ============================================================
-- Fixed pool and its own ScreenGui: nothing is created while shooting, every
-- coordinate is validated before it reaches a GuiObject, emission is rate
-- limited and the live list is hard capped. Cost per frame is constant.
local BULLET = { live = {}, pool = {}, glowPool = {}, max = 48, color = nil, rateAt = 0, rateN = 0, dropped = 0, destroyed = false }
GENV.__ZEX_BULLET = BULLET

local TRACER_GUI = nil
local function tracerGui()
    if TRACER_GUI and TRACER_GUI.Parent then return TRACER_GUI end
    local parent = (gethui and gethui()) or CoreGui
    for _, sg in ipairs(parent:GetChildren()) do
        if sg:IsA("ScreenGui") and sg.Name == "ZEX_TRACER" then pcall(function() sg:Destroy() end) end
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = "ZEX_TRACER"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent
    TRACER_GUI = gui
    return gui
end

local function tracerFrame(name, z, glow)
    local f = Instance.new("Frame")
    f.Name = name
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.BorderSizePixel = 0
    f.BackgroundColor3 = CFG.TracerColor
    f.BackgroundTransparency = 1
    f.ZIndex = z
    f.Visible = false
    if not glow then
        local grad = Instance.new("UIGradient")
        grad.Name = "fade"
        -- faded at the muzzle, solid at the impact end
        grad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.72),
            NumberSequenceKeypoint.new(1, 0.02),
        })
        grad.Parent = f
    end
    f.Parent = tracerGui()
    return f
end

-- built once after load; the shooting path never calls Instance.new
task.spawn(function()
    for _ = 1, BULLET.max do
        local ok, f = pcall(tracerFrame, "ZEX_bullet", 1, false)
        if not ok or not f then break end
        BULLET.pool[#BULLET.pool + 1] = f
    end
    for _ = 1, BULLET.max do
        local ok, f = pcall(tracerFrame, "ZEX_bullet_glow", 0, true)
        if not ok or not f then break end
        BULLET.glowPool[#BULLET.glowPool + 1] = f
    end
end)

local function bulletFrame()
    local f = table.remove(BULLET.pool)
    if f and f.Parent then return f end
    return nil
end
local function bulletGlowFrame()
    local f = table.remove(BULLET.glowPool)
    if f and f.Parent then return f end
    return nil
end
local function bulletRelease(entry)
    local f = entry.frame
    if f then
        f.Visible = false
        entry.frame = false
        if f.Parent and #BULLET.pool < BULLET.max then BULLET.pool[#BULLET.pool + 1] = f end
    end
    local g = entry.glow
    if g then
        g.Visible = false
        entry.glow = nil
        if g.Parent and #BULLET.glowPool < BULLET.max then BULLET.glowPool[#BULLET.glowPool + 1] = g end
    end
end

local function finite(n)
    return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end
local function finiteVec(v)
    return typeof(v) == "Vector3" and finite(v.X) and finite(v.Y) and finite(v.Z)
end

local function rawEmit(spec, dir, hit)
    DIAG.emit = (DIAG.emit or 0) + 1
    HIT.note(hit)
    if BULLET.destroyed then return end
    if not CFG.TracerEnabled then DIAG.emitOff = (DIAG.emitOff or 0) + 1; return end
    if type(spec) ~= "table" or not finiteVec(dir) then DIAG.emitBad = (DIAG.emitBad or 0) + 1; return end
    local origin = spec.origin
    if not finiteVec(origin) then DIAG.emitBad = (DIAG.emitBad or 0) + 1; return end
    local mag = dir.Magnitude
    if mag < 1e-4 or mag > 1e6 then DIAG.emitBad = (DIAG.emitBad or 0) + 1; return end
    local unit = dir / mag
    local start = tonumber(spec.start) or 0
    local range = tonumber(spec.range) or 0
    if not finite(start) or not finite(range) then return end
    if range <= start then range = start + 200 end
    local a = origin + unit * start
    local b
    local hitPos = hit and hit.Position
    if finiteVec(hitPos) then b = hitPos else b = origin + unit * range end
    DIAG.shotStart = start
    DIAG.shotRange = range
    DIAG.muzzle = a
    local delta = b - a
    local dist = delta.Magnitude
    -- the old build fed NaN/inf straight into Size/Rotation, which is what
    -- takes the renderer down; nothing non-finite gets past this point
    if not finite(dist) or dist < 0.5 or dist > 30000 then DIAG.emitBad = (DIAG.emitBad or 0) + 1; return end

    -- hard cap: 500 tracers per 0.25 s (2000/s). Above that they overlap into
    -- one smear anyway, so the excess is dropped instead of queued.
    local now = os.clock()
    if now - BULLET.rateAt > 0.25 then BULLET.rateAt = now; BULLET.rateN = 0 end
    BULLET.rateN = BULLET.rateN + 1
    if BULLET.rateN > 500 then BULLET.dropped = BULLET.dropped + 1; return end

    local live = BULLET.live
    if #live >= BULLET.max then bulletRelease(table.remove(live, 1)) end
    live[#live + 1] = { a = a, b = b, born = now, frame = false }
end
bulletEmit = function(spec, dir, hit)
    local ok, err = pcall(rawEmit, spec, dir, hit)
    if not ok then
        -- formatting a traceback per pellet would be worse than the error itself
        local now = os.clock()
        if now - (BULLET.errAt or 0) > 1 then
            BULLET.errAt = now
            DIAG.emitErr = tostring(err) .. "\n" .. debug.traceback("", 2)
        end
    end
end
GENV.__ZEX_TRACER_EMIT = bulletEmit

local function bulletStep()
    if BULLET.destroyed then return end
    local live = BULLET.live
    local n = #live
    DIAG.bullets = n
    if n == 0 then return end
    local cam = CAM_FRAME or Workspace.CurrentCamera
    if not cam then return end
    local now = os.clock()
    local duration = math.clamp(tonumber(CFG.TracerDuration) or 1.5, 0.5, 5)
    local thickness = math.clamp(tonumber(CFG.TracerThickness) or 2, 1, 8)
    local colour = CFG.TracerColor
    local repaint = BULLET.color ~= colour
    if repaint then BULLET.color = colour end
    local fadeSpan = math.clamp(tonumber(CFG.TracerFade) or 0.67, 0.05, 1)
    local glowAmount = math.clamp(tonumber(CFG.TracerGlow) or 0, 0, 1)
    local i = 1
    while i <= #live do
        local e = live[i]
        local f = e.frame
        if not f then
            f = bulletFrame()
            if f then e.frame = f end
        end
        if glowAmount > 0 and not e.glow then e.glow = bulletGlowFrame() end
        local p = (now - e.born) / duration
        if not f or p >= 1 or p < 0 then
            bulletRelease(e)
            live[i] = live[#live]
            live[#live] = nil
        else
            local pa = cam:WorldToViewportPoint(e.a)
            local pb = cam:WorldToViewportPoint(e.b)
            -- off-camera, behind the near plane, or non-finite: draw nothing
            local drawable = finite(pa.X) and finite(pa.Y) and finite(pa.Z)
                and finite(pb.X) and finite(pb.Y) and finite(pb.Z)
                and pa.Z > 0 and pb.Z > 0
                and math.abs(pa.X) < 65536 and math.abs(pa.Y) < 65536
                and math.abs(pb.X) < 65536 and math.abs(pb.Y) < 65536
            if not drawable then
                if f and f.Visible then f.Visible = false end
                if e.glow and e.glow.Visible then e.glow.Visible = false end
            else
                local dx, dy = pb.X - pa.X, pb.Y - pa.Y
                local len = math.sqrt(dx * dx + dy * dy)
                if not finite(len) then len = 0 end
                if len >= 1 then
                    if len > 12000 then len = 12000 end
                    local t = (p - (1 - fadeSpan)) / fadeSpan
                    if t < 0 then t = 0 end
                    local fade = 1 - t * t
                    -- 60 ms fade in so sustained fire does not strobe
                    local appear = math.clamp((now - e.born) / 0.06, 0, 1)
                    fade = fade * appear
                    if repaint then f.BackgroundColor3 = colour end
                    f.BackgroundTransparency = math.clamp(1 - fade, 0, 1)
                    f.Size = UDim2.fromOffset(len, thickness)
                    f.Position = UDim2.fromOffset((pa.X + pb.X) * 0.5, (pa.Y + pb.Y) * 0.5)
                    f.Rotation = math.deg(math.atan2(dy, dx))
                    if not f.Visible then f.Visible = true end
                    local g = e.glow
                    if g and glowAmount > 0 then
                        setColor(g, "BackgroundColor3", colour)
                        g.BackgroundTransparency = math.clamp(1 - fade * (0.18 + glowAmount * 0.38), 0, 1)
                        g.Size = UDim2.fromOffset(len, math.clamp(thickness * (2.4 + glowAmount * 3), 2, 24))
                        g.Position = f.Position
                        g.Rotation = f.Rotation
                        if not g.Visible then g.Visible = true end
                    elseif g and g.Visible then
                        g.Visible = false
                    end
                else
                    if f.Visible then f.Visible = false end
                    if e.glow and e.glow.Visible then e.glow.Visible = false end
                end
            end
            i = i + 1
        end
    end
end

function BULLET.destroy()
    BULLET.destroyed = true
    for _, e in ipairs(BULLET.live) do
        if e.frame then pcall(function() e.frame:Destroy() end) end
        if e.glow then pcall(function() e.glow:Destroy() end) end
    end
    BULLET.live = {}
    for _, f in ipairs(BULLET.pool) do pcall(function() f:Destroy() end) end
    BULLET.pool = {}
    for _, f in ipairs(BULLET.glowPool) do pcall(function() f:Destroy() end) end
    BULLET.glowPool = {}
    if TRACER_GUI then pcall(function() TRACER_GUI:Destroy() end); TRACER_GUI = nil end
end

-- ============================================================
-- POTATO GRAPHICS
-- ============================================================
local POTATO = { on = false, shadow = {}, props = {}, watch = nil, watchLighting = nil, sweep = 0, applied = 0, restored = 0, skipped = 0, swept = 0 }
POTATO.effect = { ParticleEmitter = "Enabled", Smoke = "Enabled", Fire = "Enabled", Sparkles = "Enabled", Trail = "Enabled", Beam = "Enabled", Explosion = "Visible" }
POTATO.lighting = { GlobalShadows = false, ShadowSoftness = 0, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, FogEnd = 900 }
POTATO.atmos = { Density = 0, Haze = 0, Glare = 0 }
POTATO.post = { BloomEffect = true, BlurEffect = true, ColorCorrectionEffect = true, DepthOfFieldEffect = true, SunRaysEffect = true }
local function potatoRecord(inst, prop) local rec = POTATO.props[inst]; if not rec then rec = {}; POTATO.props[inst] = rec end; if rec[prop] == nil then rec[prop] = inst[prop] end; return true end
local function potatoAtmosphere(inst) local props = POTATO.atmos[inst.ClassName]; if props then for prop, value in pairs(props) do potatoRecord(inst, prop); inst[prop] = value end elseif inst.ClassName == "Sky" then potatoRecord(inst, "StarCount"); potatoRecord(inst, "CelestialBodiesShown"); inst.StarCount = 0; inst.CelestialBodiesShown = false elseif POTATO.post[inst.ClassName] then potatoRecord(inst, "Enabled"); inst.Enabled = false end end
local function potatoApply(inst) local className = inst.ClassName; if inst:IsA("BasePart") then if POTATO.shadow[inst] then return 0 end; if inst.CastShadow then POTATO.shadow[inst] = true; inst.CastShadow = false; POTATO.applied = POTATO.applied + 1; return 1 end; return 0 end; local prop = POTATO.effect[className]; if prop then if POTATO.props[inst] then return 0 end; potatoRecord(inst, prop); inst[prop] = false; POTATO.applied = POTATO.applied + 1; return 1 end; if POTATO.post[className] then if POTATO.props[inst] then return 0 end; potatoRecord(inst, "Enabled"); inst.Enabled = false; POTATO.applied = POTATO.applied + 1; return 1 end; return 0 end
local function potatoApplyLighting() for prop, value in pairs(POTATO.lighting) do potatoRecord(Lighting, prop); Lighting[prop] = value end; for _, inst in ipairs(Lighting:GetDescendants()) do potatoAtmosphere(inst) end; local terrain = Workspace:FindFirstChildOfClass("Terrain"); if terrain then potatoRecord(terrain, "WaterWaveSize"); potatoRecord(terrain, "WaterWaveSpeed"); terrain.WaterWaveSize = 0; terrain.WaterWaveSpeed = 0 end end
local function potatoPrune() for inst in pairs(POTATO.shadow) do if not inst.Parent then POTATO.shadow[inst] = nil end end; for inst in pairs(POTATO.props) do if not inst.Parent then POTATO.props[inst] = nil end end end
local function potatoSweep() if not POTATO.on then return end; POTATO.sweep = POTATO.sweep + 1; local mine = POTATO.sweep; potatoPrune(); local snapshot = Workspace:GetDescendants(); local i = 1; local total = #snapshot; POTATO.swept = total; while POTATO.on and POTATO.sweep == mine and i <= total do local stop = math.min(i + 800, total); local ok = pcall(function() for k = i, stop do local inst = snapshot[k]; if inst and inst.Parent then potatoApply(inst) end end end); if not ok then break end; i = stop + 1; task.wait() end end
local function potatoRestore() POTATO.on = false; POTATO.sweep = POTATO.sweep + 1; if POTATO.watch then pcall(function() POTATO.watch:Disconnect() end); POTATO.watch = nil end; if POTATO.watchLighting then pcall(function() POTATO.watchLighting:Disconnect() end); POTATO.watchLighting = nil end; for part in pairs(POTATO.shadow) do if part.Parent then part.CastShadow = true; POTATO.restored = POTATO.restored + 1 else POTATO.skipped = POTATO.skipped + 1 end end; for inst, rec in pairs(POTATO.props) do if inst.Parent then for prop, value in pairs(rec) do inst[prop] = value; POTATO.restored = POTATO.restored + 1 end else POTATO.skipped = POTATO.skipped + 1 end end; POTATO.shadow = {}; POTATO.props = {} end
local function potatoSet(on) on = on and true or false; CFG.PotatoGraphics = on; if on == POTATO.on then return end; if not on then POTATO.restored, POTATO.skipped = 0, 0; potatoRestore(); return end; POTATO.on = true; POTATO.sweep = POTATO.sweep + 1; POTATO.applied, POTATO.restored, POTATO.skipped = 0, 0, 0; pcall(potatoApplyLighting); if not POTATO.watch then POTATO.watch = Workspace.DescendantAdded:Connect(function(inst) if not POTATO.on then return end; if inst:IsA("BasePart") or POTATO.effect[inst.ClassName] or POTATO.post[inst.ClassName] then pcall(potatoApply, inst) end end) end; if not POTATO.watchLighting then POTATO.watchLighting = Lighting.DescendantAdded:Connect(function(inst) if not POTATO.on then return end; pcall(potatoAtmosphere, inst) end) end; task.spawn(potatoSweep) end
GENV.__ZEX_POTATO = POTATO; POTATO.set = potatoSet

-- ============================================================
-- RADAR + VEHICLES
-- ============================================================
local RADAR, VEH

do
    -- ---------- RADAR ----------
    RADAR = { gui = nil, root = nil, sweep = nil, blips = {}, angle = 0 }

    local function radarRoleOK(player)
        local filter = CFG.RadarFilter
        if not filter or filter == "All" then return true end
        local want = ROLE_FILTER_MAP[filter]
        return want == nil or roleOf(player) == want
    end

    local function radarBuild()
        if RADAR.gui and RADAR.gui.Parent then return RADAR.gui end
        local parent = (gethui and gethui()) or CoreGui
        for _, sg in ipairs(parent:GetChildren()) do
            if sg:IsA("ScreenGui") and sg.Name == "ZEX_RADAR" then pcall(function() sg:Destroy() end) end
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "ZEX_RADAR"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 900
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.Parent = parent

        local root = Instance.new("Frame")
        root.Name = "RadarFrame"
        root.BackgroundColor3 = Color3.fromRGB(8, 10, 14)
        root.BorderSizePixel = 0
        root.ClipsDescendants = true
        root.Active = false
        root.ZIndex = 1
        root.Parent = gui

        local bg = Instance.new("UIGradient")
        bg.Name = "Background"
        bg.Rotation = 90
        bg.Color = ColorSequence.new(Color3.fromRGB(18, 24, 34), Color3.fromRGB(4, 6, 10))
        bg.Parent = root

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0.5, 0)
        corner.Parent = root

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(0, 229, 255)
        stroke.Thickness = 1
        stroke.Transparency = 0.3
        stroke.Parent = root

        for i = 1, 2 do
            local ring = Instance.new("Frame")
            ring.BackgroundTransparency = 1
            ring.AnchorPoint = Vector2.new(0.5, 0.5)
            ring.Position = UDim2.fromScale(0.5, 0.5)
            ring.Size = UDim2.fromScale(1 - i * 0.3, 1 - i * 0.3)
            ring.ZIndex = 2
            local rc = Instance.new("UICorner")
            rc.CornerRadius = UDim.new(0.5, 0)
            rc.Parent = ring
            local rs = Instance.new("UIStroke")
            rs.Color = Color3.fromRGB(120, 220, 255)
            rs.Thickness = 1
            rs.Transparency = 0.78
            rs.Parent = ring
            ring.Parent = root
        end

        local hLine = Instance.new("Frame")
        hLine.BackgroundColor3 = Color3.fromRGB(120, 220, 255)
        hLine.BackgroundTransparency = 0.85
        hLine.BorderSizePixel = 0
        hLine.AnchorPoint = Vector2.new(0.5, 0.5)
        hLine.Position = UDim2.fromScale(0.5, 0.5)
        hLine.Size = UDim2.new(1, 0, 0, 1)
        hLine.ZIndex = 2
        hLine.Parent = root

        local vLine = Instance.new("Frame")
        vLine.BackgroundColor3 = Color3.fromRGB(120, 220, 255)
        vLine.BackgroundTransparency = 0.85
        vLine.BorderSizePixel = 0
        vLine.AnchorPoint = Vector2.new(0.5, 0.5)
        vLine.Position = UDim2.fromScale(0.5, 0.5)
        vLine.Size = UDim2.new(0, 1, 1, 0)
        vLine.ZIndex = 2
        vLine.Parent = root

        -- self marker: green dot at the centre of the radar
        local selfDot = Instance.new("Frame")
        selfDot.Name = "SelfDot"
        selfDot.AnchorPoint = Vector2.new(0.5, 0.5)
        selfDot.Position = UDim2.fromScale(0.5, 0.5)
        selfDot.Size = UDim2.fromOffset(8, 8)
        selfDot.BackgroundColor3 = Color3.fromRGB(120, 255, 160)
        selfDot.BorderSizePixel = 0
        selfDot.ZIndex = 8
        local sdc = Instance.new("UICorner")
        sdc.CornerRadius = UDim.new(0.5, 0)
        sdc.Parent = selfDot
        local sds = Instance.new("UIStroke")
        sds.Color = Color3.fromRGB(0, 0, 0)
        sds.Thickness = 1.5
        sds.Transparency = 0.25
        sds.Parent = selfDot
        selfDot.Parent = root

        local north = Instance.new("TextLabel")
        north.Name = "North"
        north.AnchorPoint = Vector2.new(0.5, 0.5)
        north.BackgroundTransparency = 1
        north.Font = Enum.Font.GothamBold
        north.TextSize = 10
        north.Text = "N"
        north.TextColor3 = Color3.fromRGB(255, 226, 122)
        north.TextStrokeTransparency = 0.4
        north.Size = UDim2.fromOffset(18, 14)
        north.ZIndex = 6
        north.Parent = root

        local pivot = Instance.new("Frame")
        pivot.Name = "SweepPivot"
        pivot.BackgroundTransparency = 1
        pivot.AnchorPoint = Vector2.new(0.5, 0.5)
        pivot.Position = UDim2.fromScale(0.5, 0.5)
        pivot.Size = UDim2.fromScale(1, 1)
        pivot.ZIndex = 3
        pivot.Parent = root

        local sweep = Instance.new("Frame")
        sweep.Name = "Sweep"
        sweep.BackgroundColor3 = Color3.fromRGB(0, 229, 255)
        sweep.BackgroundTransparency = 0.45
        sweep.BorderSizePixel = 0
        sweep.AnchorPoint = Vector2.new(0.5, 1)
        sweep.Position = UDim2.fromScale(0.5, 0.5)
        sweep.Size = UDim2.new(0, 2, 0.5, 0)
        sweep.ZIndex = 3
        sweep.Parent = pivot

        RADAR.gui, RADAR.root, RADAR.sweep, RADAR.pivot = gui, root, sweep, pivot
        RADAR.selfDot, RADAR.north = selfDot, north
        RADAR.blips = {}
        return gui
    end

    local function radarBlip(player)
        local b = RADAR.blips[player]
        if b then return b end

        local dot = Instance.new("Frame")
        dot.AnchorPoint = Vector2.new(0.5, 0.5)
        dot.BorderSizePixel = 0
        dot.BackgroundColor3 = Color3.new(1, 1, 1)
        dot.ZIndex = 5
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0.5, 0)
        c.Parent = dot
        local s = Instance.new("UIStroke")
        s.Color = Color3.fromRGB(0, 0, 0)
        s.Thickness = 1
        s.Transparency = 0.55
        s.Parent = dot
        dot.Parent = RADAR.root

        local label = Instance.new("TextLabel")
        label.AnchorPoint = Vector2.new(0.5, 0)
        label.BackgroundTransparency = 1
        label.Font = Enum.Font.GothamMedium
        label.TextSize = 10
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeTransparency = 0.35
        label.Text = ""
        label.Size = UDim2.fromOffset(120, 12)
        label.Visible = false
        label.ZIndex = 6
        label.Parent = RADAR.root

        b = { dot = dot, label = label }
        RADAR.blips[player] = b
        return b
    end

    function RADAR.step(dt)
        if not CFG.RadarEnabled then
            if RADAR.gui then RADAR.gui.Enabled = false end
            return
        end

        local gui = radarBuild()
        gui.Enabled = true

        local sizePx = math.clamp(tonumber(CFG.RadarSize) or 220, 120, 420)
        local pad = 14
        local pos = CFG.RadarPosition or "Top Left"
        local ax = (pos == "Top Left" or pos == "Bottom Left") and 0 or 1
        local ay = (pos == "Top Left" or pos == "Top Right") and 0 or 1
        local yPad = pad
        if pos == "Top Left" then yPad = pad + 64 end
        local root = RADAR.root
        root.AnchorPoint = Vector2.new(ax, ay)
        root.Size = UDim2.fromOffset(sizePx, sizePx)
        root.Position = UDim2.new(ax, ax == 0 and pad or -pad, ay, ay == 0 and yPad or -pad)
        root.BackgroundTransparency = math.clamp(tonumber(CFG.RadarBgAlpha) or 0.35, 0, 0.95)

        local char = getChar(LocalPlayer)
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then
            for _, b in pairs(RADAR.blips) do
                b.dot.Visible = false
                b.label.Visible = false
            end
            return
        end

        local origin = hrp.Position
        local cam = Workspace.CurrentCamera
        local range = math.max(50, tonumber(CFG.RadarRange) or 500)
        local radius = sizePx / 2 - 6
        local scale = radius / range
        local blipSize = math.clamp(tonumber(CFG.RadarBlipSize) or 7, 3, 16)
        local seen = {}

        -- self marker: dot at the centre of the radar
        local selfDot = RADAR.selfDot
        if selfDot then
            local pulse = 8 + math.sin(os.clock() * 3) * 1.1
            selfDot.Size = UDim2.fromOffset(pulse, pulse)
        end
        if RADAR.north then
            local nx, ny
            if CFG.RadarRotate and cam then
                local nv = cam.CFrame:VectorToObjectSpace(Vector3.new(0, 0, -1))
                nx, ny = nv.X, nv.Z
            else
                nx, ny = 0, -1
            end
            local nd = radius - 10
            RADAR.north.Position = UDim2.new(0.5, nx * nd, 0.5, ny * nd)
        end

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local pchar = plr.Character
                local phrp = pchar and pchar:FindFirstChild("HumanoidRootPart")
                local phum = pchar and pchar:FindFirstChildOfClass("Humanoid")
                local show = phrp ~= nil
                    and phum ~= nil
                    and phum.Health > 0
                    and radarRoleOK(plr)
                    and (not CFG.RadarEnemiesOnly or roleOf(plr) ~= roleOf(LocalPlayer))

                if show then
                    local rel
                    if CFG.RadarRotate and cam then
                        local v = cam.CFrame:PointToObjectSpace(phrp.Position)
                        rel = Vector3.new(v.X, 0, v.Z)
                    else
                        local v = phrp.Position - origin
                        rel = Vector3.new(v.X, 0, v.Z)
                    end

                    local px, py = rel.X * scale, rel.Z * scale
                    local mag = math.sqrt(px * px + py * py)
                    local edge = mag > radius
                    if edge and mag > 0 then
                        px, py = px / mag * radius, py / mag * radius
                    end

                    local dist = (phrp.Position - origin).Magnitude
                    local col = CFG.RadarRoleColors and roleColor(roleOf(plr)) or Color3.fromRGB(235, 245, 255)
                    local b = radarBlip(plr)
                    local dotSize = edge and math.max(3, blipSize - 3) or blipSize

                    b.dot.Visible = true
                    b.dot.Size = UDim2.fromOffset(dotSize, dotSize)
                    b.dot.Position = UDim2.new(0.5, px, 0.5, py)
                    b.dot.BackgroundColor3 = col
                    b.dot.BackgroundTransparency = edge and 0.55 or 0

                    local text = ""
                    if CFG.RadarNames then text = plr.Name end
                    if CFG.RadarDistance then
                        local d = string.format("%dm", math.floor(dist))
                        text = text ~= "" and (text .. " · " .. d) or d
                    end
                    b.label.Text = text
                    b.label.TextColor3 = col
                    b.label.Position = UDim2.new(0.5, px, 0.5, py + dotSize * 0.75 + 2)
                    b.label.Visible = text ~= ""
                    seen[plr] = true
                end
            end
        end

        for plr, b in pairs(RADAR.blips) do
            if not seen[plr] then
                b.dot.Visible = false
                b.label.Visible = false
            end
        end

        RADAR.angle = ((RADAR.angle or 0) + dt * 80) % 360
        RADAR.sweep.Visible = CFG.RadarSweep and true or false
        if RADAR.pivot then RADAR.pivot.Rotation = RADAR.angle end
    end

    function RADAR.destroy()
        if RADAR.gui then pcall(function() RADAR.gui:Destroy() end) end
        RADAR.gui, RADAR.root, RADAR.sweep, RADAR.pivot = nil, nil, nil, nil
        RADAR.selfDot, RADAR.north = nil, nil
        RADAR.blips = {}
    end

    -- ---------- VEHICLES ----------
    VEH = { base = setmetatable({}, { __mode = "k" }), orig = nil, seat = nil, lastHud = 0, hudLabel = nil, freeze = nil, promptConn = nil, paint = { model = nil, saved = {}, at = 0 } }

    local CarPhysicsMod = nil
    pcall(function()
        CarPhysicsMod = require(ReplicatedStorage:WaitForChild("RobRushCars"):WaitForChild("CarPhysics"))
    end)

    local function vehSeat()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local seat = hum and hum.SeatPart
        if seat and (seat:IsA("VehicleSeat") or seat:IsA("Seat")) then
            return seat, hum
        end
        return nil, hum
    end

    local function vehLocalModel()
        local seat = vehSeat()
        if not seat then return nil end
        return seat:FindFirstAncestorOfClass("Model") or seat.Parent
    end

    local ContextActionService = cloneref(game:GetService("ContextActionService"))

    local function vehChassis(seat)
        local car = seat and seat:FindFirstAncestorOfClass("Model")
        return car and car:FindFirstChild("Chassis")
    end

    -- Car paint. Originals are stored per model name + part name in a table
    -- that survives script re-execution, so a re-run over an already painted
    -- car still restores the factory values instead of saving the paint.
    VEH.PAINT_SKIP = { "wheel", "tyre", "tire", "rim", "brake", "disc", "caliper", "suspension", "spring", "shock", "glass", "window", "windshield", "light", "lamp", "mirror", "plate", "grill", "grille", "badge", "logo", "seat", "steer", "interior", "exhaust", "siren" }
    VEH.PAINT_ORIG = GENV.__ZEX_CAR_PAINT or {}
    GENV.__ZEX_CAR_PAINT = VEH.PAINT_ORIG

    function VEH.paintPartOK(part)
        local name = string.lower(part.Name)
        for _, key in ipairs(VEH.PAINT_SKIP) do
            if string.find(name, key, 1, true) then return false end
        end
        return true
    end

    function VEH.paintSave(part, model)
        local saved = VEH.paint.saved
        local got = saved[part]
        if got then return got end
        local byModel = VEH.PAINT_ORIG[model.Name]
        if not byModel then byModel = {}; VEH.PAINT_ORIG[model.Name] = byModel end
        local orig = byModel[part.Name]
        if not orig then
            orig = { c = part.Color, m = part.Material, t = part.Transparency, r = part.Reflectance }
            byModel[part.Name] = orig
        end
        local rec = { c = orig.c, m = orig.m, t = orig.t, r = orig.r, painted = false }
        saved[part] = rec
        return rec
    end

    function VEH.paintGlowOff()
        local g = VEH.paint.glow
        if not g then return end
        for _, l in ipairs(g.lights or {}) do pcall(function() l:Destroy() end) end
        VEH.paint.glow = nil
    end

    function VEH.paintRestorePart(part, rec)
        pcall(function()
            part.Color = rec.c
            part.Material = rec.m
            part.Transparency = rec.t
            part.Reflectance = rec.r
        end)
    end

    function VEH.paintClear()
        local saved = VEH.paint.saved
        for part, rec in pairs(saved) do
            VEH.paintRestorePart(part, rec)
        end
        VEH.paint.saved = {}
        -- also undo paint left by a previous execution: originals live in GENV
        local model = VEH.paint.model or (vehLocalModel and vehLocalModel())
        local byModel = model and VEH.PAINT_ORIG[model.Name]
        if model and byModel then
            for _, p in ipairs(model:GetDescendants()) do
                if p:IsA("BasePart") then
                    local orig = byModel[p.Name]
                    if orig then VEH.paintRestorePart(p, orig) end
                end
            end
        end
        VEH.paintGlowOff()
        VEH.paint.model = nil
    end

    function VEH.paintGlow(model, color, intensity)
        local g = VEH.paint.glow
        if not g or (g.model ~= model) then
            VEH.paintGlowOff()
            g = { lights = {}, model = model }
            local host = model:FindFirstChild("Chassis")
            if not (host and host:IsA("BasePart")) then host = model.PrimaryPart end
            if host then
                for i = 1, 2 do
                    local l = Instance.new("PointLight")
                    l.Name = "ZEX_CarPaintLight" .. i
                    l.Range = 16
                    l.Shadows = false
                    l.Color = color
                    l.Brightness = tonumber(intensity) or 2
                    l.Parent = host
                    g.lights[#g.lights + 1] = l
                end
            end
            VEH.paint.glow = g
        end
        g.color = color
        g.base = math.clamp(tonumber(intensity) or 2, 0, 5)
    end

    function VEH.paintApply(model)
        if not model then return end
        local color = CFG.VehPaintColor or Color3.new(1, 1, 1)
        local mode = CFG.VehPaintMode or "Body"
        local style = CFG.VehPaintStyle or "Solid"
        local alpha = math.clamp(tonumber(CFG.VehPaintTransparency) or 0, 0, 1)
        local refl = math.clamp(tonumber(CFG.VehPaintReflectance) or 0, 0, 1)
        local mat
        if style == "Chrome" then mat, refl = Enum.Material.Foil, 1
        elseif style == "Metallic" then mat, refl = Enum.Material.Metallic, math.max(refl, 0.45)
        elseif style == "Neon" or style == "Glow" then mat, refl = Enum.Material.Neon, 0
        else mat = Enum.Material.SmoothPlastic end

        for _, p in ipairs(model:GetDescendants()) do
            if p:IsA("BasePart") then
                local rec = VEH.paintSave(p, model)
                local plain = (rec.t or 0) < 1
                local body = (mode == "Full Car") or (VEH.paintPartOK(p) and (rec.t or 0) < 0.5)
                if plain and body then
                    rec.painted = true
                    p.Color = color
                    p.Material = mat
                    -- blend, not max: alpha 0 always returns the factory value
                    p.Transparency = (rec.t or 0) + (1 - (rec.t or 0)) * alpha
                    p.Reflectance = refl
                elseif rec.painted then
                    rec.painted = false
                    VEH.paintRestorePart(p, rec)
                end
            end
        end

        if style == "Glow" or style == "Neon" then
            VEH.paintGlow(model, color, CFG.VehPaintGlow)
        else
            VEH.paintGlowOff()
        end
    end

    -- Safe exit: brake the car, do not anchor it. Anchoring broke re-entry, so
    -- the car keeps normal physics and only its velocity is held at zero for a
    -- short window; the sim gets neutral input meanwhile.
    local function vehStopNow(chassis, seconds)
        if not (chassis and chassis:IsA("BasePart")) then return end
        local now = os.clock()
        local fz = VEH.freeze
        if not fz or fz.part ~= chassis then
            fz = { part = chassis }
            VEH.freeze = fz
        end
        fz.stopAt = math.max(fz.stopAt or 0, now + (seconds or 1.5))
        pcall(function()
            chassis.AssemblyLinearVelocity = Vector3.zero
            chassis.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    VEH.stopNow = vehStopNow

    -- F / E / gamepad Y: the game reads the exit input at priority 3000, so the
    -- car is already stopped by the time its handler reads the speed.
    local function vehBindExit()
        if VEH.exitBound then return end
        VEH.exitBound = true
        pcall(function()
            ContextActionService:BindActionAtPriority("ZexSafeExit", function(_, state)
                if state == Enum.UserInputState.Begin and CFG.VehSafeExit then
                    local seat = vehSeat()
                    if seat then vehStopNow(vehChassis(seat), 2.0) end
                end
                return Enum.ContextActionResult.Pass
            end, false, 4000, Enum.KeyCode.F, Enum.KeyCode.E, Enum.KeyCode.ButtonY)
        end)
    end
    vehBindExit()

    local function vehBase(state)
        local base = VEH.base[state]
        if base then return base end
        if type(state.p) ~= "table" then return nil end
        base = {
            vTop = state.p.vTop,
            grip = state.p.grip,
            steerRate = state.p.steerRate,
            a0 = state.p.a0,
            zeta = state.p.zeta,
            lock = state.p.lock,
        }
        VEH.base[state] = base
        return base
    end

    local function vehApply(state)
        local base = vehBase(state)
        if not base then return end
        local p = state.p
        p.vTop, p.grip, p.steerRate, p.a0, p.zeta, p.lock = base.vTop, base.grip, base.steerRate, base.a0, base.zeta, base.lock

        local model = vehLocalModel()
        if not model or not state.chassis or not state.chassis:IsDescendantOf(model) then return end

        local mult = math.clamp(tonumber(CFG.VehSpeedMult) or 1, 1, 10)
        local extra = math.clamp(tonumber(CFG.VehExtraSpeed) or 0, 0, 60)
        local gripMult = math.clamp(tonumber(CFG.VehGrip) or 1, 1, 8)
        local top = base.vTop or 0

        -- vTop/a0 drive the forward force only; reverse is handled after step()
        local wanted = top * mult + extra
        if CFG.VehSpeedBoost then wanted = wanted * 1.3 + 4 end
        -- hard ceiling: stock + 60 studs/s. Anything above gets flagged.
        p.vTop = math.min(wanted, top + 60)
        local gain = math.max(0, p.vTop - top)
        p.a0 = (base.a0 or 0) * (1 + gain / math.max(80, top) * 0.9)
        if CFG.VehSpeedBoost then p.a0 = p.a0 * 1.45 end

        if gripMult > 1 then
            p.grip = (base.grip or 0) * gripMult
        end

        if CFG.VehHandling then
            p.steerRate = (base.steerRate or 0) * 2.0
            p.lock = (base.lock or 0) * 1.12
            p.grip = (p.grip or base.grip or 0) * 1.15
        end

        -- tire friction limit follows grip; without this the friction cap stays stock
        if p.grip then p.mu = p.grip / 60 end
    end

    local function vehInstall()
        if VEH.orig then return end
        if type(CarPhysicsMod) ~= "table" or type(CarPhysicsMod.step) ~= "function" then return end
        VEH.orig = CarPhysicsMod.step
        CarPhysicsMod.step = function(self, dt, input)
            -- Safe Exit brake window: feed the sim neutral input so it does not
            -- fight the stop (throttle 0, steering 0, handbrake on)
            local fz = VEH.freeze
            local eff = input
            if fz and input and fz.part and self.chassis == fz.part then
                eff = {}
                for k, v in pairs(input) do eff[k] = v end
                eff.throttle = 0
                eff.steer = 0
                eff.handbrake = true
            end
            vehApply(self)
            local result = VEH.orig(self, dt, eff)

            -- reverse is hardcoded to a 32 stud/s curve inside step(); add force after
            if CFG.VehFastReverse and input and (tonumber(input.throttle) or 0) < -0.05 then
                pcall(function()
                    local model = vehLocalModel()
                    if not model or self.model ~= model then return end
                    local chassis, vforce = self.chassis, self.vforce
                    if not chassis or not vforce then return end
                    local look = chassis.CFrame.LookVector
                    local rev = -chassis.AssemblyLinearVelocity:Dot(look)
                    local push = math.clamp(110 - rev, 0, 60)
                    if push > 0 then
                        vforce.Force = vforce.Force + (-look) * (chassis.AssemblyMass * push * 2.0)
                    end
                end)
            end

            return result
        end
    end
    vehInstall()

    function VEH.step(dt)
        local now = os.clock()
        local seat, hum = vehSeat()
        local car = seat and seat:FindFirstAncestorOfClass("Model")
        local chassis = car and car:FindFirstChild("Chassis")
        local prev = VEH.seat

        -- re-entering the car cancels any leftover brake window
        if seat and prev ~= seat and VEH.freeze and VEH.freeze.part == chassis then
            VEH.freeze = nil
        end

        if prev ~= seat then
            if VEH.promptConn then
                pcall(function() VEH.promptConn:Disconnect() end)
                VEH.promptConn = nil
            end
            -- brake on any exit path (F, E prompt, death, seat clear)
            if prev and CFG.VehSafeExit then
                vehStopNow(vehChassis(prev), 2.0)
            end
            VEH.seat = seat
            VEH.lastHud = 0
        end

        if CFG.VehSafeExit and seat and hum and hum.Health <= 0 and not VEH.freeze then
            vehStopNow(vehChassis(seat), 2.0)
        end

        -- the Get Out prompt runs exitCar in a separate thread; brake there too
        if seat and not VEH.promptConn then
            local prompt = car and car:FindFirstChild("RRGetOut", true)
            if prompt and prompt:IsA("ProximityPrompt") then
                VEH.promptConn = prompt.Triggered:Connect(function()
                    if CFG.VehSafeExit then
                        local s = vehSeat()
                        if s then vehStopNow(vehChassis(s), 2.0) end
                    end
                end)
            end
        end

        local fz = VEH.freeze
        if fz then
            local part = fz.part
            if part and part.Parent then
                if os.clock() < fz.stopAt then
                    pcall(function()
                        -- brake only, never anchor or lock the CFrame: the car stays
                        -- a normal object and can be entered again right away
                        part.AssemblyLinearVelocity = Vector3.zero
                        part.AssemblyAngularVelocity = Vector3.zero
                    end)
                else
                    VEH.freeze = nil
                end
            else
                VEH.freeze = nil
            end
        end

        -- paint follows the car you entered and stays on it after you get out
        local paint = VEH.paint
        if not CFG.VehPaint then
            if paint.model then VEH.paintClear() end
        else
            if car and car ~= paint.model then
                VEH.paintClear()
                paint.model = car
                paint.at = 0
            end
            local target = paint.model
            if target and not target.Parent then
                VEH.paintClear()
                target = nil
            end
            if target and now - (paint.at or 0) > 0.25 then
                paint.at = now
                pcall(VEH.paintApply, target)
            end
        end

        -- neon pulse: brightness rides a slow sine so the underglow breathes
        local g = paint.glow
        if g and g.lights then
            local base = (g.base or 0) * (0.82 + 0.18 * math.sin(now * 5))
            for i = 1, #g.lights do
                local l = g.lights[i]
                if l.Parent then
                    l.Brightness = base
                    l.Color = g.color or CFG.VehPaintColor
                end
            end
        end
    end

    local function vehTrimName(name)
        local s = tostring(name or "?")
        local ok, n = pcall(function() return utf8.len(s) end)
        if ok and n and n > 24 then
            local cut = utf8.offset(s, 24)
            if cut then return s:sub(1, cut - 1) .. "..." end
        end
        if #s > 24 then return s:sub(1, 22) .. "..." end
        return s
    end

    function VEH.hud(now)
        local label = VEH.hudLabel
        if not label then return end
        if now - (VEH.lastHud or 0) < 0.3 then return end
        VEH.lastHud = now

        local text
        local seat = vehSeat()
        if not seat then
            text = "Car: none"
        else
            local car = seat:FindFirstAncestorOfClass("Model")
            local chassis = car and car:FindFirstChild("Chassis")
            local speed = 0
            if chassis and chassis:IsA("BasePart") then
                speed = math.floor(chassis.AssemblyLinearVelocity.Magnitude / 0.992)
            end

            local active = {}
            if CFG.VehSpeedBoost then active[#active + 1] = "boost" end
            if (tonumber(CFG.VehSpeedMult) or 1) > 1 then active[#active + 1] = "x" .. tostring(CFG.VehSpeedMult) end
            if (tonumber(CFG.VehExtraSpeed) or 0) > 0 then active[#active + 1] = "+" .. tostring(CFG.VehExtraSpeed) end
            if CFG.VehHandling then active[#active + 1] = "handling" end
            if (tonumber(CFG.VehGrip) or 1) > 1 then active[#active + 1] = "grip x" .. tostring(CFG.VehGrip) end
            if CFG.VehFastReverse then active[#active + 1] = "reverse" end

            -- two lines so the mod list never pushes the name off the panel
            text = string.format("Car: %s\n%d km/h", vehTrimName(car and car.Name), speed)
            if #active > 0 then text = text .. " · " .. table.concat(active, " + ") end
        end

        if text ~= VEH.lastText or label.Text ~= text then
            VEH.lastText = text
            label:SetText(text)
        end
    end

    function VEH.destroy()
        if VEH.orig and CarPhysicsMod then
            pcall(function() CarPhysicsMod.step = VEH.orig end)
        end
        pcall(function() ContextActionService:UnbindAction("ZexSafeExit") end)
        if VEH.promptConn then pcall(function() VEH.promptConn:Disconnect() end); VEH.promptConn = nil end
        if VEH.paint then
            pcall(VEH.paintClear)
            VEH.paint = { model = nil, saved = {}, at = 0 }
        end
        VEH.exitBound = nil
        VEH.orig = nil
        VEH.seat = nil
        VEH.freeze = nil
        VEH.lastText = nil
        VEH.base = setmetatable({}, { __mode = "k" })
    end
end

-- ============================================================
-- MAIN RENDER LOOP (OPTIMIZED - SINGLE RUN.Stepped)
-- ============================================================
local ESP_WAS_ON = false
local ESP_SCRUB_AT = 0
local SILENT_KEY_WAS = false
local ESP_RENDER_CONN = RunService.RenderStepped:Connect(function(dt)
    CAM_FRAME = Workspace.CurrentCamera
    VIS.budget = VIS.perFrame
    if ESP_GUI then setEnabled(ESP_GUI, CFG.EspEnabled) end
    if os.clock() - ESP_SCRUB_AT > 1 then
        -- foreign ZEX_ESP guis come from a previous execution; keep them dark
        ESP_SCRUB_AT = os.clock()
        local parent = (gethui and gethui()) or CoreGui
        for _, sg in ipairs(parent:GetChildren()) do
            if sg:IsA("ScreenGui") and (sg.Name == "ZEX_ESP" or sg.Name == "ZEX_OVERLAY") and sg ~= ESP_GUI and sg ~= OVERLAY_GUI and sg.Enabled then
                sg.Enabled = false
            end
        end
    end
    if CFG.SilentUseFOV then
        SILENT_KEY_WAS = false
        if SILENT_TARGET then SILENT_TARGET = nil; hideSilentLine() end
    else
        local held = (not UserInputService:GetFocusedTextBox()) and keyHeldValue(liveKey(CFG.SilentTargetKey, "SilentTargetKey") or "G") or false
        local liveName = keyName(liveKey(CFG.SilentTargetKey, "SilentTargetKey"))
        if liveName ~= "" and liveName ~= CFG.SilentTargetKey then CFG.SilentTargetKey = liveName end
        if held and not SILENT_KEY_WAS then
            selectSilentTarget()
        elseif not held and SILENT_KEY_WAS and not CFG.SilentTargetToggle then
            -- hold mode: release drops the lock
            SILENT_TARGET = nil
            hideSilentLine()
        end
        SILENT_KEY_WAS = held
    end
    updateSilentTargetVisual()
    if CFG.EspEnabled then
        ESP_WAS_ON = true
        for _, player in ipairs(Players:GetPlayers()) do if player ~= LocalPlayer then updateEsp(player, dt) end end
    elseif ESP_WAS_ON then
        -- one cleanup pass on the off edge; nothing may stay on screen
        ESP_WAS_ON = false
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local e = ESP_CACHE[player]
                if e then hideEsp(e) end
                updateChams(player)
            end
        end
        for player in pairs(CHAMS) do updateChams(player) end
    end
    aimbotStep(dt)
    AIMBOT.autoStep(dt)
    AIMBOT.rapidStep()
    triggerStep()
    FLY.step()
    spinStep(dt)
    updateFovCircle()
    HIT.step(dt)
    GUN.step(dt)
    selfChamsStep()
    lightApply()
    postApply()
    bulletStep()
    RADAR.step(dt)
    VEH.step(dt)
    VEH.hud(os.clock())
end)
GENV.__ZEX_RENDER_CONN = ESP_RENDER_CONN
GENV.__ZEX_RADAR = RADAR
GENV.__ZEX_VEH = VEH

-- Player cleanup
Players.PlayerRemoving:Connect(function(player) destroyEsp(player) end)
Players.PlayerAdded:Connect(function(player)
    -- force a fresh label set on the current GUI for joins and respawns
    VIS.cache[player] = nil
    if ESP_CACHE[player] then destroyEsp(player) end
end)

-- Unload
Library:OnUnload(function()
    if GunFeel and ORIGINAL_CAST then pcall(function() GunFeel.castPellet = ORIGINAL_CAST end) end
    if GunFeel and RECOIL_ORIG.recoilStep then pcall(function() GunFeel.recoilStep = RECOIL_ORIG.recoilStep end) end
    if GunFeel and RECOIL_ORIG.recoilShot then pcall(function() GunFeel.recoilShot = RECOIL_ORIG.recoilShot end) end
    if GunFeel and RECOIL_ORIG.kickShot then pcall(function() GunFeel.kickShot = RECOIL_ORIG.kickShot end) end
    FLY.stop()
    spinRelease()
    lightRestore()
    postCleanup()
    for player in pairs(ESP_CACHE) do destroyEsp(player) end
    for player in pairs(CHAMS) do destroyChams(player) end
    if SELF.hl then pcall(function() SELF.hl:Destroy() end); SELF.hl = nil end
    if HIT.marker then for i = 1, #HIT.marker do pcall(function() HIT.marker[i]:Destroy() end) end; HIT.marker = nil end
    if HIT.overlay then pcall(function() HIT.overlay:Destroy() end); HIT.overlay, HIT.overlayGrad = nil, nil end
    for i = 1, #HIT.sounds do pcall(function() HIT.sounds[i]:Destroy() end) end
    HIT.sounds = {}
    pcall(GUN.restore)
    if BULLET.destroy then BULLET.destroy() end
    if ESP_GUI then pcall(function() ESP_GUI:Destroy() end); ESP_GUI = nil end
    if OVERLAY_GUI then pcall(function() OVERLAY_GUI:Destroy() end); OVERLAY_GUI = nil end
    if ESP_RENDER_CONN then pcall(function() ESP_RENDER_CONN:Disconnect() end); ESP_RENDER_CONN = nil end
    if GENV.__ZEX_LOOT_CONN then pcall(function() GENV.__ZEX_LOOT_CONN:Disconnect() end); GENV.__ZEX_LOOT_CONN = nil end
    if GENV.__ZEX_STEAL_CONN then pcall(function() GENV.__ZEX_STEAL_CONN:Disconnect() end); GENV.__ZEX_STEAL_CONN = nil end
    if GENV.__ZEX_HIT_CONN then pcall(function() GENV.__ZEX_HIT_CONN:Disconnect() end); GENV.__ZEX_HIT_CONN = nil end
    for _, sg in ipairs(((gethui and gethui()) or CoreGui):GetChildren()) do
        if sg:IsA("ScreenGui") and sg.Name == "ZEX_LOOT_ESP" then pcall(function() sg:Destroy() end) end
    end
    if GENV.__ZEX_LOOT and GENV.__ZEX_LOOT.state then GENV.__ZEX_LOOT.state.enabled = false end
    if FOV_CIRCLE then pcall(function() FOV_CIRCLE:Destroy() end); FOV_CIRCLE = nil end
    if AIM_CIRCLE then pcall(function() AIM_CIRCLE:Destroy() end); AIM_CIRCLE = nil end
    if RADAR then RADAR.destroy() end
    if VEH then VEH.destroy() end
    if AIMBOT and AIMBOT.rapidRestore then AIMBOT.rapidRestore() end
    if POTATO.on then potatoRestore() end
    print("[Zex Hub] Unloaded cleanly")
end)

-- ============================================================
-- UI TABS
-- ============================================================
local Tabs = {
    Aim = Window:AddTab("Aim", "target"),
    Visuals = Window:AddTab("Visuals", "eye"),
    Player = Window:AddTab("Player", "user"),
    Vehicles = Window:AddTab("Vehicles", "car"),
    World = Window:AddTab("World", "globe"),
    Extra = Window:AddTab("Extra", "zap"),
    Whitelist = Window:AddTab("Whitelist", "shield"),
    Settings = Window:AddTab("Settings", "settings"),
}

-- ============================================================
-- AIM TAB
-- ============================================================
-- Silent Aim Section
local SilentSec = Tabs.Aim:AddLeftGroupbox("Silent Aim")
SilentSec:AddToggle("SilentEnabled", { Text = "Enabled", Default = CFG.SilentEnabled, Callback = function(v) CFG.SilentEnabled = v; if v then CFG.AimBotEnabled = false; Toggles.AimBotEnabled:SetValue(false) end end })
SilentSec:AddToggle("SilentCircle", { Text = "FOV Circle", Default = CFG.SilentCircle, Callback = function(v) CFG.SilentCircle = v end })
SilentSec:AddToggle("SilentVisible", { Text = "Visible Only", Default = CFG.SilentVisible, Callback = function(v) CFG.SilentVisible = v end })
SilentSec:AddToggle("SilentTeamCheck", { Text = "Team Check", Default = CFG.SilentTeamCheck, Callback = function(v) CFG.SilentTeamCheck = v end })
SilentSec:AddDropdown("SilentPart", { Text = "Hit Part", Values = AIM_PART_ORDER, Default = aimPartDefault(CFG.SilentPart), Callback = function(v) CFG.SilentPart = v end })
SilentSec:AddSlider("SilentFOV", { Text = "FOV", Default = CFG.SilentFOV, Min = 0, Max = 360, Rounding = 0, Callback = function(v) CFG.SilentFOV = v end })
SilentSec:AddSlider("SilentPredict", { Text = "Prediction", Default = CFG.SilentPredict, Min = 0, Max = 0.5, Rounding = 3, Callback = function(v) CFG.SilentPredict = v end })
SilentSec:AddSlider("SilentHitChance", { Text = "Hit Chance %", Default = CFG.SilentHitChance, Min = 0, Max = 100, Rounding = 0, Callback = function(v) CFG.SilentHitChance = v end })
SilentSec:AddSlider("SilentMaxDist", { Text = "Max Distance (0=unlimited)", Default = CFG.SilentMaxDist, Min = 0, Max = 5000, Rounding = 0, Callback = function(v) CFG.SilentMaxDist = v end })
SilentSec:AddLabel("Keybind"):AddKeyPicker("SilentKey", { Default = "LeftAlt", Text = "Silent Aim Key", Callback = function(v) local n = keyName(v); if n ~= "" then CFG.SilentKey = n end end })
SilentSec:AddToggle("SilentUseFOV", { Text = "Use FOV", Default = CFG.SilentUseFOV, Tooltip = "On: FOV sweep. Off: locked target only", Callback = function(v) CFG.SilentUseFOV = v; CFG.SilentTargetMode = not v; if v then SILENT_TARGET = nil; hideSilentLine() end; cfgSave() end })
SilentSec:AddLabel("Target keybind"):AddKeyPicker("SilentTargetKey", { Default = "G", Text = "Lock / unlock target", Callback = function(v) local n = keyName(v); if n ~= "" then CFG.SilentTargetKey = n end end })
SilentSec:AddToggle("SilentTargetToggle", { Text = "Toggle mode", Default = CFG.SilentTargetToggle, Tooltip = "On: tap to lock. Off: hold to lock", Callback = function(v) CFG.SilentTargetToggle = v end })
SilentSec:AddSlider("SilentTargetRadius", { Text = "Select radius (px)", Default = CFG.SilentTargetRadius, Min = 20, Max = 1200, Rounding = 0, Callback = function(v) CFG.SilentTargetRadius = v end })
SilentSec:AddToggle("SilentTargetLine", { Text = "Target dot", Default = CFG.SilentTargetLine, Tooltip = "Rainbow dot above the locked player's head", Callback = function(v) CFG.SilentTargetLine = v; if not v then hideSilentLine() end end })
SilentSec:AddSlider("SilentDotSize", { Text = "Dot size", Default = CFG.SilentDotSize, Min = 6, Max = 22, Rounding = 0, Callback = function(v) CFG.SilentDotSize = v end })

-- Role filter shared by every aim feature. Empty = all roles.
SilentSec:AddDropdown("TargetRoles", {
    Text = "Target Roles",
    Values = { "Civilians", "Criminals", "Police" },
    Multi = true,
    Default = CFG.TargetRoles,
    Tooltip = "Roles every aim feature may target. Nothing selected = all roles.",
    Callback = function(selection)
        local out, seen = {}, {}
        local function push(v)
            if type(v) ~= "string" or seen[v] then return end
            if v == "Civilians" or v == "Criminals" or v == "Police" then
                seen[v] = true
                out[#out + 1] = v
            end
        end
        if type(selection) == "table" then
            if #selection > 0 then
                for _, v in ipairs(selection) do push(v) end
            else
                for k, on in pairs(selection) do if on then push(k) end end
            end
        elseif type(selection) == "string" then
            push(selection)
        end
        CFG.TargetRoles = out
        cfgSave()
    end,
})
SilentSec:AddToggle("IgnoreDowned", {
    Text = "Ignore Downed",
    Default = CFG.IgnoreDowned,
    Tooltip = "Skips knocked, arrested and surrendered players. Standing targets are always picked first.",
    Callback = function(v) CFG.IgnoreDowned = v; cfgSave() end,
})

-- Aimbot Section
local AimSec = Tabs.Aim:AddRightGroupbox("Aimbot (Mouse)")
AimSec:AddToggle("AimBotEnabled", { Text = "Enabled", Default = CFG.AimBotEnabled, Callback = function(v) CFG.AimBotEnabled = v; if v then CFG.SilentEnabled = false; Toggles.SilentEnabled:SetValue(false) end end })
AimSec:AddToggle("AimBotCircle", { Text = "FOV Circle", Default = CFG.AimBotCircle, Callback = function(v) CFG.AimBotCircle = v end })
AimSec:AddToggle("AimBotVisible", { Text = "Visible Only", Default = CFG.AimBotVisible, Callback = function(v) CFG.AimBotVisible = v end })
AimSec:AddToggle("AimBotTeam", { Text = "Team Check", Default = CFG.AimBotTeam, Callback = function(v) CFG.AimBotTeam = v end })
AimSec:AddToggle("AimBotMenuPause", { Text = "Pause in Menu", Default = CFG.AimBotMenuPause, Callback = function(v) CFG.AimBotMenuPause = v end })
AimSec:AddDropdown("AimBotPart", { Text = "Hit Part", Values = AIM_PART_ORDER, Default = aimPartDefault(CFG.AimBotPart), Callback = function(v) CFG.AimBotPart = v end })
AimSec:AddSlider("AimBotFOV", { Text = "FOV", Default = CFG.AimBotFOV, Min = 0, Max = 350, Rounding = 0, Callback = function(v) CFG.AimBotFOV = v end })
AimSec:AddSlider("AimBotSmooth", { Text = "Smoothing", Default = CFG.AimBotSmooth, Min = 1, Max = 100, Rounding = 0, Callback = function(v) CFG.AimBotSmooth = v end })
AimSec:AddSlider("AimBotPredict", { Text = "Prediction", Default = CFG.AimBotPredict, Min = 0, Max = 0.5, Rounding = 3, Callback = function(v) CFG.AimBotPredict = v end })
AimSec:AddSlider("AimBotStrength", { Text = "Max Step", Default = CFG.AimBotStrength, Min = 40, Max = 900, Rounding = 0, Callback = function(v) CFG.AimBotStrength = v end })
AimSec:AddSlider("AimBotMaxDist", { Text = "Max Distance (0=inf)", Default = CFG.AimBotMaxDist, Min = 0, Max = 5000, Rounding = 0, Callback = function(v) CFG.AimBotMaxDist = v end })
AimSec:AddLabel("Keybind"):AddKeyPicker("AimBotKey", { Default = "Q", Text = "Aimbot Key", Callback = function(v) local n = keyName(v); if n ~= "" then CFG.AimBotKey = n end end })
AimSec:AddToggle("AimBotKeyHold", { Text = "Hold Mode", Default = CFG.AimBotKeyHold, Callback = function(v) CFG.AimBotKeyHold = v end })

-- keep every key picker showing the key that is actually stored in config
do
local function syncKeyPicker(id, stored)
    pcall(function()
        local kp = Options and Options[id]
        if kp and kp.SetValue and type(stored) == "string" and stored ~= "" then
            kp:SetValue({ stored })
        end
    end)
end
syncKeyPicker("SilentTargetKey", CFG.SilentTargetKey)
syncKeyPicker("AimBotKey", CFG.AimBotKey)
syncKeyPicker("SilentKey", CFG.SilentKey)
end

-- Triggerbot Section
local TrigSec = Tabs.Aim:AddLeftGroupbox("Triggerbot")
TrigSec:AddToggle("TrigEnabled", { Text = "Enabled", Default = CFG.TrigEnabled, Callback = function(v) CFG.TrigEnabled = v end })
TrigSec:AddToggle("TrigUseFov", { Text = "Use Aimbot FOV", Default = CFG.TrigUseFov, Callback = function(v) CFG.TrigUseFov = v end })
TrigSec:AddToggle("TrigWall", { Text = "Wall Check", Default = CFG.TrigWall, Callback = function(v) CFG.TrigWall = v end })
TrigSec:AddToggle("TrigTeam", { Text = "Team Check", Default = CFG.TrigTeam, Callback = function(v) CFG.TrigTeam = v end })
TrigSec:AddDropdown("TrigPart", { Text = "Hit Part", Values = AIM_PART_ORDER, Default = aimPartDefault(CFG.TrigPart), Callback = function(v) CFG.TrigPart = v end })
TrigSec:AddSlider("TrigReaction", { Text = "Reaction Time", Default = CFG.TrigReaction, Min = 0, Max = 0.5, Rounding = 3, Callback = function(v) CFG.TrigReaction = v end })
TrigSec:AddSlider("TrigDelay", { Text = "Click Delay", Default = CFG.TrigDelay, Min = 0.03, Max = 1, Rounding = 3, Callback = function(v) CFG.TrigDelay = v end })

-- Gun Mods Section
local GunSec = Tabs.Aim:AddRightGroupbox("Gun Mods")
GunSec:AddToggle("NoRecoil", { Text = "No Recoil", Default = CFG.NoRecoil, Callback = function(v) CFG.NoRecoil = v end })
GunSec:AddToggle("NoCameraKick", { Text = "No Camera Kick", Default = CFG.NoCameraKick, Callback = function(v) CFG.NoCameraKick = v end })
GunSec:AddToggle("NoSpread", { Text = "No Spread", Default = CFG.NoSpread, Callback = function(v) CFG.NoSpread = v end })
GunSec:AddToggle("RapidFireEnabled", { Text = "Rapid Fire", Default = CFG.RapidFireEnabled, Callback = function(v) CFG.RapidFireEnabled = v; cfgSave() end })
GunSec:AddSlider("RapidFireScale", { Text = "Cooldown % (100 = stock)", Default = math.floor((CFG.RapidFireScale or 0.7) * 100 + 0.5), Min = 30, Max = 100, Rounding = 0, Callback = function(v) CFG.RapidFireScale = math.clamp(v, 30, 100) / 100; cfgSave() end })
GunSec:AddLabel("Applies to the equipped weapon only. Too low a cooldown makes the server drop shots.")

-- ============================================================
-- VISUALS TAB
-- ============================================================
-- ESP Section
local EspSec = Tabs.Visuals:AddLeftGroupbox("ESP")
EspSec:AddToggle("EspEnabled", { Text = "Enabled", Default = CFG.EspEnabled, Callback = function(v) CFG.EspEnabled = v end })
EspSec:AddToggle("EspBox", { Text = "Box", Default = CFG.EspBox, Callback = function(v) CFG.EspBox = v end })
EspSec:AddDropdown("EspBoxStyle", { Text = "Box Style", Values = { "Corner", "Full", "Rounded" }, Default = 1, Callback = function(v) CFG.EspBoxStyle = v end })
EspSec:AddToggle("EspBoxOutline", { Text = "Box Outline", Default = CFG.EspBoxOutline, Callback = function(v) CFG.EspBoxOutline = v end })
EspSec:AddToggle("EspBoxFill", { Text = "Box Fill", Default = CFG.EspBoxFill, Callback = function(v) CFG.EspBoxFill = v end })
EspSec:AddSlider("EspBoxFillAlpha", { Text = "Fill Transparency", Default = CFG.EspBoxFillAlpha, Min = 0.4, Max = 0.96, Rounding = 2, Callback = function(v) CFG.EspBoxFillAlpha = v end })
EspSec:AddToggle("EspHealth", { Text = "Health Bar", Default = CFG.EspHealth, Callback = function(v) CFG.EspHealth = v end })
EspSec:AddToggle("EspHealthText", { Text = "Health Text", Default = CFG.EspHealthText, Callback = function(v) CFG.EspHealthText = v end })
EspSec:AddToggle("EspName", { Text = "Names", Default = CFG.EspName, Callback = function(v) CFG.EspName = v end })
EspSec:AddToggle("EspDistance", { Text = "Distance", Default = CFG.EspDistance, Callback = function(v) CFG.EspDistance = v end })
EspSec:AddToggle("EspRoleTag", { Text = "Role Tag", Default = CFG.EspRoleTag, Callback = function(v) CFG.EspRoleTag = v end })
EspSec:AddToggle("EspWeaponIcon", { Text = "Weapon Icon", Default = CFG.EspWeaponIcon, Callback = function(v) CFG.EspWeaponIcon = v end })
EspSec:AddToggle("EspWeaponText", { Text = "Weapon Name", Default = CFG.EspWeaponText, Callback = function(v) CFG.EspWeaponText = v end })
EspSec:AddToggle("EspSkeleton", { Text = "Skeleton", Default = CFG.EspSkeleton, Callback = function(v) CFG.EspSkeleton = v end })
EspSec:AddToggle("EspHeadDot", { Text = "Head Dot", Default = CFG.EspHeadDot, Callback = function(v) CFG.EspHeadDot = v end })
EspSec:AddToggle("EspSnaplines", { Text = "Snaplines", Default = CFG.EspSnaplines, Callback = function(v) CFG.EspSnaplines = v end })
EspSec:AddDropdown("EspSnapOrigin", { Text = "Snapline Origin", Values = { "Bottom", "Center", "Top" }, Default = 1, Callback = function(v) CFG.EspSnapOrigin = v end })
EspSec:AddToggle("EspOOFArrows", { Text = "Off-Screen Arrows", Default = CFG.EspOOFArrows, Callback = function(v) CFG.EspOOFArrows = v end })
EspSec:AddSlider("EspOOFRadius", { Text = "Arrow Radius (px)", Default = CFG.EspOOFRadius, Min = 80, Max = 420, Rounding = 0, Callback = function(v) CFG.EspOOFRadius = v end })
EspSec:AddToggle("EspRoleColors", { Text = "Team / Role Colors", Default = CFG.EspRoleColors, Callback = function(v) CFG.EspRoleColors = v end })
EspSec:AddDropdown("EspRoleFilter", { Text = "Team Filter", Values = { "All", "Criminals", "Police", "Civilians" }, Default = 1, Callback = function(v) CFG.EspRoleFilter = v end })
EspSec:AddToggle("EspChams", { Text = "Chams", Default = CFG.EspChams, Callback = function(v) CFG.EspChams = v end })
EspSec:AddToggle("EspChamsOutline", { Text = "Chams Outline", Default = CFG.EspChamsOutline, Callback = function(v) CFG.EspChamsOutline = v end })
EspSec:AddSlider("EspMaxDist", { Text = "Max Distance (0 = inf)", Default = CFG.EspMaxDist, Min = 0, Max = 2500, Rounding = 0, Callback = function(v) CFG.EspMaxDist = v end })
-- ESP Colors
local EspColorsSec = Tabs.Visuals:AddRightGroupbox("ESP Colors")
EspColorsSec:AddLabel("Box Color"):AddColorPicker("EspBoxColor", { Default = CFG.EspBoxColor, Title = "Box Color", Callback = function(v) CFG.EspBoxColor = v end })
EspColorsSec:AddLabel("Name Color"):AddColorPicker("EspNameColor", { Default = CFG.EspNameColor, Title = "Name Color", Callback = function(v) CFG.EspNameColor = v end })
EspColorsSec:AddLabel("Skeleton Color"):AddColorPicker("EspSkellyColor", { Default = CFG.EspSkellyColor, Title = "Skeleton Color", Callback = function(v) CFG.EspSkellyColor = v end })
EspColorsSec:AddLabel("Health High"):AddColorPicker("EspHealthHigh", { Default = CFG.EspHealthHigh, Title = "Health High", Callback = function(v) CFG.EspHealthHigh = v end })
EspColorsSec:AddLabel("Health Mid"):AddColorPicker("EspHealthMid", { Default = CFG.EspHealthMid, Title = "Health Mid", Callback = function(v) CFG.EspHealthMid = v end })
EspColorsSec:AddLabel("Health Low"):AddColorPicker("EspHealthLow", { Default = CFG.EspHealthLow, Title = "Health Low", Callback = function(v) CFG.EspHealthLow = v end })
EspColorsSec:AddLabel("Chams Visible"):AddColorPicker("EspChamsVisible", { Default = CFG.EspChamsVisible, Title = "Chams Visible", Callback = function(v) CFG.EspChamsVisible = v end })
EspColorsSec:AddLabel("Chams Hidden"):AddColorPicker("EspChamsHidden", { Default = CFG.EspChamsHidden, Title = "Chams Hidden", Callback = function(v) CFG.EspChamsHidden = v end })
EspColorsSec:AddLabel("Police Color"):AddColorPicker("EspRolePolice", { Default = CFG.EspRolePolice, Title = "Police Color", Callback = function(v) CFG.EspRolePolice = v end })
EspColorsSec:AddLabel("Criminal Color"):AddColorPicker("EspRoleCriminal", { Default = CFG.EspRoleCriminal, Title = "Criminal Color", Callback = function(v) CFG.EspRoleCriminal = v end })
EspColorsSec:AddLabel("Civilian Color"):AddColorPicker("EspRoleCivilian", { Default = CFG.EspRoleCivilian, Title = "Civilian Color", Callback = function(v) CFG.EspRoleCivilian = v end })
EspColorsSec:AddSlider("EspChamsVisAlpha", { Text = "Visible Alpha", Default = CFG.EspChamsVisAlpha, Min = 0, Max = 0.95, Rounding = 2, Callback = function(v) CFG.EspChamsVisAlpha = v end })
EspColorsSec:AddSlider("EspChamsHideAlpha", { Text = "Hidden Alpha", Default = CFG.EspChamsHideAlpha, Min = 0, Max = 0.95, Rounding = 2, Callback = function(v) CFG.EspChamsHideAlpha = v end })

-- FOV Rings
-- FOV presets: gradient endpoints (line color 1/2, fill color 1/2)
do
local FOV_PRESETS = {
    Cyan    = { Color3.fromRGB(0, 229, 255),  Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 229, 255),  Color3.fromRGB(160, 245, 255) },
    Emerald = { Color3.fromRGB(0, 255, 170),  Color3.fromRGB(120, 255, 140), Color3.fromRGB(0, 255, 170),  Color3.fromRGB(160, 255, 200) },
    Crimson = { Color3.fromRGB(255, 60, 90),  Color3.fromRGB(255, 170, 180), Color3.fromRGB(255, 60, 90),  Color3.fromRGB(255, 190, 200) },
    Violet  = { Color3.fromRGB(170, 110, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 110, 255), Color3.fromRGB(220, 200, 255) },
    Mono    = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 150), Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 200, 200) },
    Amber   = { Color3.fromRGB(255, 190, 60),  Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 190, 60),  Color3.fromRGB(255, 230, 170) },
}

local function applyFovPreset(name)
    local preset = FOV_PRESETS[name]
    if not preset then return end
    CFG.FovColor1, CFG.FovColor2 = preset[1], preset[2]
    CFG.FovFillColor1, CFG.FovFillColor2 = preset[3], preset[4]
end

local FovSec = Tabs.Visuals:AddLeftGroupbox("FOV Rings")
FovSec:AddToggle("FovEnabled", { Text = "Enabled", Default = CFG.FovEnabled, Callback = function(v) CFG.FovEnabled = v end })
FovSec:AddDropdown("FovMethod", { Text = "Shape", Values = { "Circle", "Square" }, Default = 1, Callback = function(v) CFG.FovMethod = v end })
FovSec:AddToggle("FovSpin", { Text = "Spin", Default = CFG.FovSpin, Callback = function(v) CFG.FovSpin = v end })
FovSec:AddSlider("FovSpinSpeed", { Text = "Spin Speed", Default = CFG.FovSpinSpeed, Min = 0, Max = 360, Rounding = 0, Callback = function(v) CFG.FovSpinSpeed = v end })
FovSec:AddSlider("FovThickness", { Text = "Thickness", Default = CFG.FovThickness, Min = 1, Max = 10, Rounding = 0, Callback = function(v) CFG.FovThickness = v end })
FovSec:AddSlider("FovBaseRotation", { Text = "Base Rotation", Default = CFG.FovBaseRotation, Min = 0, Max = 360, Rounding = 0, Callback = function(v) CFG.FovBaseRotation = v end })
FovSec:AddToggle("FovFill", { Text = "Fill", Default = CFG.FovFill, Callback = function(v) CFG.FovFill = v end })
FovSec:AddSlider("FovFillTransparency", { Text = "Fill Transparency", Default = CFG.FovFillTransparency, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.FovFillTransparency = v end })
FovSec:AddSlider("FovFillRotate", { Text = "Fill Rotation", Default = CFG.FovFillRotate, Min = 0, Max = 360, Rounding = 0, Callback = function(v) CFG.FovFillRotate = v end })
FovSec:AddToggle("FovOutline", { Text = "Outline", Default = CFG.FovOutline, Callback = function(v) CFG.FovOutline = v end })
FovSec:AddSlider("FovOutlineThickness", { Text = "Outline Thickness", Default = CFG.FovOutlineThickness, Min = 1, Max = 8, Rounding = 0, Callback = function(v) CFG.FovOutlineThickness = v end })
FovSec:AddSlider("FovOutlineRotation", { Text = "Outline Rotation", Default = CFG.FovOutlineRotation, Min = 0, Max = 360, Rounding = 0, Callback = function(v) CFG.FovOutlineRotation = v end })

local FovColorsSec = Tabs.Visuals:AddRightGroupbox("FOV Colors")
FovColorsSec:AddDropdown("FovPreset", { Text = "Preset", Values = { "Cyan", "Emerald", "Crimson", "Violet", "Mono", "Amber" }, Default = 1, Callback = function(v) applyFovPreset(v) end })
FovColorsSec:AddLabel("Color 1"):AddColorPicker("FovColor1", { Default = CFG.FovColor1, Title = "Color 1", Callback = function(v) CFG.FovColor1 = v end })
FovColorsSec:AddLabel("Color 2"):AddColorPicker("FovColor2", { Default = CFG.FovColor2, Title = "Color 2", Callback = function(v) CFG.FovColor2 = v end })
FovColorsSec:AddLabel("Fill Color 1"):AddColorPicker("FovFillColor1", { Default = CFG.FovFillColor1, Title = "Fill Color 1", Callback = function(v) CFG.FovFillColor1 = v end })
FovColorsSec:AddLabel("Fill Color 2"):AddColorPicker("FovFillColor2", { Default = CFG.FovFillColor2, Title = "Fill Color 2", Callback = function(v) CFG.FovFillColor2 = v end })
FovColorsSec:AddLabel("Outline Color"):AddColorPicker("FovOutlineColor", { Default = CFG.FovOutlineColor, Title = "Outline Color", Callback = function(v) CFG.FovOutlineColor = v end })

-- Bullet Tracers
local TracerSec = Tabs.Visuals:AddLeftGroupbox("Bullet Tracers")
TracerSec:AddToggle("TracerEnabled", { Text = "Enabled", Default = CFG.TracerEnabled, Callback = function(v) CFG.TracerEnabled = v end })
TracerSec:AddSlider("TracerDuration", { Text = "Duration", Default = CFG.TracerDuration, Min = 0.5, Max = 5, Rounding = 1, Callback = function(v) CFG.TracerDuration = v end })
TracerSec:AddSlider("TracerThickness", { Text = "Thickness", Default = CFG.TracerThickness, Min = 1, Max = 8, Rounding = 0, Callback = function(v) CFG.TracerThickness = v end })
TracerSec:AddSlider("TracerFade", { Text = "Fade", Default = CFG.TracerFade, Min = 0.05, Max = 1, Rounding = 2, Callback = function(v) CFG.TracerFade = v end })
TracerSec:AddSlider("TracerGlow", { Text = "Glow", Default = CFG.TracerGlow, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.TracerGlow = v end })
TracerSec:AddLabel("Color"):AddColorPicker("TracerColor", { Default = CFG.TracerColor, Title = "Color", Callback = function(v) CFG.TracerColor = v end })

-- Hit Feedback
local HitSec = Tabs.Visuals:AddRightGroupbox("Hit Feedback")
HitSec:AddToggle("Hitmarker", { Text = "Hitmarker", Default = CFG.Hitmarker, Callback = function(v) CFG.Hitmarker = v end })
HitSec:AddToggle("HitOverlay", { Text = "Hit Overlay", Default = CFG.HitOverlay, Callback = function(v) CFG.HitOverlay = v end })
HitSec:AddSlider("HitOverlayLife", { Text = "Overlay Life", Default = CFG.HitOverlayLife, Min = 0.1, Max = 3, Rounding = 2, Callback = function(v) CFG.HitOverlayLife = v end })
HitSec:AddSlider("HitOverlayTransparency", { Text = "Overlay Transparency", Default = CFG.HitOverlayTransparency, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.HitOverlayTransparency = v end })
HitSec:AddSlider("HitOverlaySize", { Text = "Overlay Size", Default = CFG.HitOverlaySize, Min = 20, Max = 600, Rounding = 0, Callback = function(v) CFG.HitOverlaySize = v end })
HitSec:AddSlider("HitOverlayFadeIn", { Text = "Fade In", Default = CFG.HitOverlayFadeIn, Min = 0.001, Max = 1, Rounding = 3, Callback = function(v) CFG.HitOverlayFadeIn = v end })
HitSec:AddSlider("HitOverlayFadeOut", { Text = "Fade Out", Default = CFG.HitOverlayFadeOut, Min = 0.001, Max = 1, Rounding = 3, Callback = function(v) CFG.HitOverlayFadeOut = v end })
HitSec:AddLabel("Overlay Color 1"):AddColorPicker("HitOverlayColor1", { Default = CFG.HitOverlayColor1, Title = "Overlay Color 1", Callback = function(v) CFG.HitOverlayColor1 = v end })
HitSec:AddLabel("Overlay Color 2"):AddColorPicker("HitOverlayColor2", { Default = CFG.HitOverlayColor2, Title = "Overlay Color 2", Callback = function(v) CFG.HitOverlayColor2 = v end })
HitSec:AddToggle("HitSound", { Text = "Hit Sound", Default = CFG.HitSound, Callback = function(v) CFG.HitSound = v end })
HitSec:AddDropdown("HitSoundChoice", { Text = "Sound", Values = { "Moan" }, Default = 1, Callback = function(v) CFG.HitSoundChoice = v; HIT.setSound(HIT_SOUND_IDS[v] or HIT_SOUND_IDS.Moan) end })
HitSec:AddSlider("HitSoundVolume", { Text = "Volume", Default = CFG.HitSoundVolume, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.HitSoundVolume = v; HIT.setVolume(v) end })
HitSec:AddButton("Test Sound", function() HIT.testSound() end)
HitSec:AddButton("Preview Hit", function() HIT.preview() end)

-- Radar
local RadarSec = Tabs.Visuals:AddRightGroupbox("Radar")
RadarSec:AddToggle("RadarEnabled", { Text = "Enabled", Default = CFG.RadarEnabled, Callback = function(v) CFG.RadarEnabled = v end })
RadarSec:AddDropdown("RadarPosition", { Text = "Position", Values = { "Top Left", "Top Right", "Bottom Left", "Bottom Right" }, Default = CFG.RadarPosition, Callback = function(v) CFG.RadarPosition = v end })
RadarSec:AddSlider("RadarSize", { Text = "Size (px)", Default = CFG.RadarSize, Min = 120, Max = 420, Rounding = 0, Callback = function(v) CFG.RadarSize = v end })
RadarSec:AddSlider("RadarRange", { Text = "Range (studs)", Default = CFG.RadarRange, Min = 50, Max = 2000, Rounding = 0, Callback = function(v) CFG.RadarRange = v end })
RadarSec:AddSlider("RadarBgAlpha", { Text = "Background", Default = CFG.RadarBgAlpha, Min = 0, Max = 0.95, Rounding = 2, Callback = function(v) CFG.RadarBgAlpha = v end })
RadarSec:AddSlider("RadarBlipSize", { Text = "Blip Size", Default = CFG.RadarBlipSize, Min = 3, Max = 16, Rounding = 0, Callback = function(v) CFG.RadarBlipSize = v end })
RadarSec:AddToggle("RadarRotate", { Text = "Rotate With Camera", Default = CFG.RadarRotate, Callback = function(v) CFG.RadarRotate = v end })
RadarSec:AddToggle("RadarSweep", { Text = "Sweep", Default = CFG.RadarSweep, Callback = function(v) CFG.RadarSweep = v end })
RadarSec:AddToggle("RadarNames", { Text = "Player Names", Default = CFG.RadarNames, Callback = function(v) CFG.RadarNames = v end })
RadarSec:AddToggle("RadarDistance", { Text = "Distance", Default = CFG.RadarDistance, Callback = function(v) CFG.RadarDistance = v end })
RadarSec:AddToggle("RadarRoleColors", { Text = "Role Colors", Default = CFG.RadarRoleColors, Callback = function(v) CFG.RadarRoleColors = v end })
RadarSec:AddToggle("RadarEnemiesOnly", { Text = "Enemies Only", Default = CFG.RadarEnemiesOnly, Callback = function(v) CFG.RadarEnemiesOnly = v end })
RadarSec:AddDropdown("RadarFilter", { Text = "Role Filter", Values = { "All", "Criminals", "Police", "Civilians" }, Default = CFG.RadarFilter, Callback = function(v) CFG.RadarFilter = v end })

-- Self Chams
local SelfSec = Tabs.Visuals:AddLeftGroupbox("Self Chams")
SelfSec:AddToggle("SelfChams", { Text = "Enabled", Default = CFG.SelfChams, Callback = function(v) CFG.SelfChams = v end })
SelfSec:AddLabel("Color"):AddColorPicker("SelfChamsColor", { Default = CFG.SelfChamsColor, Title = "Color", Callback = function(v) CFG.SelfChamsColor = v end })
SelfSec:AddSlider("SelfChamsTransparency", { Text = "Transparency", Default = CFG.SelfChamsTransparency, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.SelfChamsTransparency = v end })

-- ============================================================
-- PLAYER TAB
-- ============================================================
local MoveSec = Tabs.Player:AddLeftGroupbox("Movement")
MoveSec:AddToggle("WalkSpeedEnabled", { Text = "WalkSpeed", Default = CFG.WalkSpeedEnabled, Callback = function(v) CFG.WalkSpeedEnabled = v; cfgSave() end })
MoveSec:AddSlider("WalkSpeed", { Text = "Extra Speed", Default = CFG.WalkSpeed, Min = 0, Max = 6, Rounding = 1, Callback = function(v) CFG.WalkSpeed = v; cfgSave() end })
MoveSec:AddToggle("AntiRagdoll", { Text = "Anti Ragdoll", Default = CFG.AntiRagdoll, Callback = function(v) CFG.AntiRagdoll = v; cfgSave() end })
do
    local NoClipSec = Tabs.Player:AddRightGroupbox("No Clip")
    NoClipSec:AddToggle("NoClipPlayer", { Text = "No Clip (RISKY)", Default = CFG.NoClipPlayer, Callback = function(v) CFG.NoClipPlayer = v; cfgSave() end })

    if GENV.__ZEX_NOCLIP_CONN then pcall(function() GENV.__ZEX_NOCLIP_CONN:Disconnect() end) end
    GENV.__ZEX_NOCLIP_CONN = RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character
        if CFG.NoClipPlayer and char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end
    end)
end
do
    if GENV.__ZEX_WS_CONN then pcall(function() GENV.__ZEX_WS_CONN:Disconnect() end) end
    GENV.__ZEX_WS_CONN = RunService.Heartbeat:Connect(function(dt)
        if CFG.AntiRagdoll then
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h and h.Health > 0 and not h.SeatPart then
                h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                if h.PlatformStand then h.PlatformStand = false end
                local st = h:GetState()
                if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Physics then
                    h:ChangeState(Enum.HumanoidStateType.GettingUp)
                end
            end
        end
        if not CFG.WalkSpeedEnabled then return end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp or hum.Health <= 0 or hum.SeatPart then return end
        local dir = hum.MoveDirection
        if dir.Magnitude > 0.01 then
            local extra = math.clamp(tonumber(CFG.WalkSpeed) or 3, 0, 6)
            hrp.CFrame = hrp.CFrame + dir * (extra * math.min(dt, 0.05))
        end
    end)
end
MoveSec:AddToggle("FlyEnabled", { Text = "Fly (RISKY)", Default = false, Callback = function(v) FLY.set(v) end })
MoveSec:AddSlider("FlySpeed", { Text = "Fly Speed", Default = CFG.FlySpeed, Min = 10, Max = 200, Rounding = 0, Callback = function(v) CFG.FlySpeed = v end })
MoveSec:AddToggle("SpinEnabled", { Text = "Spinbot", Default = CFG.SpinEnabled, Callback = function(v) CFG.SpinEnabled = v end })
MoveSec:AddSlider("SpinSpeed", { Text = "Spin Speed", Default = CFG.SpinSpeed, Min = 0, Max = 2000, Rounding = 0, Callback = function(v) CFG.SpinSpeed = v end })

-- ============================================================
-- VEHICLES TAB
-- ============================================================
local VehSec = Tabs.Vehicles:AddLeftGroupbox("Vehicle")
VehSec:AddToggle("VehSpeedBoost", { Text = "Speed Boost", Default = CFG.VehSpeedBoost, Callback = function(v) CFG.VehSpeedBoost = v end })
VehSec:AddSlider("VehExtraSpeed", { Text = "Extra Speed", Default = CFG.VehExtraSpeed, Min = 0, Max = 60, Rounding = 0, Callback = function(v) CFG.VehExtraSpeed = v end })
VehSec:AddToggle("VehHandling", { Text = "Better Car Handling", Default = CFG.VehHandling, Callback = function(v) CFG.VehHandling = v end })
VehSec:AddSlider("VehSpeedMult", { Text = "Car Speed x ", Default = CFG.VehSpeedMult, Min = 1, Max = 10, Rounding = 1, Callback = function(v) CFG.VehSpeedMult = v end })
VehSec:AddSlider("VehGrip", { Text = "Car Grip x", Default = CFG.VehGrip, Min = 1, Max = 8, Rounding = 1, Callback = function(v) CFG.VehGrip = v end })
VehSec:AddToggle("VehFastReverse", { Text = "Fast Reverse", Default = CFG.VehFastReverse, Callback = function(v) CFG.VehFastReverse = v end })
VehSec:AddToggle("VehSafeExit", { Text = "Safe Car Exit", Default = CFG.VehSafeExit, Callback = function(v) CFG.VehSafeExit = v end })
VEH.hudLabel = VehSec:AddLabel({ Text = "Car: none", DoesWrap = true, Size = 13 })

do
    local PaintSec = Tabs.Vehicles:AddRightGroupbox("Car Paint")
    PaintSec:AddToggle("VehPaint", { Text = "Paint My Car", Default = CFG.VehPaint, Callback = function(v) CFG.VehPaint = v end })
    PaintSec:AddDropdown("VehPaintMode", { Text = "Coverage", Values = { "Body", "Full Car" }, Default = 1, Callback = function(v) CFG.VehPaintMode = v end })
    PaintSec:AddDropdown("VehPaintStyle", { Text = "Style", Values = { "Solid", "Neon", "Glow", "Metallic", "Chrome" }, Default = 1, Callback = function(v) CFG.VehPaintStyle = v end })
    PaintSec:AddLabel("Car Color"):AddColorPicker("VehPaintColor", { Default = CFG.VehPaintColor, Title = "Car Color", Callback = function(v) CFG.VehPaintColor = v end })
    PaintSec:AddSlider("VehPaintGlow", { Text = "Glow Intensity", Default = CFG.VehPaintGlow, Min = 0, Max = 5, Rounding = 1, Callback = function(v) CFG.VehPaintGlow = v end })
    PaintSec:AddSlider("VehPaintTransparency", { Text = "Transparency", Default = CFG.VehPaintTransparency, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.VehPaintTransparency = v end })
    PaintSec:AddSlider("VehPaintReflectance", { Text = "Reflectance", Default = CFG.VehPaintReflectance, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.VehPaintReflectance = v end })
    PaintSec:AddButton("Reset Paint", function()
        CFG.VehPaint = false
        pcall(VEH.paintClear)
        pcall(function() if Toggles.VehPaint then Toggles.VehPaint:SetValue(false) end end)
    end)
end

-- ============================================================
-- WORLD TAB
-- ============================================================
local LightSec = Tabs.World:AddLeftGroupbox("World Lighting")
LightSec:AddToggle("WorldLightEnabled", { Text = "Enabled", Default = CFG.WorldLightEnabled, Callback = function(v) CFG.WorldLightEnabled = v end })
LightSec:AddToggle("LightFullbright", { Text = "Fullbright", Default = CFG.LightFullbright, Callback = function(v) CFG.LightFullbright = v end })
LightSec:AddToggle("LightGlobalShadows", { Text = "Global Shadows", Default = CFG.LightGlobalShadows, Callback = function(v) CFG.LightGlobalShadows = v end })
LightSec:AddSlider("LightBrightness", { Text = "Brightness", Default = CFG.LightBrightness, Min = 0, Max = 10, Rounding = 1, Callback = function(v) CFG.LightBrightness = v end })
LightSec:AddSlider("LightClockTime", { Text = "Clock Time", Default = CFG.LightClockTime, Min = 0, Max = 24, Rounding = 1, Callback = function(v) CFG.LightClockTime = v end })
LightSec:AddSlider("LightFogEnd", { Text = "Fog End", Default = CFG.LightFogEnd, Min = 0, Max = 5000, Rounding = 0, Callback = function(v) CFG.LightFogEnd = v end })
LightSec:AddSlider("LightFogStart", { Text = "Fog Start", Default = CFG.LightFogStart, Min = 0, Max = 5000, Rounding = 0, Callback = function(v) CFG.LightFogStart = v end })
LightSec:AddSlider("LightExposure", { Text = "Exposure", Default = CFG.LightExposure, Min = -2, Max = 2, Rounding = 2, Callback = function(v) CFG.LightExposure = v end })
LightSec:AddSlider("LightEnvDiffuse", { Text = "Env Diffuse", Default = CFG.LightEnvDiffuse, Min = 0, Max = 5, Rounding = 2, Callback = function(v) CFG.LightEnvDiffuse = v end })
LightSec:AddSlider("LightEnvSpecular", { Text = "Env Specular", Default = CFG.LightEnvSpecular, Min = 0, Max = 5, Rounding = 2, Callback = function(v) CFG.LightEnvSpecular = v end })

local LightColorsSec = Tabs.World:AddRightGroupbox("Lighting Colors")
LightColorsSec:AddLabel("Ambient"):AddColorPicker("LightAmbient", { Default = CFG.LightAmbient, Title = "Ambient", Callback = function(v) CFG.LightAmbient = v end })
LightColorsSec:AddLabel("Outdoor Ambient"):AddColorPicker("LightOutdoor", { Default = CFG.LightOutdoor, Title = "Outdoor Ambient", Callback = function(v) CFG.LightOutdoor = v end })
LightColorsSec:AddLabel("Fog Color"):AddColorPicker("LightFogColor", { Default = CFG.LightFogColor, Title = "Fog Color", Callback = function(v) CFG.LightFogColor = v end })

local PostSec = Tabs.World:AddLeftGroupbox("Post Effects")
PostSec:AddToggle("PostEnabled", { Text = "Enabled", Default = CFG.PostEnabled, Callback = function(v) CFG.PostEnabled = v end })
PostSec:AddToggle("ColorCorrection", { Text = "Color Correction", Default = CFG.ColorCorrection, Callback = function(v) CFG.ColorCorrection = v end })
PostSec:AddToggle("Bloom", { Text = "Bloom", Default = CFG.Bloom, Callback = function(v) CFG.Bloom = v end })
PostSec:AddToggle("MotionBlur", { Text = "Motion Blur", Default = CFG.MotionBlur, Callback = function(v) CFG.MotionBlur = v end })
PostSec:AddSlider("CCBrightness", { Text = "CC Brightness", Default = CFG.CCBrightness, Min = -1, Max = 1, Rounding = 2, Callback = function(v) CFG.CCBrightness = v end })
PostSec:AddSlider("CCContrast", { Text = "CC Contrast", Default = CFG.CCContrast, Min = -1, Max = 1, Rounding = 2, Callback = function(v) CFG.CCContrast = v end })
PostSec:AddSlider("CCSaturation", { Text = "CC Saturation", Default = CFG.CCSaturation, Min = -1, Max = 1, Rounding = 2, Callback = function(v) CFG.CCSaturation = v end })
PostSec:AddSlider("BloomIntensity", { Text = "Bloom Intensity", Default = CFG.BloomIntensity, Min = 0, Max = 5, Rounding = 1, Callback = function(v) CFG.BloomIntensity = v end })
PostSec:AddSlider("BloomSize", { Text = "Bloom Size", Default = CFG.BloomSize, Min = 0, Max = 100, Rounding = 0, Callback = function(v) CFG.BloomSize = v end })
PostSec:AddSlider("BloomThreshold", { Text = "Bloom Threshold", Default = CFG.BloomThreshold, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.BloomThreshold = v end })
PostSec:AddSlider("BlurAmount", { Text = "Blur Amount", Default = CFG.BlurAmount, Min = 0, Max = 56, Rounding = 0, Callback = function(v) CFG.BlurAmount = v end })

local PostColorsSec = Tabs.World:AddRightGroupbox("Post Colors")
PostColorsSec:AddLabel("CC Tint"):AddColorPicker("CCTint", { Default = CFG.CCTint, Title = "CC Tint", Callback = function(v) CFG.CCTint = v end })

-- Potato Graphics
local PotatoSec = Tabs.World:AddLeftGroupbox("Performance")
PotatoSec:AddToggle("PotatoGraphics", { Text = "Potato Graphics", Default = CFG.PotatoGraphics, Callback = function(v) potatoSet(v) end })
end

-- ============================================================
-- EXTRA TAB
-- ============================================================
do
    local AutoSec = Tabs.Extra:AddLeftGroupbox("Auto Shoot")
    AutoSec:AddToggle("AutoShootEnabled", {
        Text = "Enabled",
        Default = CFG.AutoShootEnabled,
        Callback = function(v) CFG.AutoShootEnabled = v; cfgSave() end,
    })
    AutoSec:AddToggle("AutoShootKeyHold", {
        Text = "Hold Mode",
        Default = CFG.AutoShootKeyHold,
        Tooltip = "On: hold the key. Off: tap to arm, tap to disarm",
        Callback = function(v) CFG.AutoShootKeyHold = v; cfgSave() end,
    })
    AutoSec:AddSlider("AutoShootMaxDist", {
        Text = "Max Distance (0 = weapon range)",
        Default = CFG.AutoShootMaxDist,
        Min = 0, Max = 1000, Rounding = 0,
        Callback = function(v) CFG.AutoShootMaxDist = v; cfgSave() end,
    })
    AutoSec:AddSlider("AutoShootDelay", {
        Text = "Click Interval (0 = weapon cd)",
        Default = CFG.AutoShootDelay,
        Min = 0, Max = 1, Rounding = 3,
        Callback = function(v) CFG.AutoShootDelay = v; cfgSave() end,
    })
    AutoSec:AddLabel("Keybind"):AddKeyPicker("AutoShootKey", {
        Default = "H",
        Text = "Auto Shoot Key",
        Callback = function(v) local n = keyName(v); if n ~= "" then CFG.AutoShootKey = n; cfgSave() end end,
    })

end

local LootESP = (function()
--[[
    Zex Hub / Rob Rush - Loot ESP (Looty Bay + Looty Sands)

    Reads workspace nodes tagged Kind= (loot, container, safe, bankcell, atm, vault,
    breakable) and estimates rarity/value from the client Loot module pools
    (Loot.NODES[kit].items weights x Loot.ITEMS value, rolled by node rolls).

    Integration:
        local LootESP = loadstring(readfile("Zex_LootESP.lua"))()
        LootESP.attach({ Library = Library, Tabs = Tabs, CFG = CFG, LocalPlayer = LocalPlayer })
]]

local LootESP = {}

local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Loot
do
    local ok, mod = pcall(require, RS:WaitForChild("RobRushCharacter"):WaitForChild("Loot"))
    if ok and type(mod) == "table" then Loot = mod end
end

local HIDE_KINDS = {
    door = true, hide = true, bollard = true, keypad = true, alarm = true,
    bell = true, parking = true, ladder = true,
}

local KIND_FALLBACK = {
    container = "furniture",
    safe = "safe",
    bankcell = "bank_cell",
    atm = "atm",
    bank = "bank_cash",
    vault = "bank_cash",
    breakable = "vase",
    loot = nil,
}

local function resolveNode(kit)
    if not (Loot and Loot.NODES) or type(kit) ~= "string" then return nil end
    local s = kit:lower():gsub("[^%w]", "")
    s = s:gsub("^lootnode", ""):gsub("^lootobject", ""):gsub("^lootobj", "")
         :gsub("^container", ""):gsub("^editor", ""):gsub("^loot", "")
    local best, bestScore = nil, 0
    for key in pairs(Loot.NODES) do
        local kn = (key:lower():gsub("[^%w]", ""))
        local score = 0
        if #kn > 0 then
            if s:sub(1, #kn) == kn then
                score = #kn * 2
            elseif s:find(kn, 1, true) then
                score = #kn
            elseif #s > 3 and kn:find((s:gsub("%d+$", "")), 1, true) then
                score = #s
            end
        end
        if score > bestScore then best, bestScore = key, score end
    end
    return best
end

-- expected value, rarity ceiling and probability of a tier per kit
local EST_CACHE = {}
local function estimate(kit, kind)
    local cacheKey = tostring(kit) .. "|" .. tostring(kind)
    local cached = EST_CACHE[cacheKey]
    if cached ~= nil then return cached or nil end

    local key = resolveNode(kit)
    if not (key and Loot.NODES[key]) then key = KIND_FALLBACK[kind or ""] end
    local node = key and Loot.NODES[key]
    if not (node and (node.items or node.cash)) then
        EST_CACHE[cacheKey] = false
        return nil
    end

    local rolls = node.rolls and ((node.rolls[1] + node.rolls[2]) / 2) or 1
    local total, ev, maxRarity = 0, 0, 0
    local pByRarity = {}

    if node.items then
        for _, w in pairs(node.items) do total = total + w end
        if total > 0 then
            for id, w in pairs(node.items) do
                local def = Loot.ITEMS[id]
                if def then
                    local p = w / total
                    ev = ev + p * (def.value or 0)
                    local r = def.rarity or 1
                    if r > maxRarity then maxRarity = r end
                    pByRarity[r] = (pByRarity[r] or 0) + p
                end
            end
        end
    end
    ev = ev * rolls
    if node.cash then
        -- rollCash: NextInteger(c1, c2) / 10 * 10, so the expected payout is the average roll
        ev = ev + ((node.cash[1] + node.cash[2]) / 2) * rolls
    end

    local function atLeast(r)
        local p = 0
        for q, w in pairs(pByRarity) do
            if q >= r then p = p + w end
        end
        if p <= 0 then return 0 end
        return 1 - (1 - p) ^ rolls
    end

    local p5 = atLeast(5)
    local p4 = atLeast(4)
    local p3 = atLeast(3)

    -- display tier: what the node realistically pays, not its theoretical ceiling
    local tier = 1
    if not node.items then
        -- pure cash pools carry no rarity, so tier comes from the payout
        if ev >= 5000 then tier = 5
        elseif ev >= 1500 then tier = 4
        elseif ev >= 500 then tier = 3
        elseif ev >= 200 then tier = 2
        end
    else
        if p5 >= 0.25 then tier = 5
        elseif p4 >= 0.15 then tier = 4
        elseif p3 >= 0.35 or p4 >= 0.03 then tier = 3
        elseif ev >= 1500 then tier = 2
        end
        if maxRarity < tier then tier = math.max(1, maxRarity) end
    end

    local est = {
        key = key,
        name = node.name or key,
        action = node.action,
        ev = ev,
        tier = tier,
        maxRarity = maxRarity,
        p4 = p4,
        p5 = p5,
        cash = node.cash ~= nil and not node.items,
    }
    EST_CACHE[cacheKey] = est
    return est
end

local RARITY_COLORS = (Loot and Loot.RARITY_COLORS) or {
    Color3.fromRGB(154, 152, 148), Color3.fromRGB(103, 248, 53), Color3.fromRGB(0, 166, 236),
    Color3.fromRGB(227, 117, 255), Color3.fromRGB(255, 213, 0), Color3.fromRGB(217, 63, 63),
}
local RARITY_NAMES = { "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "MYTHIC" }

-- Real contents, captured from Inventory:FireClient("container", node, meta, contentsStr)
-- whenever any container is opened. Roughly 40 bytes per node; kept until the node is
-- emptied or a rescan replaces the reference.
local SEEN = setmetatable({}, { __mode = "k" })
local SEEN_NAME = {}
local SEEN_TOTAL = 0
local SEEN_MAX = 800

local function contentsValue(str)
    if not (Loot and Loot.decode and type(str) == "string") then return nil end
    local cells, n, counts = Loot.decode(str)
    local value, best, items = 0, 0, {}
    for i = 1, n do
        local id = cells[i]
        if id and id ~= "" then
            local def = Loot.ITEMS and Loot.ITEMS[id]
            local count = counts[i] or 1
            if def then
                local worth = (def.value or 0) * count
                value = value + worth
                if (def.rarity or 1) > best then best = def.rarity or 1 end
                items[#items + 1] = { name = def.name or id, count = count, rarity = def.rarity or 1 }
            else
                items[#items + 1] = { name = id, count = count, rarity = 1 }
            end
        end
    end
    table.sort(items, function(a, b)
        if a.rarity ~= b.rarity then return a.rarity > b.rarity end
        return (a.count or 0) > (b.count or 0)
    end)
    return { value = value, best = best, n = #items, items = items, empty = #items == 0 }
end

local function recordSeen(node, str)
    local info = contentsValue(str)
    if not info then return end
    local keys = { node }
    if node.Parent then keys[#keys + 1] = node.Parent end
    local model = node:FindFirstAncestorOfClass("Model")
    if model then keys[#keys + 1] = model end
    for _, key in ipairs(keys) do
        if not SEEN[key] then SEEN_TOTAL = SEEN_TOTAL + 1 end
        SEEN[key] = info
    end
    SEEN_NAME[node:GetFullName()] = info
    if SEEN_TOTAL > SEEN_MAX then
        for k in pairs(SEEN) do
            SEEN[k] = nil
            SEEN_TOTAL = SEEN_TOTAL - 1
            if SEEN_TOTAL <= SEEN_MAX / 2 then break end
        end
        SEEN_NAME = {}
    end
end

function LootESP.debugRecord(node, str)
    local info = contentsValue(str)
    if info then recordSeen(node, str) end
    return info
end

local function seenOf(inst, model, anchor)
    local info = SEEN[inst] or (model and SEEN[model]) or (anchor and SEEN[anchor])
    if not info and inst then
        info = SEEN_NAME[inst:GetFullName()]
    end
    return info
end

local function nodeNameKey(inst)
    local ok, name = pcall(function() return inst:GetFullName() end)
    return ok and name or nil
end

local WATCHED = false
function LootESP.watchInventory()
    if WATCHED then return true end
    local ok, inv = pcall(function()
        return RS:WaitForChild("RobRushCharacter", 10):WaitForChild("Inventory", 10)
    end)
    if not ok or not inv then return false end
    inv.OnClientEvent:Connect(function(action, node, _meta, payload)
        if action ~= "container" or typeof(node) ~= "Instance" or type(payload) ~= "string" then return end
        pcall(recordSeen, node, payload)
        pcall(function() SEEN_NAME[nodeNameKey(node)] = contentsValue(payload) end)
    end)
    WATCHED = true
    return true
end

local function money(n)
    if not n or n <= 0 then return "" end
    if n >= 1e6 then return string.format("$%.1fm", n / 1e6) end
    if n >= 1e3 then return string.format("$%.1fk", n / 1e3) end
    return string.format("$%d", math.floor(n))
end

local function anchorOf(model)
    local hitbox = model:FindFirstChild("Hitbox", true)
    if hitbox and hitbox:IsA("BasePart") then return hitbox end
    local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        local parent = prompt.Parent
        if parent and parent:IsA("BasePart") then return parent end
        if parent and parent.Parent and parent.Parent:IsA("BasePart") then return parent.Parent end
    end
    if model.PrimaryPart then return model.PrimaryPart end
    local part = model:FindFirstChildWhichIsA("BasePart", true)
    return part
end

-- Only interactive steal nodes count: a Kind attribute alone is not enough,
-- because props and editor leftovers carry one too. A node is listed when it
-- has an RRLootPrompt, and it is READY when the prompt is enabled, its action
-- is not Empty and its RREmptyUntil cooldown has expired.
local function scanNodes()
    local nodes = {}
    local nowSrv = WS:GetServerTimeNow()
    for _, inst in ipairs(WS:GetDescendants()) do
        if inst:IsA("BasePart") and inst.Name == "RRDroppedItem" then
            local at = inst:FindFirstChild("RRLootPromptAt")
            local prompt = at and at:FindFirstChild("RRLootPrompt")
            if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled then
                nodes[#nodes + 1] = {
                    model = inst,
                    anchor = inst,
                    prompt = prompt,
                    kind = "dropped",
                    kit = "dropped",
                    lot = "",
                    name = "[DROP] " .. (tostring(prompt.ObjectText or "") ~= "" and tostring(prompt.ObjectText) or "Item"),
                    action = tostring(prompt.ActionText or "Take"),
                    hold = 0,
                    ev = 0,
                    maxRarity = 3,
                    ready = true,
                }
            end
        end
        local kind = inst:GetAttribute("Kind")
        if kind and not HIDE_KINDS[kind] then
            local model = inst:IsA("Model") and inst or inst:FindFirstAncestorOfClass("Model")
            if model and model.Parent then
                local at = model:FindFirstChild("RRLootPromptAt", true)
                local prompt = at and at:FindFirstChild("RRLootPrompt")
                    or model:FindFirstChild("RRLootPrompt", true)
                if prompt and prompt:IsA("ProximityPrompt") and prompt:GetAttribute("RRLoot") == true then
                    local anchor = anchorOf(model)
                    if anchor and anchor.Parent then
                        local holder = (prompt.Parent and prompt.Parent.Parent) or model
                        local emptyUntil = tonumber(holder:GetAttribute("RREmptyUntil"))
                            or tonumber(model:GetAttribute("RREmptyUntil"))
                            or tonumber(inst:GetAttribute("RREmptyUntil"))
                        local cooling = emptyUntil ~= nil and emptyUntil > nowSrv
                        local actionText = tostring(prompt.ActionText or "")
                        local ready = prompt.Enabled and not cooling and actionText ~= "Empty"
                        local seen = seenOf(inst, model, anchor)
                        local kit = tostring(inst:GetAttribute("Kit") or "")
                        nodes[#nodes + 1] = {
                            model = model,
                            anchor = anchor,
                            prompt = prompt,
                            kind = kind,
                            kit = kit,
                            lot = tostring(inst:GetAttribute("Lot") or ""),
                            name = tostring(prompt.ObjectText or "") ~= "" and tostring(prompt.ObjectText) or kit,
                            action = actionText,
                            hold = tonumber(prompt.HoldDuration) or 0,
                            level = tonumber(holder:GetAttribute("RRLevel")),
                            levels = tonumber(holder:GetAttribute("RRLevels")),
                            ready = ready,
                            cooling = cooling,
                            emptyUntil = emptyUntil,
                            ev = seen and seen.value or 0,
                            tier = seen and seen.best or 0,
                            maxRarity = seen and seen.best or 0,
                            hasLoot = ready,
                            seen = seen,
                            opened = not ready,
                            broken = inst:GetAttribute("RRBroken") ~= nil,
                        }
                    end
                end
            end
        end
    end
    return nodes
end

function LootESP.scan()
    return scanNodes()
end

function LootESP.attach(ctx)
    local Tabs = ctx.Tabs
    local Library = ctx.Library
    local LocalPlayer = ctx.LocalPlayer or Players.LocalPlayer

    local STATE = {
        enabled = false,
        maxDist = 0,
        showValue = true,
        showRarity = true,
        showDistance = false,
        showOpened = false,
        showEmpty = false,
        showContents = true,
        kinds = { loot = true, container = true, safe = true, bankcell = true, atm = true, vault = true, breakable = true, bank = true },
        maxLabels = 40,
        nodes = {},
        lastScan = 0,
    }

    local gui = nil
    local pool = {}
    local active = 0

    local function ensureGui()
        if gui and gui.Parent then return gui end
        local parent = (gethui and gethui()) or game:GetService("CoreGui")
        gui = Instance.new("ScreenGui")
        gui.Name = "ZEX_LOOT_ESP"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 999
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.Parent = parent
        return gui
    end

    local function getLabel(i)
        local label = pool[i]
        if label then return label end
        label = Instance.new("TextLabel")
        label.Name = "node_" .. i
        label.BackgroundTransparency = 1
        label.BorderSizePixel = 0
        label.AnchorPoint = Vector2.new(0.5, 1)
        label.Size = UDim2.fromOffset(0, 15)
        label.AutomaticSize = Enum.AutomaticSize.XY
        label.Font = Enum.Font.GothamSemibold
        label.TextSize = 12
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeTransparency = 0.35
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
        label.Visible = false
        label.RichText = false
        label.Parent = ensureGui()
        pool[i] = label
        return label
    end

    local function refreshScan()
        local ok, list = pcall(scanNodes)
        if ok then
            STATE.nodes = list
            STATE.lastScanError = nil
        else
            STATE.lastScanError = tostring(list)
        end
        STATE.lastScan = os.clock()
    end

    refreshScan()
    LootESP.watchInventory()

    local function statusWord(node)
        if node.ready then
            local act = string.upper(tostring(node.action or ""))
            if act ~= "" then return act end
            return "READY"
        end
        return "EMPTY"
    end

    local function nodeVisible(node, dist)
        if not (node.anchor and node.anchor.Parent) then return false end
        if STATE.maxDist > 0 and dist > STATE.maxDist then return false end
        if not (STATE.kinds[node.kind] or node.kind == "dropped") then return false end
        if (STATE.minValue or 0) > 0 and (node.ev or 0) < STATE.minValue and node.kind ~= "dropped" then return false end
        if not node.ready and not (STATE.showOpened or STATE.showEmpty) then return false end
        return true
    end

    local function hideAll()
        for i = 1, math.max(active, #pool) do
            local l = pool[i]
            if l then l.Visible = false end
        end
        active = 0
    end

    local function frame()
        if not STATE.enabled then
            hideAll()
            if gui and gui.Enabled then gui.Enabled = false end
            return
        end
        if gui and not gui.Enabled then gui.Enabled = true end

        local now = os.clock()
        if now - STATE.lastScan > 8 then refreshScan() end

        local cam = WS.CurrentCamera
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not (cam and hrp) then hideAll(); return end
        local origin = cam.CFrame.Position

        local visible = STATE.sorted
        if not visible or now - (STATE.lastSort or 0) >= 0.2 then
            STATE.lastSort = now
            visible = {}
        for _, node in ipairs(STATE.nodes) do
            local anchor = node.anchor
            if anchor and anchor.Parent then
                local pos = anchor.Position
                local dist = (pos - hrp.Position).Magnitude
                if nodeVisible(node, dist) then
                    visible[#visible + 1] = { node = node, dist = dist, pos = pos }
                end
            end
        end
        table.sort(visible, function(a, b) return a.dist < b.dist end)
        STATE.sorted = visible
        end

        local shown = 0
        local onscreen = 0
        for _, entry in ipairs(visible) do
            if shown >= STATE.maxLabels then break end
            local sp, onScreen = cam:WorldToViewportPoint(entry.pos + Vector3.new(0, 1.2, 0))
            if onScreen and sp.Z > 0 then
                onscreen = onscreen + 1
                shown = shown + 1
                local label = getLabel(shown)
                local node = entry.node
                local parts = { node.name }
                if STATE.showRarity and node.maxRarity > 0 then
                    parts[#parts + 1] = RARITY_NAMES[math.clamp(node.maxRarity, 1, #RARITY_NAMES)] or ("R" .. tostring(node.maxRarity))
                end
                if STATE.showValue and node.ev > 0 then
                    local tag = money(node.ev)
                    if node.seen then tag = tag .. "*" end
                    parts[#parts + 1] = tag
                end
                local word = statusWord(node)
                if word then parts[#parts + 1] = word end
                if node.ready and node.hold and node.hold > 0 then
                    parts[#parts + 1] = string.format("%.1fs", node.hold)
                end
                if STATE.showDistance then parts[#parts + 1] = string.format("%dm", math.floor(entry.dist)) end

                local text = table.concat(parts, " | ")
                if STATE.showContents and node.seen and node.seen.n > 0 then
                    local names = {}
                    for i = 1, math.min(3, node.seen.n) do
                        local item = node.seen.items[i]
                        local entryName = item.name
                        if (item.count or 1) > 1 then entryName = entryName .. " x" .. item.count end
                        names[#names + 1] = entryName
                    end
                    if node.seen.n > 3 then names[#names + 1] = "+" .. (node.seen.n - 3) end
                    local listing = table.concat(names, ", ")
                    if #listing > 64 then listing = listing:sub(1, 61) .. "..." end
                    text = text .. "\n" .. listing
                end
                if label.Text ~= text then label.Text = text end
                local color
                if node.ready then
                    color = Color3.fromRGB(105, 235, 130)
                else
                    color = Color3.fromRGB(150, 150, 150)
                end
                if STATE.showRarity and node.maxRarity > 0 then
                    color = RARITY_COLORS[math.clamp(node.maxRarity, 1, #RARITY_COLORS)] or color
                end
                if label.TextColor3 ~= color then label.TextColor3 = color end
                label.Position = UDim2.fromOffset(math.round(sp.X), math.round(sp.Y))
                if not label.Visible then label.Visible = true end
            end
        end

        for i = shown + 1, active do
            local l = pool[i]
            if l then l.Visible = false end
        end
        active = shown
        STATE.stats = { nodes = #STATE.nodes, candidates = #visible, onscreen = onscreen, shown = shown }
    end

    local prevLootConn = GENV.__ZEX_LOOT_CONN
    if prevLootConn then pcall(function() prevLootConn:Disconnect() end) end
    GENV.__ZEX_LOOT_CONN = RunService.RenderStepped:Connect(function()
        local ok, err = pcall(frame)
        if not ok then
            STATE.enabled = false
            STATE.lastError = tostring(err)
            if Library and Library.Notify then
                pcall(function() Library:Notify("Loot ESP error: " .. tostring(err), 4) end)
            end
        end
    end)

    local Group = Tabs.Extra:AddLeftGroupbox("Loot ESP")

    Group:AddToggle("LootEspEnabled", {
        Text = "Loot ESP",
        Default = false,
        Callback = function(v)
            STATE.enabled = v
            if not v and gui then gui.Enabled = false elseif gui then gui.Enabled = true end
        end,
    })

    Group:AddSlider("LootEspDist", {
        Text = "Max Distance (0 = inf)", Default = 0, Min = 0, Max = 50000, Rounding = 0,
        Callback = function(v) STATE.maxDist = v end,
    })

    Group:AddSlider("LootEspCap", {
        Text = "Max Labels", Default = 40, Min = 10, Max = 120, Rounding = 0,
        Callback = function(v) STATE.maxLabels = v end,
    })

    Group:AddToggle("LootEspValue", {
        Text = "Show Value", Default = true,
        Callback = function(v) STATE.showValue = v end,
    })

    Group:AddToggle("LootEspRarity", {
        Text = "Show Rarity", Default = true,
        Callback = function(v) STATE.showRarity = v end,
    })

    Group:AddToggle("LootEspDistance", {
        Text = "Show Distance", Default = false,
        Callback = function(v) STATE.showDistance = v end,
    })

    Group:AddToggle("LootEspOpened", {
        Text = "Show Robbed", Default = false,
        Tooltip = "Keep robbed/empty nodes visible, tagged EMPTY",
        Callback = function(v) STATE.showOpened = v end,
    })

    Group:AddToggle("LootEspContents", {
        Text = "Show Contents",
        Default = true,
        Callback = function(v) STATE.showContents = v end,
    })

    Group:AddDropdown("LootEspKinds", {
        Text = "Node Types",
        Values = { "loot", "container", "safe", "bankcell", "atm", "vault", "breakable", "bank" },
        Default = { "loot", "container", "safe", "bankcell", "atm", "vault", "breakable", "bank" },
        Multi = true,
        Callback = function(selected)
            for key in pairs(STATE.kinds) do STATE.kinds[key] = false end
            for _, key in ipairs(selected) do STATE.kinds[key] = true end
        end,
    })

    Group:AddButton("Rescan", function()
        refreshScan()
        if Library and Library.Notify then
            pcall(function() Library:Notify("Loot nodes: " .. tostring(#STATE.nodes), 2) end)
        end
    end)

    return { state = STATE, scan = scanNodes, estimate = estimate }
end

return LootESP
end)()

GENV.__ZEX_LOOT = LootESP.attach({ Library = Library, Tabs = Tabs, CFG = CFG, LocalPlayer = LocalPlayer })

-- ============================================================
-- INSTANT STEAL - Loot & Take prompts (RRLootPrompt)
-- ============================================================
do
    local S = {
        prompts = {},
        lastFire = {},
        lastRescan = 0,
        lastScan = 0,
        wasDown = false,
    }
    GENV.__ZEX_STEAL = S

    local RS = game:GetService("ReplicatedStorage")

    S.inventory = function()
        local folder = RS:FindFirstChild("RobRushCharacter")
        return folder and folder:FindFirstChild("Inventory")
    end

    S.roleAllowed = function(prompt)
        local role = tostring(LocalPlayer:GetAttribute("RRRole") or "")
        local forRole = tostring(prompt:GetAttribute("RRForRole") or "")
        if role == "" or forRole == "" then return true end
        return forRole:find(role, 1, true) ~= nil
    end

    S.partOf = function(inst)
        local p = inst.Parent
        if p and p:IsA("Attachment") then p = p.Parent end
        if p and (p:IsA("BasePart") or p:IsA("Model")) then return p end
        return nil
    end

    S.posOf = function(inst, part)
        local p = inst.Parent
        if p and p:IsA("Attachment") then return p.WorldPosition end
        if part:IsA("BasePart") then return part.Position end
        if part:IsA("Model") then return part:GetPivot().Position end
        return nil
    end

    S.addPrompt = function(inst)
        if inst:IsA("ProximityPrompt") and inst.Name == "RRLootPrompt" then
            local part = S.partOf(inst)
            if part then
                S.prompts[inst] = part
            end
        end
    end

    S.rescan = function()
        local map = {}
        for _, inst in ipairs(workspace:GetDescendants()) do
            if inst:IsA("ProximityPrompt") and inst.Name == "RRLootPrompt" then
                local part = S.partOf(inst)
                if part then map[inst] = part end
            end
        end
        S.prompts = map
        S.lastRescan = os.clock()
    end

    if GENV.__ZEX_STEAL_ADD then pcall(function() GENV.__ZEX_STEAL_ADD:Disconnect() end) end
    GENV.__ZEX_STEAL_ADD = workspace.DescendantAdded:Connect(function(inst)
        if inst:IsA("ProximityPrompt") and inst.Name == "RRLootPrompt" then
            S.addPrompt(inst)
        end
    end)

    S.ready = function(prompt, part, nowSrv)
        if not prompt.Enabled then return false end
        local act = tostring(prompt.ActionText)
        if act == "Empty" then return false end
        if CFG.StealAuto and not CFG.StealBreakGlass and (prompt:GetAttribute("RRSmash") == true or act == "Smash") then return false end
        local untilTs = tonumber(part:GetAttribute("RREmptyUntil"))
        if untilTs and untilTs > nowSrv then return false end
        local rec = S.lastFire[prompt]
        if rec and rec.act == act then
            local hold = tonumber(prompt.HoldDuration) or 0
            local cd = (hold <= 0) and 0.08 or (hold + 0.05)
            if os.clock() - rec.at < cd then return false end
        end
        return S.roleAllowed(prompt)
    end

    S.findTarget = function(maxDist)
        if os.clock() - (S.lastRescan or 0) > 15 then S.rescan() end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil, {} end
        local nowSrv = workspace:GetServerTimeNow()
        local focused, focusDist
        local best, bestD
        local takes = {}
        local keepFocus = S.focusPart and S.focusPart.Parent ~= nil
        for prompt, part in pairs(S.prompts) do
            if prompt.Parent and part.Parent then
                local pos = S.posOf(prompt, part)
                if pos then
                    local d = (pos - hrp.Position).Magnitude
                    if d <= maxDist and S.ready(prompt, part, nowSrv) then
                        local entry = { prompt = prompt, part = part, dist = d }
                        if tostring(prompt.ActionText) == "Take" then
                            takes[#takes + 1] = entry
                        else
                            if keepFocus and part == S.focusPart then
                                if not focusDist or d < focusDist then focused, focusDist = entry, d end
                            end
                            if not bestD or d < bestD then best, bestD = entry, d end
                        end
                    end
                end
            else
                S.prompts[prompt] = nil
            end
        end
        if focused then
            return focused, takes
        end
        S.focusPart = best and best.part or nil
        return best, takes
    end

    S.fire = function(t, quiet)
        local hold = tonumber(t.prompt.HoldDuration) or 0
        S.lastFire[t.prompt] = { at = os.clock(), act = tostring(t.prompt.ActionText) }
        if t.prompt:GetAttribute("RRLoot") == true then
            local inv = S.inventory()
            if inv then pcall(function() inv:FireServer("flow", t.part, true) end) end
        end
        if type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, t.prompt)
        end
        pcall(function() t.prompt:InputHoldBegin() end)
        if hold <= 0 then
            pcall(function() t.prompt:InputHoldEnd() end)
        else
            task.delay(hold + 0.05, function()
                if t.prompt and t.prompt.Parent then pcall(function() t.prompt:InputHoldEnd() end) end
            end)
        end
        if not quiet and Library and Library.Notify then
            pcall(function()
                Library:Notify({
                    Title = "Steal",
                    Description = string.format("%s - %.1fm", tostring(t.prompt.ObjectText or "Loot"), t.dist),
                    Type = "Success",
                    Time = 1.5,
                })
            end)
        end
        return true
    end

    S.step = function()
        local down = keyHeldValue(liveKey(CFG.StealKey, "StealKey"))
        local pressed = down and not S.wasDown
        S.wasDown = down
        if not CFG.StealEnabled then S.focusPart = nil; return end
        local range = tonumber(CFG.StealRange) or 6
        if CFG.StealAuto then
            local now = os.clock()
            if now - (S.lastScan or 0) < 0.08 then return end
            S.lastScan = now
            local target, takes = S.findTarget(range)
            for i = 1, #takes do
                S.fire(takes[i], true)
            end
            if target then
                S.fire(target, true)
            end
        elseif pressed then
            local target, takes = S.findTarget(range)
            local pick = target or takes[1]
            if pick then
                S.fire(pick, false)
            elseif Library and Library.Notify then
                pcall(function()
                    Library:Notify({ Title = "Steal", Description = "No ready node in range", Type = "Warning", Time = 1.5 })
                end)
            end
        end
    end
    if GENV.__ZEX_STEAL_CONN then pcall(function() GENV.__ZEX_STEAL_CONN:Disconnect() end) end
    GENV.__ZEX_STEAL_CONN = RunService.Heartbeat:Connect(function()
        local ok, err = pcall(S.step)
        if not ok then S.lastError = tostring(err) end
    end)

    local Sec = Tabs.Extra:AddRightGroupbox("Instant Steal")
    Sec:AddToggle("StealEnabled", {
        Text = "Instant Steal",
        Default = CFG.StealEnabled,
        Callback = function(v) CFG.StealEnabled = v; cfgSave() end,
    })
    Sec:AddToggle("StealAuto", {
        Text = "Auto Steal",
        Default = CFG.StealAuto,
        Callback = function(v) CFG.StealAuto = v; cfgSave() end,
    })
    Sec:AddToggle("StealBreakGlass", {
        Text = "Auto Break Glass",
        Default = CFG.StealBreakGlass,
        Callback = function(v) CFG.StealBreakGlass = v; cfgSave() end,
    })
    Sec:AddSlider("StealRange", {
        Text = "Range (studs)",
        Default = CFG.StealRange,
        Min = 4, Max = 14, Rounding = 1,
        Callback = function(v) CFG.StealRange = v; cfgSave() end,
    })
    Sec:AddLabel("Keybind"):AddKeyPicker("StealKey", {
        Default = "T",
        Text = "Instant Steal",
        Callback = function(v) local n = keyName(v); if n ~= "" then CFG.StealKey = n; cfgSave() end end,
    })
end

-- ============================================================-- AVATAR SKIN (LOCAL ONLY) - TUNG TUNG SAHUR / PEELY
-- ============================================================
do
local MODEL = nil
local HIDDEN = {}
local ON = false
local CURRENT = nil

-- Catalog bundle body-part ids. Head is a dynamic head asset (type 79);
-- the rest are R15 body parts (types 27-31).
local SKINS = {
    ["Tung Tung Tung Sahur"] = {
        Head = 89838000626602,
        Torso = 85017528775333,
        LeftArm = 122639012652176,
        RightArm = 130249859395712,
        LeftLeg = 96326200173108,
        RightLeg = 131255069507252,
    },
    ["Peely"] = {
        Head = 98654391155386,
        Torso = 102385945364353,
        LeftArm = 137096307793754,
        RightArm = 126575053846471,
        LeftLeg = 70696130024163,
        RightLeg = 79741197647245,
    },
}
local ORDER = { "Tung Tung Tung Sahur", "Peely" }

local function cleanOld()
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:IsA("Model") and (obj.Name == "ZEX_TUNTUNG" or obj.Name == "ZEX_SKIN") then pcall(function() obj:Destroy() end) end
    end
end
cleanOld()

local function makeDesc(name)
    local spec = SKINS[name]
    if not spec then return nil end
    local d = Instance.new("HumanoidDescription")
    d.Head     = spec.Head
    d.Torso    = spec.Torso
    d.LeftArm  = spec.LeftArm
    d.RightArm = spec.RightArm
    d.LeftLeg  = spec.LeftLeg
    d.RightLeg = spec.RightLeg
    return d
end

local function hideBody(char)
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            HIDDEN[#HIDDEN + 1] = { d, d.Transparency }
            d.Transparency = 1
        elseif d:IsA("Accessory") then
            local h = d:FindFirstChild("Handle")
            if h then
                HIDDEN[#HIDDEN + 1] = { h, h.Transparency }
                h.Transparency = 1
            end
        end
    end
end

local function restoreBody()
    for _, entry in ipairs(HIDDEN) do
        local p, t = entry[1], entry[2]
        if p and p.Parent then p.Transparency = t end
    end
    HIDDEN = {}
end

-- Pulls the real bundle meshes and welds each one onto the matching R15
-- bone, so animations still move the skin. The part offset is carried from
-- the generated rest pose, which keeps dynamic heads seated correctly.
local R15_CHAIN = {
    { "UpperTorso",    "LowerTorso",    "WaistRigAttachment" },
    { "Head",          "UpperTorso",    "NeckRigAttachment" },
    { "LeftUpperArm",  "UpperTorso",    "LeftShoulderRigAttachment" },
    { "LeftLowerArm",  "LeftUpperArm",  "LeftElbowRigAttachment" },
    { "LeftHand",      "LeftLowerArm",  "LeftWristRigAttachment" },
    { "RightUpperArm", "UpperTorso",    "RightShoulderRigAttachment" },
    { "RightLowerArm", "RightUpperArm", "RightElbowRigAttachment" },
    { "RightHand",     "RightLowerArm", "RightWristRigAttachment" },
    { "LeftUpperLeg",  "LowerTorso",    "LeftHipRigAttachment" },
    { "LeftLowerLeg",  "LeftUpperLeg",  "LeftKneeRigAttachment" },
    { "LeftFoot",      "LeftLowerLeg",  "LeftAnkleRigAttachment" },
    { "RightUpperLeg", "LowerTorso",    "RightHipRigAttachment" },
    { "RightLowerLeg", "RightUpperLeg", "RightKneeRigAttachment" },
    { "RightFoot",     "RightLowerLeg", "RightAnkleRigAttachment" },
}

local function cloneSkinPart(d, charBone, targetCF)
    local p = d:Clone()
    p.Name = "SKIN_" .. d.Name
    p.Anchored = false
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.Massless = true
    p.CFrame = targetCF
    p.Parent = MODEL
    local w = Instance.new("WeldConstraint")
    w.Part0 = charBone
    w.Part1 = p
    w.Parent = p
    return p
end

local function buildBundle(char, name)
    if not char:FindFirstChild("UpperTorso") then return false, "r15" end
    local desc = makeDesc(name)
    if not desc then return false, "skin" end
    local ok, model = pcall(function()
        return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
    end)
    if not ok or not model then return false, "download" end

    local fit = math.clamp(tonumber(CFG.AvatarFit) or 1, 0, 1)
    local charScale = 1
    pcall(function() charScale = char:GetScale() end)
    local scale = 1 + (charScale - 1) * fit
    pcall(function() model:ScaleTo(scale) end)

    MODEL = Instance.new("Model")
    MODEL.Name = "ZEX_SKIN"
    MODEL.Parent = workspace

    local placed = {}
    local n = 0

    local srcRoot = model:FindFirstChild("LowerTorso")
    local charRoot = char:FindFirstChild("LowerTorso")
    if srcRoot and srcRoot:IsA("MeshPart") and charRoot and charRoot:IsA("BasePart") then
        placed.LowerTorso = cloneSkinPart(srcRoot, charRoot, charRoot.CFrame)
        n = n + 1
    end

    for _, link in ipairs(R15_CHAIN) do
        local partName, parentName, attName = link[1], link[2], link[3]
        local d = model:FindFirstChild(partName)
        local charBone = char:FindFirstChild(partName)
        if d and d:IsA("MeshPart") and charBone and charBone:IsA("BasePart") then
            local pParent = placed[parentName]
            local parentAtt = pParent and pParent:FindFirstChild(attName)
            local childAtt = d:FindFirstChild(attName)
            local targetCF
            if pParent and parentAtt and parentAtt:IsA("Attachment") and childAtt and childAtt:IsA("Attachment") then
                local jointPos = (pParent.CFrame * parentAtt.CFrame).Position
                local rot = charBone.CFrame.Rotation
                local pos = jointPos - (rot * childAtt.Position)
                targetCF = CFrame.new(pos) * rot
            else
                targetCF = charBone.CFrame
            end
            placed[partName] = cloneSkinPart(d, charBone, targetCF)
            n = n + 1
        end
    end

    model:Destroy()
    return n > 0, n
end
local function apply(on, name)
    local char = LocalPlayer.Character
    if not char then return end
    name = name or CURRENT or CFG.AvatarSkin or ORDER[1]
    if on then
        if ON then apply(false) end
        if MODEL then pcall(function() MODEL:Destroy() end); MODEL = nil end
        restoreBody()
        CURRENT = name
        local ok, info = buildBundle(char, name)
        if not ok then
            local msg = info == "r15" and "Avatar: R15 rig required"
                or info == "skin" and "Avatar: unknown skin"
                or "Avatar: bundle download failed"
            if Library and Library.Notify then pcall(function() Library:Notify(msg, 3) end) end
            ON = false
            return
        end
        hideBody(char)
        ON = true
        if Library and Library.Notify then pcall(function() Library:Notify(name .. ": " .. tostring(info) .. " meshes", 2) end) end
    else
        if MODEL then pcall(function() MODEL:Destroy() end); MODEL = nil end
        restoreBody()
        ON = false
    end
end

GENV.__ZEX_SKIN = {
    apply = apply,
    isOn = function() return ON end,
    current = function() return CURRENT end,
    order = ORDER,
    skins = SKINS,
}
GENV.__ZEX_TUNTUNG = GENV.__ZEX_SKIN
if GENV.__ZEX_SKIN_CHAR_CONN then pcall(function() GENV.__ZEX_SKIN_CHAR_CONN:Disconnect() end) end
GENV.__ZEX_SKIN_CHAR_CONN = LocalPlayer.CharacterAdded:Connect(function(newChar)
    if ON or CFG.AvatarSkinOn then
        if MODEL then pcall(function() MODEL:Destroy() end); MODEL = nil end
        HIDDEN = {}
        ON = false
        task.spawn(function()
            if not newChar then return end
            local ut = newChar:WaitForChild("UpperTorso", 10)
            local lt = newChar:WaitForChild("LowerTorso", 10)
            if not (ut and lt and newChar.Parent) then return end
            task.wait(0.3)
            if newChar.Parent and CFG.AvatarSkinOn then
                apply(true, CURRENT or CFG.AvatarSkin)
            end
        end)
    end
end)
end
do
local API = GENV.__ZEX_SKIN
local AvatarSec = Tabs.Extra:AddLeftGroupbox("Avatar")
local selected = CFG.AvatarSkin
if not API.skins[selected] then selected = API.order[1] end
AvatarSec:AddDropdown("AvatarSkinPick", {
    Text = "Skin",
    Values = API.order,
    Default = selected,
    Callback = function(v)
        local name = type(v) == "table" and next(v) or v
        if type(name) ~= "string" or not API.skins[name] then return end
        selected = name
        CFG.AvatarSkin = name
        if API.isOn() then API.apply(true, name) end
    end,
})
AvatarSec:AddToggle("AvatarSkinOn", {
    Text = "Use avatar skin",
    Default = CFG.AvatarSkinOn,
    Callback = function(v) CFG.AvatarSkinOn = v; API.apply(v, selected) end,
})
AvatarSec:AddButton("Rebuild skin", function()
    API.apply(false)
    task.defer(function() API.apply(true, selected) end)
end)
local fitRebuild
AvatarSec:AddSlider("AvatarFit", {
    Text = "Limb fit",
    Default = math.floor((tonumber(CFG.AvatarFit) or 1) * 100),
    Min = 0,
    Max = 100,
    Rounding = 0,
    Callback = function(v)
        CFG.AvatarFit = v / 100
        if fitRebuild then pcall(task.cancel, fitRebuild) end
        fitRebuild = task.delay(0.35, function()
            fitRebuild = nil
            if API.isOn() then API.apply(true, selected) end
        end)
    end,
})
if CFG.AvatarSkinOn then task.defer(function() API.apply(true, selected) end) end
end

-- ============================================================
-- LIVE INVENTORY PANEL (SHOW PLAYER BAG)
-- ============================================================
do
    local function mountBagPanel()
    local BagSec = Tabs.Extra:AddRightGroupbox("Player Bag")
    BagSec:AddToggle("BagPanel", {
        Text = "Live Inventory Panel",
        Default = CFG.BagPanel,
        Callback = function(v) CFG.BagPanel = v; cfgSave() end,
    })
    BagSec:AddDropdown("BagPanelMode", {
        Text = "Panel Shows",
        Values = { "Carried", "Stash" },
        Default = 1,
        Callback = function(v) CFG.BagPanelMode = v; cfgSave() end,
    })
    BagSec:AddSlider("BagHoverRadius", {
        Text = "Cursor Radius (px)",
        Default = CFG.BagHoverRadius,
        Min = 40, Max = 400, Rounding = 0,
        Tooltip = "How close the cursor has to be to a player's head to select them",
        Callback = function(v) CFG.BagHoverRadius = v; cfgSave() end,
    })
    BagSec:AddToggle("BagHoldLast", {
        Text = "Keep Last Target",
        Default = CFG.BagHoldLast,
        Tooltip = "Keep showing the last hovered player for a few seconds after the cursor leaves",
        Callback = function(v) CFG.BagHoldLast = v; cfgSave() end,
    })
    BagSec:AddSlider("BagHoldTime", {
        Text = "Keep Last (s)",
        Default = CFG.BagHoldTime,
        Min = 1, Max = 15, Rounding = 1,
        Callback = function(v) CFG.BagHoldTime = v; cfgSave() end,
    })

    local RARITY_COL = {
        [1] = Color3.fromRGB(130, 135, 145),
        [2] = Color3.fromRGB(76, 209, 100),
        [3] = Color3.fromRGB(64, 156, 255),
        [4] = Color3.fromRGB(186, 85, 255),
        [5] = Color3.fromRGB(255, 196, 48),
    }

    local function fmtMoney(n)
        local s = tostring(math.floor(tonumber(n) or 0))
        return "$" .. s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    end

    local function parseSlots(str, out)
        if type(str) ~= "string" or str == "" then return 0 end
        local val = 0
        for token in str:gmatch("[^,]+") do
            if token ~= "" then
                local id, cnt = token:match("^([^%*]+)%*(%d+)$")
                id = id or token
                cnt = tonumber(cnt) or 1
                local def = ESP_LOOT and ESP_LOOT.ITEMS and ESP_LOOT.ITEMS[id]
                local lowId = tostring(id):lower()
                local stackable = def and (def.stackable == true or (tonumber(def.maxStack) or 1) > 1 or lowId:find("ammo", 1, true) ~= nil or lowId:find("cash", 1, true) ~= nil or lowId:find("money", 1, true) ~= nil or lowId:find("dirty", 1, true) ~= nil)
                if not stackable then cnt = 1 end
                local itemVal = (def and tonumber(def.value) or 0) * cnt
                val = val + itemVal
                out[#out + 1] = {
                    id = id,
                    count = cnt,
                    def = def,
                    rarity = (def and tonumber(def.rarity)) or 1,
                }
            end
        end
        return val
    end

    local parent = (gethui and gethui()) or CoreGui
    for _, sg in ipairs(parent:GetChildren()) do
        if sg:IsA("ScreenGui") and sg.Name == "ZEX_BAG_PANEL" then pcall(function() sg:Destroy() end) end
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "ZEX_BAG_PANEL"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 1005
    gui.Parent = parent

    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Position = UDim2.fromOffset(40, 260)
    panel.Size = UDim2.fromOffset(292, 120)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.BackgroundColor3 = Color3.fromRGB(11, 13, 18)
    panel.BackgroundTransparency = 0.16
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.Parent = gui

    local pCorner = Instance.new("UICorner"); pCorner.CornerRadius = UDim.new(0, 10); pCorner.Parent = panel
    local pStroke = Instance.new("UIStroke"); pStroke.Thickness = 1; pStroke.Color = Color3.fromRGB(38, 43, 56); pStroke.Parent = panel
    local pGrad = Instance.new("UIGradient")
    pGrad.Color = ColorSequence.new(Color3.fromRGB(17, 20, 27), Color3.fromRGB(9, 11, 15))
    pGrad.Rotation = 90
    pGrad.Parent = panel
    local pPad = Instance.new("UIPadding")
    pPad.PaddingTop = UDim.new(0, 12); pPad.PaddingBottom = UDim.new(0, 12)
    pPad.PaddingLeft = UDim.new(0, 12); pPad.PaddingRight = UDim.new(0, 12)
    pPad.Parent = panel

    local accent = Instance.new("Frame")
    accent.Name = "Accent"
    accent.Position = UDim2.fromOffset(12, -10)
    accent.Size = UDim2.new(1, -24, 0, 2)
    accent.BackgroundColor3 = Color3.fromRGB(70, 78, 98)
    accent.BorderSizePixel = 0
    accent.Parent = panel
    local accentCorner = Instance.new("UICorner"); accentCorner.CornerRadius = UDim.new(1, 0); accentCorner.Parent = accent

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 42)
    header.BackgroundTransparency = 1
    header.Parent = panel

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(0.66, 0, 0, 20)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 15
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
    nameLbl.TextColor3 = Color3.fromRGB(231, 233, 240)
    nameLbl.Text = ""
    nameLbl.Parent = header

    local moneyPill = Instance.new("Frame")
    moneyPill.AnchorPoint = Vector2.new(1, 0)
    moneyPill.Position = UDim2.new(1, 0, 0, 0)
    moneyPill.Size = UDim2.new(0, 0, 0, 20)
    moneyPill.AutomaticSize = Enum.AutomaticSize.X
    moneyPill.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
    moneyPill.BorderSizePixel = 0
    moneyPill.Parent = header

    local mpCorner = Instance.new("UICorner"); mpCorner.CornerRadius = UDim.new(0, 6); mpCorner.Parent = moneyPill
    local mpStroke = Instance.new("UIStroke"); mpStroke.Thickness = 1; mpStroke.Color = Color3.fromRGB(44, 51, 66); mpStroke.Parent = moneyPill
    local mpPad = Instance.new("UIPadding")
    mpPad.PaddingLeft = UDim.new(0, 8); mpPad.PaddingRight = UDim.new(0, 8)
    mpPad.Parent = moneyPill

    local totalLbl = Instance.new("TextLabel")
    totalLbl.Size = UDim2.new(0, 0, 1, 0)
    totalLbl.AutomaticSize = Enum.AutomaticSize.X
    totalLbl.BackgroundTransparency = 1
    totalLbl.Font = Enum.Font.GothamBold
    totalLbl.TextSize = 12
    totalLbl.TextXAlignment = Enum.TextXAlignment.Center
    totalLbl.TextColor3 = Color3.fromRGB(255, 206, 84)
    totalLbl.Text = "$0"
    totalLbl.Parent = moneyPill

    local subLbl = Instance.new("TextLabel")
    subLbl.Position = UDim2.fromOffset(0, 21)
    subLbl.Size = UDim2.new(1, 0, 0, 14)
    subLbl.BackgroundTransparency = 1
    subLbl.Font = Enum.Font.GothamMedium
    subLbl.TextSize = 10
    subLbl.TextXAlignment = Enum.TextXAlignment.Left
    subLbl.TextTruncate = Enum.TextTruncate.AtEnd
    subLbl.TextColor3 = Color3.fromRGB(138, 144, 160)
    subLbl.Text = ""
    subLbl.Parent = header

    local divider = Instance.new("Frame")
    divider.Position = UDim2.fromOffset(0, 44)
    divider.Size = UDim2.new(1, 0, 0, 1)
    divider.BackgroundColor3 = Color3.fromRGB(30, 35, 46)
    divider.BorderSizePixel = 0
    divider.Parent = panel

    local emptyBox = Instance.new("Frame")
    emptyBox.Position = UDim2.fromOffset(0, 52)
    emptyBox.Size = UDim2.new(1, 0, 0, 62)
    emptyBox.BackgroundTransparency = 1
    emptyBox.Visible = false
    emptyBox.Parent = panel

    local emptyMark = Instance.new("Frame")
    emptyMark.AnchorPoint = Vector2.new(0.5, 0)
    emptyMark.Position = UDim2.new(0.5, 0, 0, 2)
    emptyMark.Size = UDim2.fromOffset(18, 18)
    emptyMark.BackgroundTransparency = 1
    emptyMark.Parent = emptyBox

    local emCorner = Instance.new("UICorner"); emCorner.CornerRadius = UDim.new(1, 0); emCorner.Parent = emptyMark
    local emStroke = Instance.new("UIStroke"); emStroke.Thickness = 1; emStroke.Color = Color3.fromRGB(58, 65, 82); emStroke.Parent = emptyMark

    local emDot = Instance.new("Frame")
    emDot.AnchorPoint = Vector2.new(0.5, 0.5)
    emDot.Position = UDim2.fromScale(0.5, 0.5)
    emDot.Size = UDim2.fromOffset(4, 4)
    emDot.BackgroundColor3 = Color3.fromRGB(88, 96, 116)
    emDot.BorderSizePixel = 0
    emDot.Parent = emptyMark

    local emDotCorner = Instance.new("UICorner"); emDotCorner.CornerRadius = UDim.new(1, 0); emDotCorner.Parent = emDot

    local emptyTitle = Instance.new("TextLabel")
    emptyTitle.Position = UDim2.fromOffset(0, 26)
    emptyTitle.Size = UDim2.new(1, 0, 0, 16)
    emptyTitle.BackgroundTransparency = 1
    emptyTitle.Font = Enum.Font.GothamBold
    emptyTitle.TextSize = 11
    emptyTitle.TextColor3 = Color3.fromRGB(196, 201, 214)
    emptyTitle.Text = "No player under cursor"
    emptyTitle.Parent = emptyBox

    local emptyHint = Instance.new("TextLabel")
    emptyHint.Position = UDim2.fromOffset(0, 42)
    emptyHint.Size = UDim2.new(1, 0, 0, 14)
    emptyHint.BackgroundTransparency = 1
    emptyHint.Font = Enum.Font.GothamMedium
    emptyHint.TextSize = 10
    emptyHint.TextColor3 = Color3.fromRGB(110, 117, 134)
    emptyHint.Text = "Point your cursor at a player to inspect their bag"
    emptyHint.Parent = emptyBox

    local grid = Instance.new("Frame")
    grid.Position = UDim2.fromOffset(0, 52)
    grid.Size = UDim2.new(1, 0, 0, 0)
    grid.AutomaticSize = Enum.AutomaticSize.Y
    grid.BackgroundTransparency = 1
    grid.Parent = panel

    local gl = Instance.new("UIGridLayout")
    gl.CellSize = UDim2.fromOffset(46, 46)
    gl.CellPadding = UDim2.fromOffset(6, 6)
    gl.SortOrder = Enum.SortOrder.LayoutOrder
    gl.Parent = grid

    -- Dragging on header
    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = inp.Position
            startPos = panel.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = inp.Position - dragStart
            panel.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)

    local slots = {}
    local function getSlot(i)
        if slots[i] then return slots[i] end
        local f = Instance.new("Frame")
        f.LayoutOrder = i
        f.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
        f.BorderSizePixel = 0
        f.Parent = grid
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 7); c.Parent = f
        local s = Instance.new("UIStroke"); s.Thickness = 1; s.Color = RARITY_COL[1]; s.Parent = f
        local img = Instance.new("ImageLabel")
        img.AnchorPoint = Vector2.new(0.5, 0.5)
        img.Position = UDim2.fromScale(0.5, 0.47)
        img.Size = UDim2.fromScale(0.7, 0.7)
        img.BackgroundTransparency = 1
        img.ScaleType = Enum.ScaleType.Fit
        img.Parent = f
        local cnt = Instance.new("TextLabel")
        cnt.AnchorPoint = Vector2.new(1, 1)
        cnt.Position = UDim2.new(1, -3, 1, -2)
        cnt.Size = UDim2.fromOffset(26, 11)
        cnt.BackgroundTransparency = 1
        cnt.Font = Enum.Font.GothamBold
        cnt.TextSize = 9
        cnt.TextXAlignment = Enum.TextXAlignment.Right
        cnt.TextColor3 = Color3.fromRGB(226, 229, 236)
        cnt.TextStrokeTransparency = 0.4
        cnt.Parent = f
        slots[i] = { frame = f, stroke = s, img = img, cnt = cnt }
        return slots[i]
    end

    local function findHoveredPlayer()
        local cam = currentCamera()
        if not cam then return nil end
        local cursor = UserInputService:GetMouseLocation()
        local best, bestD = nil, tonumber(CFG.BagHoverRadius) or 120
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local sp, on = w2s(hrp.Position)
                    if sp and on then
                        local d = (Vector2.new(sp.X, sp.Y) - cursor).Magnitude
                        if d < bestD then best, bestD = p, d end
                    end
                end
            end
        end
        return best
    end

    if GENV.__ZEX_BAG_CONN then pcall(function() GENV.__ZEX_BAG_CONN:Disconnect() end) end
    local lastUpd = 0
    local lastTarget, lastTargetAt = nil, 0
    GENV.__ZEX_BAG_CONN = RunService.Heartbeat:Connect(function()
        if not CFG.BagPanel then
            if panel.Visible then panel.Visible = false end
            return
        end
        local now = os.clock()
        if now - lastUpd < 0.1 then return end
        lastUpd = now

        local target = findHoveredPlayer()
        local stale = false
        if not target and CFG.BagHoldLast and lastTarget and lastTarget.Parent
            and (now - lastTargetAt) <= (tonumber(CFG.BagHoldTime) or 5) then
            target = lastTarget
            stale = true
        end
        if not target then
            emptyBox.Visible = true
            grid.Visible = false
            moneyPill.Visible = false
            accent.BackgroundColor3 = Color3.fromRGB(70, 78, 98)
            nameLbl.Text = "PLAYER BAG"
            nameLbl.TextColor3 = Color3.fromRGB(231, 233, 240)
            totalLbl.Text = "$0"
            subLbl.Text = ""
            panel.Visible = true
            return
        end
        lastTarget, lastTargetAt = target, now

        local items = {}
        local bagVal, gearVal = 0, 0
        if CFG.BagPanelMode == "Stash" then
            bagVal = parseSlots(target:GetAttribute("RRStore"), items)
            for k = 2, 7 do
                bagVal = bagVal + parseSlots(target:GetAttribute("LSStore" .. k), items)
            end
            bagVal = bagVal + parseSlots(target:GetAttribute("LSStore"), items)
        else
            bagVal = parseSlots(target:GetAttribute("RRInv"), items)
            gearVal = parseSlots(target:GetAttribute("RRPockets"), items)
        end

        local cash = tonumber(target:GetAttribute("RRCash")) or 0
        local role = roleOf(target)
        emptyBox.Visible = false
        grid.Visible = true
        moneyPill.Visible = true
        accent.BackgroundColor3 = roleColor(role)
        nameLbl.Text = target.Name
        nameLbl.TextColor3 = roleColor(role)
        totalLbl.Text = fmtMoney(bagVal + gearVal)
        subLbl.Text = string.format("%s · %d items · bag %s · cash %s", role, #items, fmtMoney(bagVal), fmtMoney(cash))
        if stale then subLbl.Text = subLbl.Text .. "  ·  last" end

        local maxShow = math.min(#items, 24)
        for i = 1, maxShow do
            local it = items[i]
            local sl = getSlot(i)
            sl.stroke.Color = RARITY_COL[math.clamp(it.rarity, 1, 5)] or RARITY_COL[1]
            if it.def and it.def.rect then
                sl.img.Image = it.def.sheet or (ESP_LOOT and ESP_LOOT.ICONS) or ""
                sl.img.ImageRectOffset = Vector2.new(it.def.rect[1], it.def.rect[2])
                sl.img.ImageRectSize = Vector2.new(it.def.rect[3], it.def.rect[4])
                sl.img.Visible = true
            else
                sl.img.Visible = false
            end
            sl.cnt.Text = it.count > 1 and ("x" .. tostring(it.count)) or ""
            sl.frame.Visible = true
        end
        for i = maxShow + 1, #slots do
            slots[i].frame.Visible = false
        end
        panel.Visible = true
    end)
end
mountBagPanel()

do
    local RainbowSec = Tabs.Extra:AddRightGroupbox("Rainbow Guns")
    RainbowSec:AddToggle("GunRainbow", { Text = "Rainbow Guns", Default = CFG.GunRainbow, Callback = function(v) CFG.GunRainbow = v end })
    RainbowSec:AddDropdown("GunRainbowStyle", { Text = "Style", Values = { "Chroma", "Pulse", "Split" }, Default = 1, Callback = function(v) CFG.GunRainbowStyle = v end })
    RainbowSec:AddSlider("GunRainbowSpeed", { Text = "Speed", Default = CFG.GunRainbowSpeed, Min = 0.1, Max = 5, Rounding = 1, Callback = function(v) CFG.GunRainbowSpeed = v end })
    RainbowSec:AddSlider("GunRainbowSat", { Text = "Saturation", Default = CFG.GunRainbowSat, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.GunRainbowSat = v end })
    RainbowSec:AddSlider("GunRainbowVal", { Text = "Brightness", Default = CFG.GunRainbowVal, Min = 0, Max = 1, Rounding = 2, Callback = function(v) CFG.GunRainbowVal = v end })
    RainbowSec:AddToggle("GunRainbowNeon", { Text = "Neon Material", Default = CFG.GunRainbowNeon, Callback = function(v) CFG.GunRainbowNeon = v end })
    RainbowSec:AddToggle("GunRainbowAura", { Text = "Aura", Default = CFG.GunRainbowAura, Callback = function(v) CFG.GunRainbowAura = v end })
end
end
-- ============================================================

-- WHITELIST TAB
-- ============================================================
do
local WhitelistSec = Tabs.Whitelist:AddLeftGroupbox("Whitelist")
local function wlValues()
    local seen, list = {}, {}
    local stored = type(CFG.Whitelist) == "table" and CFG.Whitelist or {}
    for _, name in ipairs(stored) do
        if type(name) == "string" and name ~= "" and not seen[string.lower(name)] then
            seen[string.lower(name)] = true
            list[#list + 1] = name
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local name = plr.Name
            if not seen[string.lower(name)] then
                seen[string.lower(name)] = true
                list[#list + 1] = name
            end
        end
    end
    table.sort(list)
    return list
end

-- Multi dropdowns hand back a set { Name = true }; normalize both shapes.
local function wlList(selection)
    local out, seen = {}, {}
    local function push(name)
        if type(name) == "string" and name ~= "" and not seen[string.lower(name)] then
            seen[string.lower(name)] = true
            out[#out + 1] = name
        end
    end
    if type(selection) == "table" then
        if #selection > 0 then
            for _, name in ipairs(selection) do push(name) end
        else
            for name, on in pairs(selection) do if on then push(name) end end
        end
    elseif type(selection) == "string" then
        push(selection)
    end
    return out
end

local function wlApply(selection)
    CFG.Whitelist = wlList(selection)
    cfgSave()
end

WhitelistSec:AddToggle("WhitelistOn", {
    Text = "Whitelist active",
    Default = CFG.WhitelistOn,
    Tooltip = "ESP, silent aim, aimbot and triggerbot ignore these names",
    Callback = function(v) CFG.WhitelistOn = v; cfgSave() end,
})

local WhitelistDropdown = WhitelistSec:AddDropdown("WhitelistPlayers", {
    Text = "Players in whitelist",
    Values = wlValues(),
    Multi = true,
    Default = CFG.Whitelist,
    Callback = function(selected)
        wlApply(selected)
    end,
})
pcall(function() WhitelistDropdown:SetValue(CFG.Whitelist) end)

local WL_INPUT = { name = "" }
WhitelistSec:AddInput("WhitelistInput", {
    Text = "Exact name",
    Placeholder = "Username",
    Callback = function(v) WL_INPUT.name = tostring(v or "") end,
})

local function wlSelected()
    return wlList(WhitelistDropdown and WhitelistDropdown.Value)
end

local function wlTrim(name)
    return tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function wlAdd(name)
    name = wlTrim(name)
    if name == "" then return false, "vacio" end
    if type(CFG.Whitelist) ~= "table" then CFG.Whitelist = {} end
    for _, entry in ipairs(CFG.Whitelist) do
        if string.lower(entry) == string.lower(name) then return false, "duplicado" end
    end
    table.insert(CFG.Whitelist, name)
    return true
end

local function wlSync()
    if not WhitelistDropdown then return end
    pcall(function()
        WhitelistDropdown:SetValues(wlValues())
        WhitelistDropdown:SetValue(CFG.Whitelist)
    end)
end

WhitelistSec:AddButton("Add", function()
    local names = {}
    local typed = wlTrim(WL_INPUT.name)
    if typed ~= "" then
        names[1] = typed
    else
        names = wlSelected()
    end
    if #names == 0 then
        Library:Notify("Whitelist: type a name or pick one from the list", 3)
        return
    end
    local added = {}
    for _, name in ipairs(names) do
        if wlAdd(name) then added[#added + 1] = name end
    end
    cfgSave()
    wlSync()
    if #added > 0 then
        Library:Notify("Whitelist: " .. table.concat(added, ", ") .. " added", 2)
    else
        Library:Notify("Whitelist: already on the list", 2)
    end
end)

WhitelistSec:AddButton("Remove", function()
    local names = {}
    local typed = wlTrim(WL_INPUT.name)
    if typed ~= "" then
        names[1] = typed
    else
        names = wlSelected()
    end
    if #names == 0 or type(CFG.Whitelist) ~= "table" then
        Library:Notify("Whitelist: nothing selected", 2)
        return
    end
    local removed = {}
    for _, name in ipairs(names) do
        for i = #CFG.Whitelist, 1, -1 do
            if string.lower(CFG.Whitelist[i]) == string.lower(name) then
                table.remove(CFG.Whitelist, i)
                removed[#removed + 1] = name
            end
        end
    end
    cfgSave()
    wlSync()
    if #removed > 0 then
        Library:Notify("Whitelist: " .. table.concat(removed, ", ") .. " removed", 2)
    else
        Library:Notify("Whitelist: not on the list", 2)
    end
end)

WhitelistSec:AddButton("Clear all", function()
    CFG.Whitelist = {}
    cfgSave()
    wlSync()
    Library:Notify("Whitelist cleared", 2)
end)
GENV.__ZEX_WL_DROPDOWN = WhitelistDropdown
GENV.__ZEX_OPTIONS = Options
GENV.__ZEX_LIBRARY = Library
GENV.__ZEX_TOGGLES = Toggles

local function wlRefresh()
    if not WhitelistDropdown then return end
    pcall(function() WhitelistDropdown:SetValues(wlValues()) end)
end
Players.PlayerAdded:Connect(function() task.defer(wlRefresh) end)
Players.PlayerRemoving:Connect(function() task.defer(wlRefresh) end)
end

-- ============================================================
-- SETTINGS TAB
-- ============================================================
local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu")
MenuGroup:AddToggle("KeybindMenuOpen", { Default = Library.KeybindFrame.Visible, Text = "Open Keybind Menu", Callback = function(value) Library.KeybindFrame.Visible = value end })
MenuGroup:AddToggle("ShowCustomCursor", { Text = "Custom Cursor", Default = Library.ShowCustomCursor, Callback = function(Value) Library.ShowCustomCursor = Value end })
MenuGroup:AddToggle("AlwaysOnTop", { Text = "Always On Top", Default = Window.AlwaysOnTop, Callback = function(Value) Window:SetAlwaysOnTop(Value) end })
MenuGroup:AddToggle("SnowEffect", { Text = "Snow Background", Default = true, Tooltip = "Falling snowflakes behind the UI", Callback = function(Value) if Window.SetSnowEnabled then Window:SetSnowEnabled(Value) end end })
MenuGroup:AddDropdown("NotificationSide", { Values = { "Left", "Right" }, Default = "Right", Text = "Notification Side", Callback = function(Value) Library:SetNotifySide(Value) end })
MenuGroup:AddDropdown("DPIDropdown", { Values = { "50%", "75%", "100%", "125%", "150%", "175%", "200%" }, Default = "100%", Text = "DPI Scale", Callback = function(Value) Value = tostring(Value or "100%"):gsub("%%", ""); local DPI = tonumber(Value) or 100; Library:SetDPIScale(DPI) end })
MenuGroup:AddSlider("UICornerSlider", { Text = "Corner Radius", Default = Library.CornerRadius, Min = 0, Max = 20, Rounding = 0, Callback = function(value) Window:SetCornerRadius(value) end })
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
MenuGroup:AddButton("Unload", function() Library:Unload() end)

Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

if SaveManager.Ignore then
    for _, Key in { "BackgroundColor", "MainColor", "AccentColor", "OutlineColor", "FontColor", "FontFace", "BackgroundImage", "ThemeManager_ThemeList", "ThemeManager_CustomThemeList", "ThemeManager_CustomThemeName", "ThemeManager_ThemeJSON" } do
        SaveManager.Ignore[Key] = nil
    end
end

SaveManager:SetIgnoreIndexes({ "MenuKeybind", "AimBotSmooth", "AimBotFOV", "AutoShootEnabled", "AutoShootKey", "AutoShootKeyHold", "AutoShootMaxDist", "AutoShootDelay", "TargetRoles" })
ThemeManager:SetFolder("ZexHub")
SaveManager:SetFolder("ZexHub/rob-rush")
SaveManager:SetSubFolder("main")

SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

SaveManager:LoadAutoloadConfig()

task.defer(function()
    local dpiValue = Options.DPIDropdown and Options.DPIDropdown.Value
    if typeof(dpiValue) == "table" then
        for k, v in dpiValue do
            if v == true then dpiValue = k; break
            elseif typeof(k) == "number" then dpiValue = v; break end
        end
    end
    if typeof(dpiValue) == "string" then
        local cleaned = dpiValue:gsub("%%", "")
        Library:SetDPIScale(tonumber(cleaned) or 100)
    elseif typeof(dpiValue) == "number" then
        Library:SetDPIScale(dpiValue)
    end
    if Window.SetSnowEnabled then
        local snowOn = true
        if Toggles and Toggles.SnowEffect then snowOn = Toggles.SnowEffect.Value == true end
        Window:SetSnowEnabled(false); task.wait(); Window:SetSnowEnabled(snowOn)
    end
end)


