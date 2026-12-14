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

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/zazahq/LUNAR-UI/refs/heads/main/Library.lua"))()

-- Load Lucide icons before creating tabs so tab icons render immediately
if not Library:GetIcon("user") then
    pcall(function()
        local source = game:HttpGet("https://raw.githubusercontent.com/notpoiu/lucide-roblox-direct/refs/heads/main/source.lua")
        local icons = loadstring(source)()
        if type(icons) == "table" and type(icons.GetAsset) == "function" then
            Library:SetIconModule(icons)
        end
    end)
end

local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

local Window = Library:CreateWindow({
    Title = "LUNAR",
    Subtitle = "Rob Rush · Premium",
    Footer = "discord.gg/uQ3KsKdW6r",
    Icon = 73449116961640,
    NotifySide = "Right",
    ShowCustomCursor = false,
    DisableSearch = false,
    DisableNotificationBell = false,
    Center = true,
    AutoShow = true,
    Closable = true,
    Minimizable = true,
    MobileToggleIcon = 73449116961640,
    MobileToggleSize = 52,
    ShowMobileButtons = true,
    Snow = true,
    SnowCount = 24,
})

-- ============================================================
-- CONFIG
-- ============================================================
local CFG = {
    CfgVersion      = 10,
    MenuKey         = Enum.KeyCode.RightShift,
    AccentColor     = Color3.fromRGB(255, 79, 216),

    -- Whitelist (names ignored by ESP, silent aim, aimbot and triggerbot)
    WhitelistOn     = true,
    Whitelist       = {},

    -- Silent Aim (Terdsak module)
    SilentEnabled   = false,
    SilentPart      = "Smart",
    SilentFOV       = 150,
    SilentPredict   = 0, -- 0 = Auto (half RTT + Roblox interp lead)
    SilentVisible   = true,
    SilentCircle    = true,
    TargetHighlight = true,
    SilentSAPlayers = true,
    SilentSANpcs    = true,
    SilentSACivilians = false,
    SilentPreferUp  = true,

    -- Target roles for the mouse aimbot and triggerbot
    TargetRoles      = { "Civilians", "Criminals", "Police" },
    IgnoreDowned     = true,

    -- Avatar skin (local)
    AvatarSkin = "Tung Tung Tung Sahur",
    AvatarSkinOn = false,
    AvatarFit = 1,

    -- Aimbot (Mouse / Camera Hybrid)
    AimBotEnabled   = false,
    AimBotMethod    = "Auto",
    AimBotKeyHold   = true,
    AimBotKey       = "Q",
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

    -- Auto Shoot (Terdsak module: enemies by role)
    AutoShootEnabled = false,
    AutoShootKey     = "None",
    AutoShootRoles   = {},
    AutoShootMaxDist = 250,
    AutoShootUseFOV  = false,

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

    -- Rapid Fire / gun config overrides (Terdsak-style)
    RapidFireEnabled = false,
    RapidMult        = 2,
    FullAutoGuns     = false,
    InstantReload    = false,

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
        return "{ " .. table.concat(parts, ", ") .. " }"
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
        if ver < 10 then
            -- v10: silent aim is the Terdsak module (FOV sweep + auto shoot by
            -- role). Old target lock, prediction and hit chance are gone.
            saved.CfgVersion = CFG.CfgVersion
            saved.SilentFOV = math.clamp(tonumber(saved.SilentFOV) or CFG.SilentFOV, 30, 600)
            saved.SilentVisible = true
            saved.SilentCircle = true
            saved.SilentPreferUp = true
            saved.SilentSAPlayers = true
            saved.SilentSANpcs = true
            saved.SilentSACivilians = false
            saved.AutoShootMaxDist = 250
            saved.AutoShootRoles = {}
            migrated = true
        end
        if not migrated then
            pcall(function() delfile(CONFIG_FILE) end)
            cfgSave()
            return
        end
    end
    -- Slider ranges are authoritative: old configs can hold values past them.
    saved.AimBotFOV = math.clamp(tonumber(saved.AimBotFOV) or CFG.AimBotFOV, 15, 600)
    saved.AimBotSmooth = math.clamp(tonumber(saved.AimBotSmooth) or CFG.AimBotSmooth, 1, 100)
    if typeof(saved.AimBotKey) == "EnumItem" then saved.AimBotKey = saved.AimBotKey.Name end
    if type(saved.AimBotPart) ~= "string" or saved.AimBotPart == "" then saved.AimBotPart = CFG.AimBotPart end
    if saved.AimBotMethod ~= "Auto" and saved.AimBotMethod ~= "Mouse" and saved.AimBotMethod ~= "Camera" then saved.AimBotMethod = "Auto" end
    saved.SilentFOV = math.clamp(tonumber(saved.SilentFOV) or CFG.SilentFOV, 30, 600)
    if saved.SilentPart ~= "Smart" and saved.SilentPart ~= "Head" and saved.SilentPart ~= "Chest" then saved.SilentPart = "Smart" end
    saved.AutoShootMaxDist = math.clamp(tonumber(saved.AutoShootMaxDist) or CFG.AutoShootMaxDist, 5, 1000)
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
-- Stock cadence per gun, from ReplicatedStorage.RobRushWeapons.Config (rpm).
-- A previous session may have left a scaled cd/rpm behind, so the table is
-- reset before the Terdsak rate module captures its base values.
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
            -- Stock values only: a previous rapid-fire session may have left a
            -- scaled cd/rpm behind after a crash or a re-execution.
            w.rr.cd = cd
            if type(w.rpm) == "number" then w.rpm = 60 / cd end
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
    local oldId = getthreadidentity and getthreadidentity()
    local ok, mod = pcall(function()
        local folder = ReplicatedStorage:FindFirstChild("RobRushCharacter")
        local carScript = folder and folder:FindFirstChild("CarHit")
        return carScript and require(carScript)
    end)
    if setthreadidentity and oldId then pcall(setthreadidentity, oldId) end
    CarHitModule = (ok and type(mod) == "table") and mod or false
    return CarHitModule or nil
end
task.defer(carHitModule)

TARGET.carShapeCache = setmetatable({}, { __mode = "k" })
TARGET.partCarCache = setmetatable({}, { __mode = "k" })
TARGET.seatCache = setmetatable({}, { __mode = "k" })

function TARGET.getCarShape(car)
    if not car then return nil, nil, true end
    local cached = TARGET.carShapeCache[car]
    if cached then
        if cached.chassis and cached.chassis.Parent then
            return cached.shape, cached.chassis, cached.noShape
        end
        TARGET.carShapeCache[car] = nil
    end
    local chassis = car:FindFirstChild("Chassis")
    if not (chassis and chassis:IsA("BasePart")) then
        chassis = car.PrimaryPart
    end
    local carHit = carHitModule()
    if not carHit then
        return nil, chassis, true
    end
    local shape = nil
    -- Primary path: CarHit.carOf(basePart) is the game's native resolver used across all vehicles.
    if type(carHit.carOf) == "function" then
        if chassis then
            local okC, c, s = pcall(carHit.carOf, chassis)
            if okC and c and s then
                shape = s
                chassis = c:FindFirstChild("Chassis") or chassis
            end
        end
        if not shape then
            for _, desc in ipairs(car:GetDescendants()) do
                if desc:IsA("BasePart") then
                    local okC, c, s = pcall(carHit.carOf, desc)
                    if okC and c and s then
                        shape = s
                        chassis = c:FindFirstChild("Chassis") or chassis or desc
                        break
                    end
                end
            end
        end
    end
    -- Secondary path: only accept carHit.shapes(car) when it returns BOTH shape AND chassis.
    if not shape and type(carHit.shapes) == "function" then
        local okS, s, ch = pcall(carHit.shapes, car)
        if okS and s and ch and typeof(ch) == "Instance" and ch:IsA("BasePart") then
            shape = s
            chassis = ch
        end
    end
    local valid = (shape ~= nil) and (chassis ~= nil) and chassis:IsA("BasePart")
    local entry = {
        shape = valid and shape or nil,
        chassis = (chassis and chassis:IsA("BasePart")) and chassis or nil,
        noShape = not valid,
    }
    TARGET.carShapeCache[car] = entry
    return entry.shape, entry.chassis, entry.noShape
end

function TARGET.carPerson(inst, origin, delta, targetChar, targetCar, cfOverride)
    if typeof(origin) ~= "Vector3" or typeof(delta) ~= "Vector3" or delta.Magnitude < 0.5 then return nil end
    local carHit = carHitModule()
    if not carHit or type(carHit.cast) ~= "function" then return nil end
    local car, shape, chassis
    local instInTargetCar = (targetCar ~= nil) and (typeof(inst) == "Instance") and inst:IsDescendantOf(targetCar)
    if typeof(inst) == "Instance" and not instInTargetCar then
        local pCached = TARGET.partCarCache[inst]
        if pCached then
            car, shape, chassis = pCached.car, pCached.shape, pCached.chassis
        elseif type(carHit.carOf) == "function" then
            local ok, c, s = pcall(carHit.carOf, inst)
            if ok and c and s then
                car, shape = c, s
                chassis = c:FindFirstChild("Chassis")
                if chassis and chassis:IsA("BasePart") then
                    TARGET.partCarCache[inst] = { car = c, shape = s, chassis = chassis }
                    TARGET.carShapeCache[c] = { shape = s, chassis = chassis, noShape = false }
                end
            end
        end
    end
    if (not car or not shape) and targetCar then
        local s, ch = TARGET.getCarShape(targetCar)
        if s and ch then
            car, shape, chassis = targetCar, s, ch
        end
    end
    if (not car or not shape) and typeof(inst) == "Instance" and type(carHit.carOf) == "function" then
        local pCached = TARGET.partCarCache[inst]
        if pCached then
            car, shape, chassis = pCached.car, pCached.shape, pCached.chassis
        else
            local ok, c, s = pcall(carHit.carOf, inst)
            if ok and c and s then
                car, shape = c, s
                chassis = c:FindFirstChild("Chassis")
                if chassis and chassis:IsA("BasePart") then
                    TARGET.partCarCache[inst] = { car = c, shape = s, chassis = chassis }
                end
            end
        end
    end
    if not car or not shape or not chassis or not chassis:IsA("BasePart") then
        return nil
    end
    local cf = (typeof(cfOverride) == "CFrame") and cfOverride or chassis.CFrame
    local castLen = math.max(delta.Magnitude - 0.04, 0.35)
    local ok2, kind, _, person = pcall(carHit.cast, car, shape, cf,
        cf:PointToObjectSpace(origin), cf:VectorToObjectSpace(delta.Unit),
        castLen, LocalPlayer.Character)
    if not ok2 then return nil end
    if kind == "person" and (type(person) == "table" or typeof(person) == "RaycastResult") then
        local pInst = person.Instance
        if typeof(pInst) == "Instance" and (not targetChar or pInst:IsDescendantOf(targetChar)) then
            return person, car, "person"
        end
    elseif kind == "through" then
        return true, car, "through"
    end
    return nil, car, kind
end

function TARGET.seatCar(char)
    if not char then return nil end
    local now = os.clock()
    local rec = TARGET.seatCache[char]
    if rec and (now - rec.at) < 0.12 then
        return rec.car
    end
    local hum = (rec and rec.hum and rec.hum.Parent == char and rec.hum) or char:FindFirstChildOfClass("Humanoid")
    local seat = hum and hum.SeatPart
    if not seat then
        if rec then
            rec.hum, rec.seat, rec.car, rec.at = hum, nil, nil, now
        else
            TARGET.seatCache[char] = { hum = hum, seat = nil, car = nil, at = now }
        end
        return nil
    end
    if rec and rec.seat == seat and rec.car and rec.car.Parent then
        rec.at = now
        return rec.car
    end
    -- Also ask CarHit.carOf(seat) directly so seatCar always matches CarHit's exact vehicle root
    local carHit = carHitModule()
    if carHit and type(carHit.carOf) == "function" then
        local okC, c, s = pcall(carHit.carOf, seat)
        if okC and c and s then
            local ch = c:FindFirstChild("Chassis")
            if ch and ch:IsA("BasePart") then
                TARGET.carShapeCache[c] = { shape = s, chassis = ch, noShape = false }
            end
            TARGET.seatCache[char] = { hum = hum, seat = seat, car = c, at = now }
            return c
        end
    end
    local node = seat
    local found = nil
    local fallback = nil
    while node and node ~= Workspace do
        if node:IsA("Model") then
            if node:GetAttribute("CarKey") ~= nil or node:GetAttribute("RRHeliName") ~= nil or node:FindFirstChild("Chassis") then
                found = node
                break
            end
            fallback = node
        end
        node = node.Parent
    end
    local car = found or fallback
    TARGET.seatCache[char] = { hum = hum, seat = seat, car = car, at = now }
    return car
end

-- Knocked / arrested / surrendered players lie on the ground waiting for a
-- revive. Only treat actual incapacitated states as downed (never normal living states).
TARGET.DOWNED_STATES = {
    Knocked = true, Downed = true, Arrested = true,
    Surrendered = true, Dead = true, Ragdoll = true, Cuffed = true,
}
function TARGET.downed(char)
    if not char then return false end
    if char:GetAttribute("ArrestingSince") ~= nil then return true end
    local state = char:GetAttribute("RRState")
    return type(state) == "string" and TARGET.DOWNED_STATES[state] == true
end

-- A player sitting in a car is protected by the chassis and harder to hit.
-- Auto shoot treats anyone on foot as the better target and only falls back to
-- occupants when there is no standing, visible player.
function TARGET.seated(char)
    if not char then return false end
    return TARGET.seatCar(char) ~= nil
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
    if inst.Name == "WallTop" or inst:FindFirstAncestor("RRWallTops")
        or inst:FindFirstAncestor("RRInteractFx") or inst:FindFirstAncestor("RRVfx") then
        return true
    end
    if inst:IsA("BasePart") and not inst.CanCollide and inst.Transparency >= 0.95 then
        return true
    end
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

function TARGET.muzzlePos(targetPoint)
    local myChar = LocalPlayer.Character
    if not myChar then
        local cam = currentCamera()
        return cam and cam.CFrame.Position or nil
    end
    if type(TARGET.tripodOrigin) == "function" and typeof(targetPoint) == "Vector3" then
        local gp = TARGET.tripodOrigin(myChar, targetPoint)
        if typeof(gp) == "Vector3" then return gp end
    end
    local root = myChar:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        local base = root.Position + Vector3.new(0, 1.45, 0)
        if typeof(targetPoint) == "Vector3" then
            local d = targetPoint - base
            if d.Magnitude > 1.8 then
                return base + d.Unit * 1.35
            end
        end
        return base
    end
    local head = myChar:FindFirstChild("RRHitHead") or myChar:FindFirstChild("Head") or myChar:FindFirstChild("UpperTorso")
    return head and head.Position or nil
end

function TARGET.canSeePoint(char, point, muzzleOnly)
    local cam = currentCamera()
    if not cam or not char or typeof(point) ~= "Vector3" then return false end
    local baseFilter = { char }
    local myChar = LocalPlayer.Character
    if myChar and myChar ~= char then baseFilter[#baseFilter + 1] = myChar end
    local myCar = myChar and TARGET.seatCar(myChar)
    if myCar and myCar ~= char then baseFilter[#baseFilter + 1] = myCar end
    local own = TARGET.seatCar(char)

    local function clear(from)
        if typeof(from) ~= "Vector3" then return false end
        local totalDelta = point - from
        if totalDelta.Magnitude < 0.45 then return true end
        local params = TARGET.params
        local filter = baseFilter
        params.FilterDescendantsInstances = filter
        local copied = false
        for _ = 1, 4 do
            local hit = TARGET.rayThrough(from, point - from, params)
            if not hit then return true end
            local hitOwn = (own ~= nil) and hit.Instance:IsDescendantOf(own)
            local res, hitCar, kind = TARGET.carPerson(hit.Instance, from, point - from, char, hitOwn and own or nil)
            if kind == "person" and res ~= nil then
                return true
            end
            if kind == "through" and hitCar then
                if own and hitCar == own then
                    -- Point lies inside occupant hitbox and ray cleared the vehicle's window frame
                    return true
                end
                -- Ray passed cleanly through an intermediate vehicle's windows; keep tracing behind it
                if not copied then
                    local nextFilter = {}
                    for i = 1, #baseFilter do nextFilter[i] = baseFilter[i] end
                    filter = nextFilter
                    copied = true
                end
                filter[#filter + 1] = hitCar
                params.FilterDescendantsInstances = filter
            elseif hitOwn then
                local _, _, noShape = TARGET.getCarShape(own)
                return noShape == true
            else
                return false
            end
        end
        return false
    end

    local muzzle = TARGET.muzzlePos(point)
    if muzzle and clear(muzzle) then return true end
    if muzzleOnly then
        return false
    end
    if clear(cam.CFrame.Position) then return true end
    local head = myChar and (myChar:FindFirstChild("RRHitHead") or myChar:FindFirstChild("Head") or myChar:FindFirstChild("HumanoidRootPart"))
    if head and (not muzzle or (head.Position - muzzle).Magnitude > 0.35) and (head.Position - point).Magnitude >= 0.45 then
        return clear(head.Position)
    end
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

TARGET.SPECIAL_INPUTS = {
    MB1 = Enum.UserInputType.MouseButton1,
    MB2 = Enum.UserInputType.MouseButton2,
    MB3 = Enum.UserInputType.MouseButton3,
    MouseButton1 = Enum.UserInputType.MouseButton1,
    MouseButton2 = Enum.UserInputType.MouseButton2,
    MouseButton3 = Enum.UserInputType.MouseButton3,
    LShift = Enum.KeyCode.LeftShift,
    RShift = Enum.KeyCode.RightShift,
    LAlt = Enum.KeyCode.LeftAlt,
    RAlt = Enum.KeyCode.RightAlt,
    LCtrl = Enum.KeyCode.LeftControl,
    RCtrl = Enum.KeyCode.RightControl,
    Tab = Enum.KeyCode.Tab,
    CapsLock = Enum.KeyCode.CapsLock,
}

function TARGET.menuOpen()
    if not Library then return false end
    if Library.Toggled == true or Library.Open == true then return true end
    local win = Library.Window
    if win and win.MainFrame and win.MainFrame.Visible == true and Library.Toggled ~= false then
        return true
    end
    return false
end

local function keyHeld(key)
    if typeof(key) ~= "EnumItem" then return false end
    if KEY_DOWN[key] == true then return true end
    if key.EnumType == Enum.KeyCode then return UserInputService:IsKeyDown(key) end
    if key.EnumType == Enum.UserInputType then return UserInputService:IsMouseButtonPressed(key) end
    return false
end

local function keyName(value)
    if typeof(value) == "EnumItem" then
        if value == Enum.UserInputType.MouseButton1 then return "MB1" end
        if value == Enum.UserInputType.MouseButton2 then return "MB2" end
        if value == Enum.UserInputType.MouseButton3 then return "MB3" end
        return value.Name
    end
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
    if s == "MouseButton1" then return "MB1" end
    if s == "MouseButton2" then return "MB2" end
    if s == "MouseButton3" then return "MB3" end
    if s == "" or s == "None" or s == "Unknown" then return "" end
    return s
end

local function keyHeldValue(value)
    if typeof(value) == "EnumItem" then return keyHeld(value) end
    local name = keyName(value)
    if name ~= "" then
        local special = TARGET.SPECIAL_INPUTS[name]
        if special then return keyHeld(special) end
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

-- Hold / Toggle / Always key state resolver compatible with LUNAR-UI KeyPicker
-- (supports MB1/MB2/MB3, LShift/LAlt/LCtrl, modifier combos, and right-click Mode menu).
local function aimbotKeyDown()
    local st = GENV.__ZEX_AIM_KEY
    if not st then
        st = { toggled = false, wasDown = false }
        GENV.__ZEX_AIM_KEY = st
    end
    local kp = Options and Options.AimBotKey
    if kp and kp.Mode == "Always" then
        return true
    end
    if Library and Library.IsPicking then
        return false
    end
    local modsOk = true
    if kp and type(kp.Modifiers) == "table" and #kp.Modifiers > 0 then
        for i = 1, #kp.Modifiers do
            if not keyHeldValue(kp.Modifiers[i]) then
                modsOk = false
                break
            end
        end
    end
    local keyVal = liveKey(CFG.AimBotKey, "AimBotKey")
    if keyName(keyVal) == "" then
        return not CFG.AimBotKeyHold
    end
    if kp and (kp.Mode == "Hold" or kp.Mode == "Toggle") and st.lastKpMode ~= kp.Mode then
        st.lastKpMode = kp.Mode
        local wantHold = (kp.Mode == "Hold")
        if CFG.AimBotKeyHold ~= wantHold then
            CFG.AimBotKeyHold = wantHold
            pcall(function() if Toggles and Toggles.AimBotKeyHold then Toggles.AimBotKeyHold:SetValue(wantHold) end end)
        end
    end
    local down = modsOk and keyHeldValue(keyVal)
    local wasDown = st.wasDown
    st.wasDown = down
    if CFG.AimBotKeyHold then
        st.toggled = false
        return down
    end
    local blocked = UserInputService:GetFocusedTextBox() ~= nil
        or (CFG.AimBotMenuPause and TARGET.menuOpen())
    if down and not wasDown and not blocked then
        st.toggled = not st.toggled
    end
    return st.toggled == true
end

local function resolveAimKey(value)
    if typeof(value) == "EnumItem" then return value end
    local name = keyName(value)
    local special = TARGET.SPECIAL_INPUTS[name]
    if special then return special end
    local ok, code = pcall(function() return Enum.KeyCode[name] end)
    if ok and code then return code end
    local ok2, btn = pcall(function() return Enum.UserInputType[name] end)
    if ok2 and btn then return btn end
    return Enum.KeyCode.Q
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
    pcall(function() RunService:UnbindFromRenderStep("ZEX_AIMBOT_STEP") end)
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
        if not map or (map.__retryAt and os.clock() > map.__retryAt) then
            map = {}
            local found = 0
            for key, spec in pairs(specs) do
                local part = rigPart(char, info, spec[1])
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
            if found < 14 then
                map.__retryAt = os.clock() + 1.0
            end
            cache[char] = map
        end
        if (map.__found or 0) >= 10 then
            for key, att in pairs(map) do
                if key ~= "__found" and key ~= "__retryAt" and att and att.Parent then
                    j[key] = att.WorldPosition
                end
            end
            if j.lHip and j.rHip then
                j.pelvis = (j.lHip + j.rHip) * 0.5
            elseif j.lHip then
                j.pelvis = j.lHip
            elseif j.rHip then
                j.pelvis = j.rHip
            end
        end
        -- fill only missing joints via cached rigPart (zero uncached FindFirstChild per frame)
        if not (j.head and j.headTop) then
            local head = rigPart(char, info, "Head")
            j.head = j.head or (head and (head.CFrame * Vector3.new(0, -head.Size.Y * 0.5, 0)))
            j.headTop = j.headTop or edge(head, true)
        end
        if not j.neck then
            local upper = rigPart(char, info, "UpperTorso")
            j.neck = upper and (upper.CFrame * Vector3.new(0, upper.Size.Y * 0.5, 0))
        end
        j.chest = j.neck
        if not j.pelvis then
            local lower = rigPart(char, info, "LowerTorso")
            j.pelvis = lower and (lower.CFrame * Vector3.new(0, -lower.Size.Y * 0.5, 0))
        end
        if not (j.lShoulder and j.lElbow) then
            local luarm = rigPart(char, info, "LeftUpperArm")
            j.lShoulder = j.lShoulder or edge(luarm, true)
            j.lElbow = j.lElbow or edge(luarm, false)
        end
        if not j.lWrist then
            local llarm = rigPart(char, info, "LeftLowerArm")
            j.lWrist = edge(llarm, false)
        end
        if not j.lHand then
            local lhand = rigPart(char, info, "LeftHand")
            j.lHand = lhand and lhand.Position
        end
        if not (j.rShoulder and j.rElbow) then
            local ruarm = rigPart(char, info, "RightUpperArm")
            j.rShoulder = j.rShoulder or edge(ruarm, true)
            j.rElbow = j.rElbow or edge(ruarm, false)
        end
        if not j.rWrist then
            local rlarm = rigPart(char, info, "RightLowerArm")
            j.rWrist = edge(rlarm, false)
        end
        if not j.rHand then
            local rhand = rigPart(char, info, "RightHand")
            j.rHand = rhand and rhand.Position
        end
        if not (j.lHip and j.lKnee) then
            local luleg = rigPart(char, info, "LeftUpperLeg")
            j.lHip = j.lHip or edge(luleg, true)
            j.lKnee = j.lKnee or edge(luleg, false)
        end
        if not j.lAnkle then
            local llleg = rigPart(char, info, "LeftLowerLeg")
            j.lAnkle = edge(llleg, false)
        end
        if not j.lFoot then
            local lfoot = rigPart(char, info, "LeftFoot")
            j.lFoot = lfoot and lfoot.Position
        end
        if not (j.rHip and j.rKnee) then
            local ruleg = rigPart(char, info, "RightUpperLeg")
            j.rHip = j.rHip or edge(ruleg, true)
            j.rKnee = j.rKnee or edge(ruleg, false)
        end
        if not j.rAnkle then
            local rlleg = rigPart(char, info, "RightLowerLeg")
            j.rAnkle = edge(rlleg, false)
        end
        if not j.rFoot then
            local rfoot = rigPart(char, info, "RightFoot")
            j.rFoot = rfoot and rfoot.Position
        end
    else
        local head = rigPart(char, info, "Head")
        local torso = rigPart(char, info, "Torso")
        local larm = rigPart(char, info, "Left Arm")
        local rarm = rigPart(char, info, "Right Arm")
        local lleg = rigPart(char, info, "Left Leg")
        local rleg = rigPart(char, info, "Right Leg")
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

ESP_Z.segStrokes = setmetatable({}, { __mode = "k" })
function ESP_Z.placeSeg(f, x, y, w, h, col, outlineOn)
    f.Position = UDim2.fromOffset(x, y)
    f.Size = UDim2.fromOffset(math.max(w, 1), math.max(h, 1))
    setColor(f, "BackgroundColor3", col)
    local st = ESP_Z.segStrokes[f]
    if st and st.Enabled ~= outlineOn then
        st.Enabled = outlineOn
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
        ESP_Z.segStrokes[seg] = cs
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
    local visible = CFG.EspChams and TARGET.cachedSee(player, char) or true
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

        -- Bottom metadata: [Role] ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· 42m ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· Weapon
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
            local radiusSetting = tonumber(CFG.EspOOFRadius) or 210
            if CFG.SilentEnabled and CFG.SilentCircle then
                radiusSetting = tonumber(CFG.SilentFOV) or radiusSetting
            end
            local r = math.clamp(radiusSetting, 30, math.min(vp.X, vp.Y) * 0.45)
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
-- SILENT AIM (TERDSAK)
-- ============================================================
local WeaponConfig = nil
pcall(function()
    WeaponConfig = require(ReplicatedStorage:WaitForChild("RobRushWeapons", 10):WaitForChild("Config", 10))
end)

-- The server drops shots whose hit point is past the weapon's range, so every
-- silent aim candidate is gated by the equipped weapon's range.
local function weaponRange()
    local char = LocalPlayer.Character
    local id = char and char:GetAttribute("Weapon")
    local w = id and WeaponConfig and WeaponConfig[id]
    local r = w and tonumber(w.range)
    return (r and r > 0) and r or 650
end

-- ============================================================
-- SILENT AIM (TERDSAK MODULE)
-- ============================================================
-- Terdsak pipeline, ported to the Premium helpers:
--   target list (players + RRNpcs) -> screen-space FOV filter -> per-part
--   5-point visibility sweep -> camera rewrite inside GunFeel.computeShot.
-- The picker result is cached for 0.08s per mode, exactly like Terdsak.
local SA = {
    cacheAt = -1, cache = nil,
    autoAt = -1, auto = nil,
    shotAt = -1, shot = nil,
    hidden = setmetatable({}, { __mode = "k" }),
    velTrack = setmetatable({}, { __mode = "k" }),
    rigParts = setmetatable({}, { __mode = "k" }),
    npcList = {}, npcAt = -1,
    graceModel = nil, gracePick = nil, graceUntil = 0,
    autoGracePick = nil, autoGraceUntil = 0,
    pingSec = 0.075, pingAt = -1,
    forcedAimAt = -1, forcedWeapon = nil,
    budget = 0,
    target = nil,
}

-- Fast cached character/NPC hitbox lookup (auto-upgrades once RRHitHead/Hitbox_Chest attach).
function SA.getRig(model)
    local r = SA.rigParts[model]
    if r then
        local hrp = r.hrp
        if hrp and hrp.Parent == model then
            if r.hitReady or (os.clock() - r.at < 0.4) then
                return r
            end
        end
    end
    local rrHead = model:FindFirstChild("RRHitHead")
    local rrChest = model:FindFirstChild("Hitbox_Chest")
    r = {
        hum = model:FindFirstChildOfClass("Humanoid"),
        hrp = model:FindFirstChild("HumanoidRootPart"),
        head = rrHead or model:FindFirstChild("Head"),
        chest = rrChest or model:FindFirstChild("UpperTorso"),
        belly = model:FindFirstChild("Hitbox_Belly"),
        legs = model:FindFirstChild("Hitbox_Legs"),
        hitReady = (rrHead ~= nil and rrChest ~= nil),
        at = os.clock(),
    }
    SA.rigParts[model] = r
    return r
end

-- Live EMA-smoothed ping sampler (4Hz).
function SA.pingSeconds()
    local now = os.clock()
    if now - SA.pingAt < 0.25 then return SA.pingSec end
    SA.pingAt = now
    pcall(function()
        local item = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]
        local p = item and item:GetValue()
        if type(p) == "number" and p > 0 then
            local s = math.clamp(p / 1000, 0.012, 0.30)
            SA.pingSec = (SA.pingSec > 0) and (SA.pingSec * 0.72 + s * 0.28) or s
        end
    end)
    return SA.pingSec
end

-- 2nd-order kinematics tracker: samples over >=25ms replication windows (preventing sub-frame
-- division jitter), tracks smoothed acceleration (braking/cornering/strafe flips), and measures
-- directional stability cosine so straight runners/cars get full lead while ADAD jukes damp cleanly.
function SA.sampleKinematics(key, refPart, physVel)
    if not key or not refPart or not refPart:IsA("BasePart") then
        return physVel or Vector3.zero, physVel or Vector3.zero, 1, Vector3.zero
    end
    local now = os.clock()
    local pos = refPart.Position
    local raw = physVel or refPart.AssemblyLinearVelocity or Vector3.zero
    local rec = SA.velTrack[key]
    if not rec then
        rec = { pos = pos, vel = raw, smooth = raw, accel = Vector3.zero, stab = 1, at = now }
        SA.velTrack[key] = rec
        return raw, raw, 1, Vector3.zero
    end
    local dt = now - rec.at
    if dt < 0.024 then
        -- Within same replication window: blend fresh physics velocity without finite-difference spike
        if raw.Magnitude > 0.2 then
            return raw * 0.55 + rec.vel * 0.45, rec.smooth, rec.stab, rec.accel
        end
        return rec.vel, rec.smooth, rec.stab, rec.accel
    end
    if dt <= 0.40 then
        local fdVel = (pos - rec.pos) / dt
        local blended = (raw.Magnitude > 0.5) and (raw * 0.58 + fdVel * 0.42) or fdVel
        local prevSmooth = rec.smooth
        local prevHoriz = Vector3.new(prevSmooth.X, 0, prevSmooth.Z)
        local curHoriz = Vector3.new(blended.X, 0, blended.Z)
        local stab = 1
        if prevHoriz.Magnitude > 3.0 and curHoriz.Magnitude > 1.8 then
            local cosSim = math.clamp(prevHoriz.Unit:Dot(curHoriz.Unit), -1, 1)
            stab = math.clamp(0.26 + 0.74 * math.max(0, cosSim), 0.26, 1.0)
        elseif curHoriz.Magnitude < 1.8 and prevHoriz.Magnitude > 4.5 then
            stab = 0.28
        end
        local rawAccel = (blended - prevSmooth) / dt
        local horizAccel = Vector3.new(rawAccel.X, 0, rawAccel.Z)
        if horizAccel.Magnitude > 140 then
            horizAccel = horizAccel.Unit * 140
        end
        local alpha = math.clamp(dt / 0.050, 0.30, 0.85)
        rec.smooth = prevSmooth:Lerp(blended, alpha)
        rec.accel = rec.accel:Lerp(horizAccel, math.clamp(dt / 0.065, 0.25, 0.70))
        rec.vel = blended
        -- Drop stability immediately on reversal; recover smoothly on sustained runs
        local stabRate = (stab < rec.stab) and 0.85 or math.clamp(dt / 0.055, 0.30, 0.75)
        rec.stab = rec.stab + (stab - rec.stab) * stabRate
        rec.pos = pos
        rec.at = now
    else
        rec.pos = pos
        rec.vel = raw
        rec.smooth = raw
        rec.accel = Vector3.zero
        rec.stab = 1
        rec.at = now
    end
    return rec.vel, rec.smooth, rec.stab, rec.accel
end

-- Respect SilentPart order so Head aims head-first and Chest aims chest-first.
local SA_SEE = { "RRHitHead", "Head", "Hitbox_Chest", "UpperTorso", "Hitbox_Belly", "Hitbox_Legs" }
SA.seeChest = { "Hitbox_Chest", "UpperTorso", "HumanoidRootPart", "RRHitHead", "Head", "Hitbox_Belly", "Hitbox_Legs" }
SA.seeSeated = { "RRHitHead", "Head", "Hitbox_Chest", "UpperTorso" }

local SA_OFF = {
    Vector3.new(0, 0, 0),
    Vector3.new(0, 1, 0),
    Vector3.new(0, -1, 0),
    Vector3.new(1, 0, 0),
    Vector3.new(-1, 0, 0),
    Vector3.new(0, 0, 1),
    Vector3.new(0, 0, -1),
}

-- Compact 10-point 3D window grid for seated occupants: covers upper glass band + fore/aft (±Z)
-- + lateral (±X) with zero redundant overlap, tested via pure-Lua CarHit after a 1-ray wall precheck.
SA.offSeated = {
    Vector3.new(0, 0.26, 0),
    Vector3.new(0, 0.42, 0),
    Vector3.new(0, 0.06, 0),
    Vector3.new(0, 0.26, 0.42),
    Vector3.new(0, 0.26, -0.42),
    Vector3.new(0.38, 0.26, 0),
    Vector3.new(-0.38, 0.26, 0),
    Vector3.new(0.32, 0.38, 0.34),
    Vector3.new(-0.32, 0.38, -0.34),
    Vector3.new(0, -0.10, 0.34),
}

local function saPart(model, rig)
    rig = rig or SA.getRig(model)
    if TARGET.seated(model) then
        return rig.head or rig.chest or rig.hrp
    end
    if CFG.SilentPart == "Chest" then
        return rig.chest or rig.hrp
    elseif CFG.SilentPart == "Smart" then
        local hrp, head, chest = rig.hrp, rig.head, rig.chest
        local cam = currentCamera()
        if hrp and chest and cam then
            local dist = (hrp.Position - cam.CFrame.Position).Magnitude
            local vel = hrp.AssemblyLinearVelocity
            local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
            if (dist > 95 and speed > 24) or dist > 140 then
                return chest
            end
        end
        return head or chest or hrp
    end
    return rig.head or rig.hrp
end

-- Zero-allocation screen distance: projects primary part ONCE, and only checks extra body parts
-- when close (< 26 studs) or near the FOV rim (eliminates 85%+ projections when people enter POV).
function SA.screenDist(cam, cx, cy, rig, primaryPart, bodyDist, effFov)
    local best2 = nil
    if primaryPart then
        local sp, onScreen = cam:WorldToViewportPoint(primaryPart.Position)
        if sp.Z <= 0 then return nil end
        local dx, dy = sp.X - cx, sp.Y - cy
        local d2 = dx * dx + dy * dy
        if onScreen then best2 = d2 end
        -- Fast reject: at >26 studs, body height on screen is <115px; if primary part is far outside
        -- effFov + 125px, no other limb can reach the FOV circle.
        if bodyDist > 26 then
            local gate = effFov + 125
            if d2 > gate * gate then
                return best2 and math.sqrt(best2) or nil
            end
        end
    end
    local extras = { rig.head, rig.chest, rig.hrp, rig.legs }
    for i = 1, 4 do
        local p = extras[i]
        if p and p ~= primaryPart then
            local sp, onScreen = cam:WorldToViewportPoint(p.Position)
            if sp.Z > 0 and onScreen then
                local dx, dy = sp.X - cx, sp.Y - cy
                local d2 = dx * dx + dy * dy
                if not best2 or d2 < best2 then best2 = d2 end
            end
        end
    end
    return best2 and math.sqrt(best2) or nil
end

local function saRange()
    local char = LocalPlayer.Character
    local id = char and char:GetAttribute("Weapon")
    local w = id and WeaponConfig and WeaponConfig[id]
    if not w then return 650 end
    local r = tonumber(w.range)
    if r and r > 0 then return r end
    local rr = w.rr
    local base = rr and ((rr.dmg and tonumber(rr.dmg.range)) or tonumber(rr.range))
    if base and base > 0 then return base * 3.571428571428571 end
    return 650
end

-- Ultra-fast seated visibility solver (~2 Workspace raycasts total instead of 1,000+):
--   1. Coarse raycast excluding targetCar + occupants checks if a building wall blocks the car.
--   2. Pure-Lua CarHit.cast sweeps the 10 window samples in memory (muzzle first, then camera).
--   3. One confirmation raycast verifies no thin pole/prop blocks the winning window point.
function SA.visibleSeated(model, rig, ownCar)
    local anchor = rig.head or rig.chest or rig.hrp
    if not anchor then return nil end
    local cam = currentCamera()
    if not cam then return nil end

    local myChar = LocalPlayer.Character
    local myCar = myChar and TARGET.seatCar(myChar)
    local filter = { model, ownCar }
    if myChar and myChar ~= model then filter[#filter + 1] = myChar end
    if myCar and myCar ~= ownCar then filter[#filter + 1] = myCar end
    local params = TARGET.params
    params.FilterDescendantsInstances = filter

    local function worldClear(from, toPt)
        if typeof(from) ~= "Vector3" then return false end
        local d = toPt - from
        if d.Magnitude < 0.45 then return true end
        if SA.budget <= 0 then return false end
        SA.budget = SA.budget - 1
        local hit = TARGET.rayThrough(from, d, params)
        if not hit then return true end
        local hInst = hit.Instance
        if hInst:IsDescendantOf(ownCar) or hInst:IsDescendantOf(model) then
            return true
        end
        -- Ignore other passengers riding in the same target vehicle
        local hitChar = hInst:FindFirstAncestorOfClass("Model")
        if hitChar and hitChar ~= ownCar and TARGET.seatCar(hitChar) == ownCar then
            local fPass = { hitChar }
            for i = 1, #filter do fPass[#fPass + 1] = filter[i] end
            params.FilterDescendantsInstances = fPass
            local hitAfter = TARGET.rayThrough(from, d, params)
            params.FilterDescendantsInstances = filter
            if not hitAfter then return true end
            hInst = hitAfter.Instance
        end
        -- If hInst belongs to an external collider of ownCar, ignore it during the wall check
        -- (CarHit.cast below handles ownCar's window vs. pillar bodywork).
        local _, hitCar, kind = TARGET.carPerson(hInst, from, d, model, nil)
        if hitCar == ownCar then
            local fOwn = { hitCar, hInst }
            for i = 1, #filter do fOwn[#fOwn + 1] = filter[i] end
            params.FilterDescendantsInstances = fOwn
            local hitBehind = TARGET.rayThrough(from, d, params)
            params.FilterDescendantsInstances = filter
            return hitBehind == nil
        end
        if (kind == "through" or kind == "person") and hitCar then
            local f2 = { hitCar }
            for i = 1, #filter do f2[#f2 + 1] = filter[i] end
            params.FilterDescendantsInstances = f2
            local hit2 = TARGET.rayThrough(from, d, params)
            params.FilterDescendantsInstances = filter
            return hit2 == nil
        end
        return false
    end

    local anchorPos = anchor.Position
    local muzzle = TARGET.muzzlePos(anchorPos)
    local camPos = cam.CFrame.Position
    local muzzleWallClear = muzzle and worldClear(muzzle, anchorPos) or false
    local camWallClear = worldClear(camPos, anchorPos)
    if not muzzleWallClear and not camWallClear then
        -- Entire vehicle is behind a building wall or terrain hill: 2 rays total and done!
        return nil
    end

    local shape, chassis, noShape = TARGET.getCarShape(ownCar)
    if noShape or not shape or not chassis then
        return anchor, Vector3.new(0, anchor.Size.Y * 0.18, 0)
    end
    local carHit = carHitModule()
    if not carHit or type(carHit.cast) ~= "function" then
        return anchor, Vector3.new(0, anchor.Size.Y * 0.18, 0)
    end

    local cf = chassis.CFrame
    local origins = {}
    if muzzleWallClear and muzzle then origins[#origins + 1] = muzzle end
    if camWallClear and camPos then origins[#origins + 1] = camPos end

    local parts = { rig.head, rig.chest }
    local offsets = SA.offSeated
    local castWorked = false

    for oIdx = 1, #origins do
        local rayOrigin = origins[oIdx]
        local maxK = (oIdx == 1) and #offsets or math.min(6, #offsets)
        for pIdx = 1, 2 do
            local part = parts[pIdx]
            if part and part:IsA("BasePart") then
                local sz = part.Size
                local pcf = part.CFrame
                for k = 1, maxK do
                    local u = offsets[k]
                    local off = Vector3.new(u.X * sz.X, u.Y * sz.Y, u.Z * sz.Z)
                    local worldPt = pcf:PointToWorldSpace(off)
                    local delta = worldPt - rayOrigin
                    local dist = delta.Magnitude
                    if dist >= 0.5 then
                        local ok2, kind, _, person = pcall(carHit.cast, ownCar, shape, cf,
                            cf:PointToObjectSpace(rayOrigin), cf:VectorToObjectSpace(delta.Unit),
                            math.max(dist - 0.04, 0.35), myChar)
                        if ok2 then
                            castWorked = true
                            local pass = (kind == "through")
                                or (kind == "person" and (type(person) == "table" or typeof(person) == "RaycastResult")
                                    and typeof(person.Instance) == "Instance" and person.Instance:IsDescendantOf(model))
                            if pass and worldClear(rayOrigin, worldPt) then
                                return part, off
                            end
                        end
                    end
                end
            end
        end
    end

    -- Safety fallback if CarHit.cast threw due to executor identity / unindexed custom vehicle
    if not castWorked then
        return anchor, Vector3.new(0, anchor.Size.Y * 0.20, 0)
    end
    return nil
end

local function saVisible(model, origin, rig)
    rig = rig or SA.getRig(model)
    local ownCar = TARGET.seatCar(model)
    if ownCar then
        return SA.visibleSeated(model, rig, ownCar)
    end
    if (SA.hidden[model] or 0) > os.clock() then return nil end
    local useChest = (CFG.SilentPart == "Chest")
    local speed = 0
    local hrp = rig.hrp
    if hrp then
        local vel = hrp.AssemblyLinearVelocity
        speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
        if CFG.SilentPart == "Smart" and origin then
            local dist = (hrp.Position - origin).Magnitude
            if (dist > 95 and speed > 24) or dist > 140 then useChest = true end
        end
    end
    local order = useChest and SA.seeChest or SA_SEE
    for i = 1, #order do
        local part = model:FindFirstChild(order[i])
        if part and part:IsA("BasePart") then
            local sz = part.Size * 0.22
            local pcf = part.CFrame
            for k = 1, #SA_OFF do
                if SA.budget <= 0 then return nil end
                SA.budget = SA.budget - 1
                local off = SA_OFF[k] * sz
                if TARGET.canSeePoint(model, pcf:PointToWorldSpace(off), true) then
                    SA.hidden[model] = nil
                    return part, off
                end
            end
        end
    end
    if SA.budget > 0 and speed < 14 then
        SA.hidden[model] = os.clock() + 0.045
    end
    return nil
end

-- Role enemy test. Empty AutoShootRoles = auto by my role:
-- Police -> Criminal, Criminal -> Civilian/Police, Civilian -> Criminal.
local function saIsEnemy(t)
    if t.kind ~= "player" then return false end
    local roles = CFG.AutoShootRoles
    if type(roles) == "table" and #roles > 0 then
        for i = 1, #roles do
            if roles[i] == t.role then return true end
        end
        return false
    end
    local myRole = LocalPlayer:GetAttribute("RRRole")
    if myRole == "Police" then return t.role == "Criminal" end
    if myRole == "Criminal" then return t.role == "Civilian" or t.role == "Police" end
    if myRole == "Civilian" then return t.role == "Criminal" end
    return false
end

-- Throttled NPC cache (4Hz instead of 120Hz) + live player scan: eliminates massive table/bridge
-- churn when dozens of RRNpcs exist on the map.
local function saTargets()
    local out = {}
    local myParty = LocalPlayer:GetAttribute("RRParty")
    local myRole = LocalPlayer:GetAttribute("RRRole")
    if CFG.SilentSAPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local char, hum = getChar(plr)
                if char and hum then
                    local role = plr:GetAttribute("RRRole")
                    local ally = whitelisted(plr)
                    if not ally and myParty ~= nil and myParty ~= "" and plr:GetAttribute("RRParty") == myParty then ally = true end
                    if not ally and myRole == "Police" and role == "Police" then ally = true end
                    if not ally then
                        out[#out + 1] = { model = char, kind = "player", plr = plr, role = role, ally = false }
                    end
                end
            end
        end
    end
    if CFG.SilentSANpcs then
        local now = os.clock()
        if now - SA.npcAt >= 0.25 then
            SA.npcAt = now
            local list = {}
            local folder = Workspace:FindFirstChild("RRNpcs")
            if folder then
                for _, model in ipairs(folder:GetChildren()) do
                    if model:IsA("Model") then
                        local rig = SA.getRig(model)
                        local hum = rig.hum
                        if hum and hum.Health > 0 and model:GetAttribute("RRState") ~= "Dead" then
                            local kind = model:GetAttribute("RRKind") or model.Name
                            list[#list + 1] = { model = model, kind = "npc", civ = kind == "Civilian", role = kind, hum = hum }
                        end
                    end
                end
            end
            SA.npcList = list
        end
        local wantCiv = CFG.SilentSACivilians
        for i = 1, #SA.npcList do
            local n = SA.npcList[i]
            if (not n.civ or wantCiv) and n.model.Parent and n.hum and n.hum.Health > 0 then
                out[#out + 1] = n
            end
        end
    end
    return out
end

-- auto = true is the Auto Shoot pass: player-only, role enemy, not knocked,
-- within AutoShootMaxDist of the root. Manual pass ignores roles.
-- forceFresh = true bypasses the render cache at the exact instant a shot fires.
local function saPick(auto, forceFresh)
    if UserInputService:GetFocusedTextBox() then return nil end
    local cam = currentCamera(); if not cam then return nil end
    local now = os.clock()
    if not forceFresh then
        local last = auto and SA.autoAt or SA.cacheAt
        local cached = auto and SA.auto or SA.cache
        -- 35Hz render scan keeps CPU near 0% while targetMarkerStep projects at full FPS
        if now - last < 0.028 then return cached end
    elseif now - SA.shotAt < 0.003 and SA.shot ~= nil then
        return SA.shot
    end

    local vp = cam.ViewportSize
    local cx, cy = vp.X * 0.5, vp.Y * 0.5
    local camPos = cam.CFrame.Position
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local from = myRoot and myRoot.Position or camPos
    local maxRange = saRange() - 2
    local fov = math.clamp(tonumber(CFG.SilentFOV) or 150, 30, 600)
    local shootDist = math.clamp(tonumber(CFG.AutoShootMaxDist) or 250, 5, 1000)
    local rows = {}
    local inFovModels = {}
    SA.budget = 72

    for _, t in ipairs(saTargets()) do
        local allowed = true
        if auto then
            if not saIsEnemy(t) then
                allowed = false
            else
                local state = t.model:GetAttribute("RRState")
                if state == "Knocked" or state == "Arrested" or state == "Dead"
                    or t.model:GetAttribute("ArrestingSince") then
                    allowed = false
                end
            end
        end
        if allowed then
            local rig = SA.getRig(t.model)
            local anchor = rig.hrp or rig.head or rig.chest
            if anchor then
                local bodyDist = (anchor.Position - from).Magnitude
                if (not auto or bodyDist <= shootDist) and math.min(bodyDist, (anchor.Position - camPos).Magnitude) <= maxRange then
                    local part = saPart(t.model, rig)
                    if part then
                        if auto and not CFG.AutoShootUseFOV then
                            local k = (CFG.SilentPreferUp and t.model:GetAttribute("RRState") == "Knocked") and 1 or 0
                            rows[#rows + 1] = { t = t, part = part, rig = rig, d = bodyDist, k = k }
                            inFovModels[t.model] = t
                        else
                            local effFov = (bodyDist < 14) and math.max(fov, fov * (1 + (14 - bodyDist) * 0.045)) or fov
                            local d = SA.screenDist(cam, cx, cy, rig, part, bodyDist, effFov)
                            if d and d <= effFov then
                                local k = (CFG.SilentPreferUp and t.model:GetAttribute("RRState") == "Knocked") and 1 or 0
                                rows[#rows + 1] = { t = t, part = part, rig = rig, d = d, k = k }
                                inFovModels[t.model] = t
                            end
                        end
                    end
                end
            end
        end
    end

    -- Only sample kinematics on candidates actually inside FOV / AutoShoot range (typically 0-3 models!)
    for i = 1, #rows do
        local m = rows[i].t.model
        local seatCar = TARGET.seatCar(m)
        local _, chassis = TARGET.getCarShape(seatCar)
        local kinPart = chassis or rows[i].rig.hrp or rows[i].part
        if kinPart then
            SA.sampleKinematics(seatCar or m, kinPart)
        end
    end

    table.sort(rows, function(a, b)
        if a.k == b.k then return a.d < b.d end
        return a.k < b.k
    end)

    local result
    for i = 1, math.min(#rows, 4) do
        local r = rows[i]
        if r.part.Parent == r.t.model then
            local vpart, off = saVisible(r.t.model, from, r.rig)
            if vpart then
                result = { t = r.t, part = vpart, off = off }
                break
            end
            if not CFG.SilentVisible and not auto then
                result = { t = r.t, part = r.part }
                break
            end
        end
        if SA.budget <= 0 then break end
    end

    -- 140ms pillar-grace hold for moving vehicle occupants
    if result then
        if TARGET.seated(result.t.model) then
            if auto then
                SA.autoGracePick = result
                SA.autoGraceUntil = now + 0.14
            else
                SA.graceModel = result.t.model
                SA.gracePick = result
                SA.graceUntil = now + 0.14
            end
        elseif not auto then
            SA.graceModel = result.t.model
            SA.gracePick = result
            SA.graceUntil = now + 0.05
        end
    else
        local gp = auto and SA.autoGracePick or SA.gracePick
        local gUntil = auto and SA.autoGraceUntil or SA.graceUntil
        if gp and now < gUntil and gp.part and gp.part.Parent == gp.t.model and inFovModels[gp.t.model] then
            local rig = SA.getRig(gp.t.model)
            if rig.hum and rig.hum.Health > 0 and TARGET.seated(gp.t.model) then
                result = gp
            end
        end
    end

    if forceFresh then
        SA.shotAt, SA.shot = now, result
    end
    if auto then
        SA.autoAt, SA.auto = now, result
        SA.target = result and result.t.model or nil
    else
        SA.cacheAt, SA.cache = now, result
        SA.live = result
    end
    return result
end

-- Terdsak keeps a live manual pick every render so its ESP can paint the
-- current target. The marker is a single 2D frame (see TARGET MARKER below),
-- not a Highlight instance: highlighting the whole rig is what caused the lag.

GENV.__ZEX_SA_PICK = saPick
GENV.__ZEX_SA_TARGETS = saTargets
GENV.__ZEX_SA_ROLES = saIsEnemy
GENV.__ZEX_SA_RANGE = saRange
GENV.__ZEX_SA = SA
GENV.__ZEX_SILENT_TARGET = function() return SA.target end
GENV.__ZEX_WEAPON_RANGE = weaponRange
GENV.__ZEX_AIM_SOLVE = aimSolve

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

-- Wire exact server-validated GunFeel.tripod barrel helper into TARGET.muzzlePos so all
-- visibility checks originate from the real bullet spawn point rather than 3rd-person camera.
if GunFeel and type(GunFeel.tripod) == "function" and type(GunFeel.lerpTri) == "function" then
    TARGET.tripodOrigin = function(myChar, targetPos)
        local root = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not root or not root:IsA("BasePart") then return nil end
        local id = myChar:GetAttribute("Weapon")
        local w = id and WeaponConfig and WeaponConfig[id]
        local shotPos = w and type(w.rr) == "table" and w.rr.shotPos
        if not shotPos then return nil end
        local crouchFrac = (myChar:GetAttribute("RRCrouch") == true) and 1 or 0
        local okTri, shotTri = pcall(GunFeel.lerpTri, shotPos.stand, shotPos.crouch, crouchFrac)
        if not okTri or not shotTri then return nil end
        local rootPos = root.Position
        local d = targetPos - (rootPos + Vector3.new(0, 1.45, 0))
        if d.Magnitude < 0.2 then return nil end
        local okG, _, gp = pcall(GunFeel.tripod, rootPos, d.Unit, shotTri)
        return (okG and typeof(gp) == "Vector3") and gp or nil
    end
end

-- Solve exact tripod barrel origin + unit aim direction with 3 fixed-point iterations.
function SA.solveTripodShot(weaponCfg, characterPos, aimFrac, fallbackOrigin, fallbackDir, targetPt)
    local gunPos = fallbackOrigin
    local aimDir = fallbackDir
    if type(GunFeel) == "table" and type(GunFeel.tripod) == "function" and type(GunFeel.lerpTri) == "function"
        and type(weaponCfg) == "table" and type(weaponCfg.rr) == "table" and weaponCfg.rr.shotPos then
        local okTri, shotTri = pcall(GunFeel.lerpTri, weaponCfg.rr.shotPos.stand, weaponCfg.rr.shotPos.crouch, aimFrac or 0)
        if okTri and shotTri then
            local gp = (typeof(fallbackOrigin) == "Vector3" and fallbackOrigin) or (characterPos + Vector3.new(0, 1.45, 0))
            for _ = 1, 3 do
                local d = targetPt - gp
                if d.Magnitude <= 0.08 then break end
                local okG, _, nextGp = pcall(GunFeel.tripod, characterPos, d.Unit, shotTri)
                if not okG or typeof(nextGp) ~= "Vector3" then break end
                gp = nextGp
            end
            local finalDelta = targetPt - gp
            if finalDelta.Magnitude > 0.08 then
                gunPos = gp
                aimDir = finalDelta.Unit
            end
        end
    elseif typeof(gunPos) == "Vector3" and (targetPt - gunPos).Magnitude > 0.08 then
        aimDir = (targetPt - gunPos).Unit
    end
    return gunPos, aimDir
end

-- 2nd-order Auto-Prediction:
--   • Vehicles: exact circular-arc yaw integration + longitudinal accel/braking + radial approach guard.
--   • On-foot: transverse/radial decomposition relative to barrel ray + RTT+interp reconciliation +
--     instant strafe-reversal/deceleration damping + ground-clamped parabolic jump/fall gravity arc.
function SA.computeLeadDelta(tModel, tCar, rawPt, shooterOrigin)
    local rig = tModel and SA.getRig(tModel)
    local hum = rig and rig.hum
    local seat = hum and hum.SeatPart
    local isSeated = (seat ~= nil) or (tCar ~= nil)
    local rayVec = (typeof(shooterOrigin) == "Vector3") and (rawPt - shooterOrigin) or Vector3.new(0, 0, -35)
    local dist = math.max(rayVec.Magnitude, 0.5)
    local flatRay = Vector3.new(rayVec.X, 0, rayVec.Z)
    local rayDirH = (flatRay.Magnitude > 0.2) and flatRay.Unit or Vector3.new(0, 0, -1)
    local pingSec = SA.pingSeconds()
    local manualLead = tonumber(CFG.SilentPredict) or 0

    if isSeated then
        local _, chassis = TARGET.getCarShape(tCar)
        chassis = chassis or (seat and seat:IsA("BasePart") and seat)
        if not chassis or not chassis:IsA("BasePart") then return Vector3.zero, true end
        local linVel, smoothVel, _, accel = SA.sampleKinematics(tCar or tModel, chassis, chassis.AssemblyLinearVelocity)
        local useLin = linVel:Lerp(smoothVel, 0.25)
        local angVel = chassis.AssemblyAngularVelocity or Vector3.zero
        local relArm = rawPt - chassis.Position
        local pointVel = useLin + angVel:Cross(relArm)
        local vx, vz = pointVel.X, pointVel.Z
        local flatSpeed = math.sqrt(vx * vx + vz * vz)
        if flatSpeed < 1.5 and math.abs(pointVel.Y) < 2.0 then
            return Vector3.zero, true
        end

        local lead = manualLead
        if lead <= 0 then
            -- Full RTT + server->client vehicle replicator interpolation buffer (~58ms)
            local base = pingSec * 1.04 + 0.062
            local speedBoost = math.clamp((flatSpeed - 12) / 75, 0, 0.32)
            lead = math.clamp(base * (1 + speedBoost * 0.38), 0.075, 0.245)
            if dist < 14 then
                lead = lead * math.clamp(0.68 + 0.32 * (dist / 14), 0.68, 1.0)
            end
        end

        -- Exact analytic circular-arc integration for turning / drifting vehicles
        local wy = angVel.Y
        local dx, dz
        if math.abs(wy) > 0.08 and flatSpeed > 8 then
            local theta = math.clamp(wy * lead, -1.05, 1.05)
            local sinT, oneMinusCos = math.sin(theta), 1 - math.cos(theta)
            -- Roblox Y-up yaw: d/dt(v) = wy × v = (wy*vz, 0, -wy*vx)
            dx = (vx * sinT + vz * oneMinusCos) / wy
            dz = (vz * sinT - vx * oneMinusCos) / wy
        else
            dx = vx * lead
            dz = vz * lead
        end

        -- Longitudinal acceleration / braking compensation (prevents overshooting braking cars)
        if accel.Magnitude > 2.5 and flatSpeed > 5 then
            local moveDir = Vector3.new(vx / flatSpeed, 0, vz / flatSpeed)
            local longAcc = math.clamp(accel:Dot(moveDir), -85, 65)
            local accDisp = 0.28 * longAcc * lead * lead
            dx = dx + moveDir.X * accDisp
            dz = dz + moveDir.Z * accDisp
        end

        -- Prevent a vehicle ramming straight toward the shooter from crossing behind the gun barrel
        local horizDelta = Vector3.new(dx, 0, dz)
        local radialProj = horizDelta:Dot(rayDirH)
        local minFront = math.max(2.4, dist * 0.38)
        if dist + radialProj < minFront then
            horizDelta = horizDelta + rayDirH * (minFront - (dist + radialProj))
        end

        local dy = math.clamp(pointVel.Y * lead * 0.55, -2.5, 2.5)
        return Vector3.new(horizDelta.X, dy, horizDelta.Z), true
    end

    -- On-foot prediction: transverse/radial split + accel/decel awareness + floor-clamped gravity arc
    local refPart = rig and rig.hrp
    if not refPart or not refPart:IsA("BasePart") then return Vector3.zero, false end
    local instVel, smoothVel, stab, accel = SA.sampleKinematics(tModel, refPart, refPart.AssemblyLinearVelocity)
    local vel = instVel:Lerp(smoothVel, 1 - stab * 0.60)
    local horiz = Vector3.new(vel.X, 0, vel.Z)
    local horizSpeed = horiz.Magnitude
    local vertSpeed = vel.Y
    if horizSpeed < 1.1 and math.abs(vertSpeed) < 2.8 then
        return Vector3.zero, false
    end

    local lead = manualLead
    if lead <= 0 then
        -- Server-time hitboxes require full RTT + Humanoid network interpolation (~52ms)
        local base = pingSec * 0.96 + 0.052
        local speedBoost = math.clamp((horizSpeed - 10) / 32, 0, 0.28)
        lead = math.clamp(base * (1 + speedBoost * 0.28), 0.065, 0.215)
    end

    -- Deceleration damping: if target is actively braking or reversing a strafe, trim lead immediately
    local decelFactor = 1.0
    if horizSpeed > 2.5 and accel.Magnitude > 4.0 then
        local alongAcc = accel:Dot(horiz.Unit)
        if alongAcc < -12 then
            decelFactor = math.clamp(1.0 + alongAcc / 110, 0.48, 1.0)
        elseif alongAcc > 10 and stab > 0.8 then
            decelFactor = math.clamp(1.0 + alongAcc / 220, 1.0, 1.12)
        end
    end

    -- Decompose horizontal velocity into transverse (cross-screen) and radial (along barrel ray)
    local radialSpeed = horiz:Dot(rayDirH)
    local radialVel = rayDirH * radialSpeed
    local transVel = horiz - radialVel

    local cqcScale = 1.0
    if dist < 26 then
        local u = math.clamp((dist - 3.0) / 23.0, 0, 1)
        cqcScale = 0.42 + 0.58 * (u * u * (3 - 2 * u))
    end

    local transLead = lead * cqcScale * math.max(stab, 0.45) * decelFactor
    local radialLead = lead * math.clamp(cqcScale * 0.85, 0.25, 0.95) * math.max(stab, 0.50)
    local horizDelta = transVel * transLead + radialVel * radialLead

    -- CQC hitbox envelope + anti-barrel-flip guard when an enemy sprints straight into your face
    if dist < 24 then
        local maxTrans = math.clamp(dist * 0.105, 0.48, 2.55)
        local transDelta = transVel * transLead
        if transDelta.Magnitude > maxTrans then
            transDelta = transDelta.Unit * maxTrans
        end
        local radDisp = radialSpeed * radialLead
        local minFront = math.max(2.0, dist * 0.42)
        if dist + radDisp < minFront then
            radDisp = minFront - dist
        end
        horizDelta = transDelta + rayDirH * radDisp
    end

    local vertDelta = 0
    if math.abs(vertSpeed) > 2.8 then
        local g = Workspace.Gravity or 196.2
        local vLead = lead * math.clamp(cqcScale, 0.55, 1.0)
        -- Parabolic vertical displacement with floor clamp so falling targets don't aim underground
        vertDelta = vertSpeed * (vLead * 0.58) - 0.5 * g * (vLead * 0.48) * (vLead * 0.48)
        if vertSpeed < 0 and hum and hum.FloorMaterial ~= Enum.Material.Air then
            vertDelta = 0
        else
            vertDelta = math.clamp(vertDelta, -1.05, 0.95)
        end
    end

    return Vector3.new(horizDelta.X, vertDelta, horizDelta.Z), false
end

-- Re-verify vehicle window penetration at the FUTURE predicted angle (virtualOrigin = gunPos - leadDelta)
-- using pure-Lua cached CarHit shapes while keeping gunPos strictly on GunFeel.tripod.
function SA.resolveCarWindowPoint(tModel, tCar, preferredPart, preferredRawPt, gunPos, leadDelta)
    if not tModel or not tCar or typeof(gunPos) ~= "Vector3" then return preferredRawPt end
    local virtualOrigin = gunPos - leadDelta
    local d0 = preferredRawPt - virtualOrigin
    if d0.Magnitude >= 0.5 then
        local _, _, kind0 = TARGET.carPerson(nil, virtualOrigin, d0, tModel, tCar)
        if kind0 == "person" or kind0 == "through" then
            return preferredRawPt
        end
    end
    local rig = SA.getRig(tModel)
    local parts = { preferredPart, rig.head, rig.chest }
    local offsets = SA.offSeated
    local seen = {}
    for i = 1, 3 do
        local part = parts[i]
        if part and not seen[part] and part:IsA("BasePart") then
            seen[part] = true
            local sz = part.Size
            local pcf = part.CFrame
            for k = 1, #offsets do
                local u = offsets[k]
                local off = Vector3.new(u.X * sz.X, u.Y * sz.Y, u.Z * sz.Z)
                local candPt = pcf:PointToWorldSpace(off)
                local dc = candPt - virtualOrigin
                if dc.Magnitude >= 0.5 then
                    local _, _, kindC = TARGET.carPerson(nil, virtualOrigin, dc, tModel, tCar)
                    if kindC == "person" or kindC == "through" then
                        return candPt
                    end
                end
            end
        end
    end
    return preferredRawPt
end

-- ============================================================
-- SILENT AIM (HOOKS GunFeel.computeShot — Rob Rush v2 compatible)
-- ============================================================
-- Uses GunFeel.tripod(character, aimDir, shotPos) directly for inputOrigin so
-- the shot ALWAYS spawns at the server-validated gun barrel position (~1.6 studs
-- from torso) at EVERY angle and distance — eliminating 3rd-person camera
-- sideways drift (which server v2 rejects) and close-range v70 overshoot.
if GunFeel and type(GunFeel.computeShot) == "function" then
    GunFeel.__ZEX_ORIG_COMPUTE = GunFeel.__ZEX_ORIG_COMPUTE or GunFeel.computeShot
    SA.combatRemote = ReplicatedStorage:FindFirstChild("RobRushWeapons")
        and ReplicatedStorage.RobRushWeapons:FindFirstChild("Combat")
    local installed = pcall(function()
        GunFeel.computeShot = function(weaponCfg, character, aimFrac, camCF, aimed, ignore)
            local picked, rawPt = nil, nil
            if CFG.SilentEnabled and typeof(camCF) == "CFrame" and not UserInputService:GetFocusedTextBox() then
                -- Resolve fresh at shot time so CQC motion and fast vehicles have zero cache lag
                local r = (CFG.AutoShootEnabled and not CFG.AutoShootUseFOV)
                    and (saPick(true, true) or saPick(false, true))
                    or saPick(false, true)
                if r and r.part and r.part.Parent then
                    rawPt = r.part.CFrame:PointToWorldSpace(r.off or Vector3.zero)
                    picked = r
                end
            end
            -- Zero spread upvalue on GunFeel.spread whenever NoSpread is on OR Silent Aim is rewriting
            -- the shot so rapid CQC hipfire never drifts off the solved hitbox vector.
            if (CFG.NoSpread or picked ~= nil) and type(GunFeel.spread) == "function" and type(debug) == "table" then
                local okUp, up = pcall(debug.getupvalue, GunFeel.spread, 1)
                if okUp and type(up) == "table" then up.value = 0 end
            end
            local spec = GunFeel.__ZEX_ORIG_COMPUTE(weaponCfg, character, aimFrac, camCF, aimed, ignore)
            if picked and rawPt and type(spec) == "table" and typeof(character) == "Vector3" then
                local tModel = picked.t and picked.t.model
                local tCar = tModel and TARGET.seatCar(tModel)
                local seedOrigin = (typeof(spec.inputOrigin) == "Vector3" and spec.inputOrigin) or (character + Vector3.new(0, 1.45, 0))
                local leadDelta, isSeated = SA.computeLeadDelta(tModel, tCar, rawPt, seedOrigin)
                local targetPoint = rawPt + leadDelta

                local gunPos, aimDir = SA.solveTripodShot(weaponCfg, character, aimFrac, spec.inputOrigin, spec.inputDir, targetPoint)

                -- For moving/parked vehicles, ensure the future barrel-to-target ray clears car pillars
                -- by re-selecting an open-window hitbox sample while preserving exact tripod gunPos.
                if isSeated and tCar and typeof(gunPos) == "Vector3" then
                    local clearRawPt = SA.resolveCarWindowPoint(tModel, tCar, picked.part, rawPt, gunPos, leadDelta)
                    if (clearRawPt - rawPt).Magnitude > 0.01 then
                        rawPt = clearRawPt
                        leadDelta = SA.computeLeadDelta(tModel, tCar, rawPt, gunPos)
                        targetPoint = rawPt + leadDelta
                        gunPos, aimDir = SA.solveTripodShot(weaponCfg, character, aimFrac, spec.inputOrigin, spec.inputDir, targetPoint)
                    end
                end

                if typeof(gunPos) == "Vector3" and typeof(aimDir) == "Vector3" then
                    spec.origin = gunPos
                    spec.inputOrigin = gunPos
                    spec.inputDir = aimDir
                    spec.dir = aimDir
                    spec.start = 0
                    if type(spec.pellets) == "table" then
                        for i = 1, #spec.pellets do spec.pellets[i] = aimDir end
                    end
                    if SA.combatRemote and SA.combatRemote:IsA("RemoteEvent") then
                        pcall(function()
                            local now = os.clock()
                            local curWep = LocalPlayer.Character and LocalPlayer.Character:GetAttribute("Weapon")
                            if (CFG.NoSpread or CFG.SilentEnabled) and (not SA.forcedAim or curWep ~= SA.forcedWeapon or (now - SA.forcedAimAt) > 0.4) then
                                SA.forcedAim = true
                                SA.forcedAimAt = now
                                SA.forcedWeapon = curWep
                                SA.combatRemote:FireServer("aimstate", true, false)
                            end
                            local aimModel = (tModel and tModel:GetAttribute("RRKind")) and tModel or nil
                            SA.combatRemote:FireServer("aim", aimModel, aimDir, gunPos)
                        end)
                    end
                    local stats = GENV.__ZEX_STATS
                    if stats then
                        stats.computeAims = (stats.computeAims or 0) + 1
                        stats.lastAim = math.floor((targetPoint - gunPos).Magnitude)
                    end
                end
            end
            return spec
        end
    end)
    GunFeel.__ZEX_COMPUTE_HOOKED = installed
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
    -- Terdsak never touches castPellet: the shot direction already comes from
    -- computeShot, so this hook only draws the tracer and pins NoSpread.
    return baseCast(spec, pelletDir)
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
-- NO RECOIL / NO SHAKE / NO SPREAD (Terdsak hooks)
-- ============================================================
local RECOIL_HOOKED = 0
local RECOIL_ORIG = {}
if GunFeel then
    GunFeel.__ZEX_ORIG_RECOIL = GunFeel.__ZEX_ORIG_RECOIL or {
        recoilStep = GunFeel.recoilStep,
        recoilShot = GunFeel.recoilShot,
        kickShot = GunFeel.kickShot,
        pointKick = GunFeel.pointKick,
        bodyKick = GunFeel.bodyKick,
    }
    RECOIL_ORIG = GunFeel.__ZEX_ORIG_RECOIL
    local originalStep = RECOIL_ORIG.recoilStep
    local originalShot = RECOIL_ORIG.recoilShot
    local originalKick = RECOIL_ORIG.kickShot
    local originalPoint = RECOIL_ORIG.pointKick
    local originalBody = RECOIL_ORIG.bodyKick
    local function install(name, fn)
        local ok = pcall(function() GunFeel[name] = fn end)
        if ok then RECOIL_HOOKED = RECOIL_HOOKED + 1 else warn("[Zex Hub] " .. name .. " hook failed") end
    end
    if type(originalStep) == "function" then install("recoilStep", function(a1, a2) if CFG.NoRecoil then return Vector2.zero end return originalStep(a1, a2) end) end
    if type(originalShot) == "function" then install("recoilShot", function(a1) if CFG.NoRecoil then return end return originalShot(a1) end) end
    if type(originalKick) == "function" then install("kickShot", function(...) if CFG.NoCameraKick then return end return originalKick(...) end) end
    if type(originalPoint) == "function" then install("pointKick", function(...) if CFG.NoRecoil then return end return originalPoint(...) end) end
    if type(originalBody) == "function" then install("bodyKick", function(char, ...) if CFG.NoRecoil and char == LocalPlayer.Character then return end return originalBody(char, ...) end) end
end

GENV.__ZEX_HOOKS = { cast = HOOK_INSTALLED, recoil = RECOIL_HOOKED }

-- ============================================================
-- AIMBOT (MOUSE)
-- ============================================================
local AIMBOT = { target = nil, part = nil, char = nil, ticks = 0, maxStep = 320, sentX = 0, sentY = 0 }
GENV.__ZEX_AIMBOT = AIMBOT

-- ============================================================
-- GUN CONFIG OVERRIDES (Terdsak rate module)
-- ============================================================
-- CombatClient reads Config[id] on every shot. Rapid Fire scales rpm up and
-- rr.cd down for every gun; Full Auto swaps the fire mode; Instant Reload
-- collapses the reload and shell timers. Originals persist on GENV so a
-- second execution restores clean stock values before applying.
AIMBOT.rate = { base = GENV.__ZEX_GUNRATE_BASE or {}, sig = nil }
GENV.__ZEX_GUNRATE_BASE = AIMBOT.rate.base

AIMBOT.rateApply = function()
    local cfg = WeaponConfig
    if type(cfg) ~= "table" then return end
    local rapid = CFG.RapidFireEnabled and true or false
    local mult = rapid and math.clamp(tonumber(CFG.RapidMult) or 2, 1, 4) or 1
    local auto = CFG.FullAutoGuns and true or false
    local ireload = CFG.InstantReload and true or false
    local base = AIMBOT.rate.base
    for id, w in pairs(cfg) do
        if type(w) == "table" and (w.kind == "gun" or type(w.rr) == "table") then
            local b = base[id]
            if not b then
                b = {
                    rpm = type(w.rpm) == "number" and w.rpm or nil,
                    cd = type(w.rr) == "table" and type(w.rr.cd) == "number" and w.rr.cd or nil,
                    mode = w.mode,
                    auto = type(w.rr) == "table" and w.rr.auto or nil,
                    rt = type(w.reloadTime) == "number" and w.reloadTime or nil,
                    pre = type(w.shells) == "table" and type(w.shells.preTime) == "number" and w.shells.preTime or nil,
                    cast = type(w.shells) == "table" and type(w.shells.castTime) == "number" and w.shells.castTime or nil,
                }
                base[id] = b
            end
            if b.rpm and type(w.rpm) == "number" then w.rpm = b.rpm * mult end
            if type(w.rr) == "table" then
                if b.cd then w.rr.cd = b.cd / mult end
                if b.auto ~= nil then w.rr.auto = auto or b.auto end
            end
            if b.mode ~= nil then w.mode = auto and "auto" or b.mode end
            if b.rt then w.reloadTime = ireload and 0.05 or b.rt end
            if type(w.shells) == "table" then
                if b.pre then w.shells.preTime = ireload and 0.02 or b.pre end
                if b.cast then w.shells.castTime = ireload and 0.05 or b.cast end
            end
        end
    end
end
GENV.__ZEX_GUNRATE_APPLY = AIMBOT.rateApply

AIMBOT.rateRestore = function()
    local cfg = WeaponConfig
    local base = AIMBOT.rate.base
    if type(cfg) == "table" then
        for id, b in pairs(base) do
            local w = cfg[id]
            if type(w) == "table" then
                if b.rpm and type(w.rpm) == "number" then w.rpm = b.rpm end
                if type(w.rr) == "table" then
                    if b.cd then w.rr.cd = b.cd end
                    if b.auto ~= nil then w.rr.auto = b.auto end
                end
                if b.mode ~= nil then w.mode = b.mode end
                if b.rt then w.reloadTime = b.rt end
                if type(w.shells) == "table" then
                    if b.pre then w.shells.preTime = b.pre end
                    if b.cast then w.shells.castTime = b.cast end
                end
            end
        end
        AIMBOT.rate.base = {}
        GENV.__ZEX_GUNRATE_BASE = AIMBOT.rate.base
    end
    AIMBOT.rate.sig = nil
end
-- the unload path keeps calling the old name
AIMBOT.rapidRestore = AIMBOT.rateRestore

AIMBOT.rapidStep = function()
    local sig = table.concat({
        tostring(CFG.RapidFireEnabled and 1 or 0),
        tostring(tonumber(CFG.RapidMult) or 2),
        tostring(CFG.FullAutoGuns and 1 or 0),
        tostring(CFG.InstantReload and 1 or 0),
    }, ":")
    if AIMBOT.rate.sig == sig then return end
    AIMBOT.rate.sig = sig
    AIMBOT.rateApply()
end

local function aimbotPick()
    local cam = currentCamera(); if not cam then return nil end
    local vp = cam.ViewportSize
    local freeMouse = (UserInputService.MouseBehavior == Enum.MouseBehavior.Default) and (CFG.AimBotMethod == "Mouse")
    local ref = freeMouse and cursorRef() or Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local fov = math.clamp(tonumber(CFG.AimBotFOV) or 350, 15, 600) * (vp.Y / 1080)
    local predict = tonumber(CFG.AimBotPredict) or 0
    local maxDist = tonumber(CFG.AimBotMaxDist) or 0
    local camPos = cam.CFrame.Position
    local partChoice = (type(CFG.AimBotPart) == "string" and CFG.AimBotPart ~= "") and CFG.AimBotPart or "Head"
    local myParty = LocalPlayer:GetAttribute("RRParty")
    local inCone = 0
    local best, bestPart, bestChar, bestScore, bestScreen

    local function evaluateModel(char, hum, player)
        local part, base = aimSolve(char, partChoice, ref)
        if not part or not base then return end
        if maxDist > 0 and (base - camPos).Magnitude > maxDist then return end
        if player then
            if myParty ~= nil and myParty ~= "" and player:GetAttribute("RRParty") == myParty then return end
            if not TARGET.valid(player, part, CFG.AimBotTeam, nil, char, hum) then return end
        else
            if not hum or hum.Health <= 0 or char:GetAttribute("RRState") == "Dead" then return end
            if CFG.IgnoreDowned and TARGET.downed(char) then return end
        end

        local point = base
        if predict > 0 then
            local seatCar = TARGET.seatCar(char)
            local _, chassis = TARGET.getCarShape(seatCar)
            local velPart = chassis or char:FindFirstChild("HumanoidRootPart") or part
            local vel = (velPart and velPart:IsA("BasePart") and velPart.AssemblyLinearVelocity) or Vector3.zero
            point = point + Vector3.new(vel.X, vel.Y * 0.45, vel.Z) * predict
        end

        local sp, onScreen = cam:WorldToViewportPoint(point)
        if not (onScreen and sp.Z > 0) then return end
        local screen = Vector2.new(sp.X, sp.Y)
        local distPx = (screen - ref).Magnitude
        local isSticky = (AIMBOT.lockedChar ~= nil and char == AIMBOT.lockedChar)
        local limitFov = isSticky and (fov * 1.35) or fov
        if distPx > limitFov then return end

        inCone = inCone + 1
        -- Give active sticky target a gentle hysteresis bonus so aim doesn't bounce between overlapping enemies
        local score = isSticky and (distPx * 0.72) or distPx
        if not bestScore or score < bestScore then
            local visOk = true
            if CFG.AimBotVisible then
                local ownCar = TARGET.seatCar(char)
                if ownCar then
                    visOk = SA.visibleSeated(char, SA.getRig(char), ownCar) ~= nil
                elseif player then
                    visOk = TARGET.cachedSee(player, char)
                else
                    visOk = TARGET.canSeePoint(char, base, false)
                end
            end
            if visOk then
                best, bestPart, bestChar, bestScore, bestScreen = point, part, char, score, screen
            end
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char, hum = getChar(player)
            if char then
                evaluateModel(char, hum, player)
            end
        end
    end

    -- Also target Rob Rush heist NPCs (guards / police / civilians) using the 4Hz cached NPC list
    if CFG.SilentSANpcs then
        local now = os.clock()
        if now - SA.npcAt >= 0.25 then
            pcall(saTargets)
        end
        local wantCiv = CFG.SilentSACivilians
        for i = 1, #SA.npcList do
            local n = SA.npcList[i]
            if (not n.civ or wantCiv) and n.model and n.model.Parent and n.hum and n.hum.Health > 0 then
                evaluateModel(n.model, n.hum, nil)
            end
        end
    end

    AIMBOT.inCone = inCone
    if not best then
        AIMBOT.lockedChar = nil
        return nil
    end
    AIMBOT.lockedChar = bestChar
    return best, bestPart, bestChar, bestScreen, ref
end

local function aimbotRelease()
    AIMBOT.target, AIMBOT.part, AIMBOT.char = nil, nil, nil
    AIMBOT.lockedChar = nil
    AIMBOT.remX, AIMBOT.remY = 0, 0
    AIMBOT.probeFrames = 0
    AIMBOT.prevLook = nil
end

local function aimbotStep(dt)
    AIMBOT.ticks = (AIMBOT.ticks or 0) + 1
    if not CFG.AimBotEnabled then
        aimbotRelease()
        local st = GENV.__ZEX_AIM_KEY; if st then st.toggled = false end
        DIAG.aim = 1; return
    end
    if not aimbotKeyDown() then
        aimbotRelease()
        DIAG.aim = 2; return
    end
    DIAG.aimAt = os.clock(); DIAG.aimHits = (DIAG.aimHits or 0) + 1
    if UserInputService:GetFocusedTextBox() then aimbotRelease(); DIAG.aim = 3; return end
    if CFG.AimBotMenuPause and TARGET.menuOpen() then aimbotRelease(); DIAG.aim = 4; return end

    local point, part, char, screen, ref = aimbotPick()
    AIMBOT.target, AIMBOT.part, AIMBOT.char = point, part, char
    if not point then DIAG.aim = (AIMBOT.inCone or 0) > 0 and 8 or 6; return end

    local cam = currentCamera(); if not cam then DIAG.aim = 5; return end
    local camPos = cam.CFrame.Position
    if (point - camPos).Magnitude < 0.5 then DIAG.aim = 7; return end

    local smooth = math.clamp(tonumber(CFG.AimBotSmooth) or 50, 1, 100)
    local clampedDt = math.clamp(dt or 0.016, 0.001, 0.1)
    local rate = 6 + (smooth / 100) ^ 1.65 * 120
    local k = (smooth >= 100) and 1 or (1 - math.exp(-rate * clampedDt))

    local method = CFG.AimBotMethod or "Auto"
    local moveFn = mousemoverel or (Input and type(Input.MoveMouse) == "function" and Input.MoveMouse) or nil
    local mouseLocked = UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default

    -- Auto probes relative mouse delta first when cursor is locked; if the executor's mousemoverel
    -- is missing, unlocked, or fails to rotate Camera.CFrame across 4 active frames, falls back to Camera CFrame.
    local useCamera = (method == "Camera")
        or (type(moveFn) ~= "function")
        or (method == "Auto" and (not mouseLocked or AIMBOT.mouseDead == true))

    if not useCamera and method == "Auto" and AIMBOT.prevLook then
        local moved = (cam.CFrame.LookVector - AIMBOT.prevLook).Magnitude
        if moved > 0.0002 then
            AIMBOT.mouseVerified = true
            AIMBOT.probeFrames = 0
        elseif not AIMBOT.mouseVerified then
            AIMBOT.probeFrames = (AIMBOT.probeFrames or 0) + 1
            if AIMBOT.probeFrames >= 4 then
                AIMBOT.mouseDead = true
                useCamera = true
            end
        end
    end

    if useCamera then
        local goalCF = CFrame.lookAt(camPos, point)
        cam.CFrame = (k >= 0.999) and goalCF or cam.CFrame:Lerp(goalCF, math.clamp(k * 0.85, 0.02, 1))
        DIAG.aim = 0
        DIAG.aimMode = "Camera"
        return
    end

    local vp = cam.ViewportSize
    local origin2D = ref or Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local dx, dy = screen.X - origin2D.X, screen.Y - origin2D.Y
    if math.abs(dx) < 0.35 and math.abs(dy) < 0.35 then
        AIMBOT.prevLook = nil
        DIAG.aim = 0
        return
    end

    local stepX, stepY = dx * k, dy * k
    local maxStep = math.clamp(tonumber(CFG.AimBotStrength) or AIMBOT.maxStep, 40, 900)
    local mag = math.sqrt(stepX * stepX + stepY * stepY)
    if mag > maxStep then
        local scale = maxStep / mag
        stepX, stepY = stepX * scale, stepY * scale
    end

    -- Sub-pixel remainder accumulation prevents C++ (int) cast in mousemoverel from creating a deadzone
    local totX = stepX + (AIMBOT.remX or 0)
    local totY = stepY + (AIMBOT.remY or 0)
    local sendX = (totX >= 0) and math.floor(totX) or math.ceil(totX)
    local sendY = (totY >= 0) and math.floor(totY) or math.ceil(totY)
    AIMBOT.remX = totX - sendX
    AIMBOT.remY = totY - sendY

    if sendX ~= 0 or sendY ~= 0 then
        if math.abs(sendX) + math.abs(sendY) >= 2 then
            AIMBOT.prevLook = cam.CFrame.LookVector
        end
        AIMBOT.sentX, AIMBOT.sentY = sendX, sendY
        pcall(moveFn, sendX, sendY)
    end
    DIAG.aim = 0
    DIAG.aimMode = "Mouse"
end

pcall(function()
    RunService:UnbindFromRenderStep("ZEX_AIMBOT_STEP")
    RunService:BindToRenderStep("ZEX_AIMBOT_STEP", Enum.RenderPriority.Camera.Value + 5, aimbotStep)
end)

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
    if TARGET.menuOpen() then TRIG.player = nil; DIAG.trig = 3; return end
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
-- AUTO SHOOT (TERDSAK)
-- ============================================================
-- Holds the left button while the auto picker returns an enemy player inside
-- the screen FOV and AutoShootMaxDist. Terdsak drives the same picker the
-- silent aim uses, with auto=true (role enemy, standing, distance gate).
AIMBOT.auto = { armed = false, held = false, wasKey = false, target = nil, targetName = nil, sprintUntil = 0 }

local function saClick(down)
    local vp = viewport()
    local ok = pcall(function()
        game:GetService("VirtualInputManager"):SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, down, game, 0)
    end)
    if ok then return end
    if down then
        if type(mouse1press) == "function" then pcall(mouse1press) end
    elseif type(mouse1release) == "function" then
        pcall(mouse1release)
    end
end

AIMBOT.autoRelease = function()
    local S = AIMBOT.auto
    if not S.held then return end
    S.held = false
    saClick(false)
end

AIMBOT.autoStep = function()
    local S = AIMBOT.auto
    local blocked = UserInputService:GetFocusedTextBox() ~= nil

    -- Auto Shoot Key toggles the feature, same as Terdsak's keybind callback.
    local key = keyHeldValue(liveKey(CFG.AutoShootKey, "AutoShootKey"))
    local wasKey = S.wasKey
    S.wasKey = key
    if key and not wasKey and not blocked then
        CFG.AutoShootEnabled = not CFG.AutoShootEnabled
        pcall(function()
            local t = Toggles and Toggles.AutoShootEnabled
            if t and t.SetValue then t:SetValue(CFG.AutoShootEnabled) end
        end)
        cfgSave()
    end

    S.armed = false
    if not CFG.AutoShootEnabled then AIMBOT.autoRelease(); S.target = nil; SA.target = nil; DIAG.auto = 1; return end
    if blocked or TARGET.menuOpen() then AIMBOT.autoRelease(); DIAG.auto = 2; return end

    local char = LocalPlayer.Character
    local weapon = char and char:GetAttribute("Weapon")
    if not char or not weapon or weapon == "Fists" or char:GetAttribute("RRState") == "Knocked" then
        AIMBOT.autoRelease(); S.target = nil; DIAG.auto = 3; return
    end

    local r = saPick(true)
    if r then
        S.armed = true
        S.target = r.t.model
        S.targetName = r.t.plr and r.t.plr.Name or r.t.model.Name
        DIAG.auto = 0
        DIAG.autoTarget = S.targetName
        if not S.held then
            saClick(true)
            S.held = true
        end
    else
        S.target = nil
        DIAG.auto = 4
        AIMBOT.autoRelease()
    end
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
    if on then if FLY.start() then Library:Notify({Title = "Fly ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· RISKY", Description = "W A S D ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· Space up ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· Left Ctrl down ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· can raise RRACStrikes", Time = 6}); return true else Library:Notify({Title = "Fly ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· RISKY", Description = "No living character. Respawn first.", Time = 4}); return false end end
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

-- ============================================================
-- SILENT AIM TARGET MARKER (2D tactical reticle, no text/Highlight)
-- ============================================================
local TARGET_MARK = {
    root = nil,
    brackets = nil,
    diamond = nil,
    dot = nil,
    x = -1, y = -1, w = -1, h = -1,
    hx = -1, hy = -1,
    model = nil,
}

function TARGET_MARK.make()
    local gui = overlayGui()
    local root = Instance.new("Frame")
    root.Name = "ZEX_TARGET_MARK"
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Size = UDim2.fromScale(1, 1)
    root.Visible = false
    root.ZIndex = 3
    root.Parent = gui

    local accent = Color3.fromRGB(255, 64, 96)
    local brackets = {}
    -- 4 corners, each with a subtle dark backing + crisp accent bar
    for i = 1, 4 do
        local hBg = Instance.new("Frame")
        hBg.BackgroundColor3 = Color3.fromRGB(8, 10, 14)
        hBg.BackgroundTransparency = 0.35
        hBg.BorderSizePixel = 0
        hBg.ZIndex = 3
        hBg.Parent = root

        local vBg = Instance.new("Frame")
        vBg.BackgroundColor3 = Color3.fromRGB(8, 10, 14)
        vBg.BackgroundTransparency = 0.35
        vBg.BorderSizePixel = 0
        vBg.ZIndex = 3
        vBg.Parent = root

        local hBar = Instance.new("Frame")
        hBar.BackgroundColor3 = accent
        hBar.BorderSizePixel = 0
        hBar.ZIndex = 4
        hBar.Parent = root

        local vBar = Instance.new("Frame")
        vBar.BackgroundColor3 = accent
        vBar.BorderSizePixel = 0
        vBar.ZIndex = 4
        vBar.Parent = root

        brackets[i] = { h = hBar, v = vBar, hBg = hBg, vBg = vBg }
    end

    -- Tactical diamond lock-on reticle on head
    local diamond = Instance.new("Frame")
    diamond.Name = "HeadDiamond"
    diamond.AnchorPoint = Vector2.new(0.5, 0.5)
    diamond.BackgroundTransparency = 1
    diamond.Rotation = 45
    diamond.Size = UDim2.fromOffset(14, 14)
    diamond.ZIndex = 4
    diamond.Parent = root
    local dStroke = Instance.new("UIStroke")
    dStroke.Thickness = 1.6
    dStroke.Color = Color3.fromRGB(255, 255, 255)
    dStroke.Transparency = 0.1
    dStroke.Parent = diamond

    local dot = Instance.new("Frame")
    dot.Name = "HeadDot"
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.BackgroundColor3 = accent
    dot.BorderSizePixel = 0
    dot.Size = UDim2.fromOffset(4, 4)
    dot.Position = UDim2.fromScale(0.5, 0.5)
    dot.ZIndex = 5
    dot.Parent = diamond
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = dot

    TARGET_MARK.root = root
    TARGET_MARK.brackets = brackets
    TARGET_MARK.diamond = diamond
    TARGET_MARK.dot = dot
    return root
end

local function targetMarkerStep()
    local enabled = CFG.TargetHighlight and (CFG.SilentEnabled or CFG.AutoShootEnabled or CFG.AimBotEnabled)
        and not UserInputService:GetFocusedTextBox()
    local model = nil
    if enabled then
        if CFG.AimBotEnabled and AIMBOT.char and AIMBOT.char:IsDescendantOf(Workspace) then
            model = AIMBOT.char
        elseif CFG.AutoShootEnabled and not CFG.AutoShootUseFOV then
            if SA.target and SA.target:IsDescendantOf(Workspace) then
                model = SA.target
            end
        else
            if CFG.SilentEnabled or CFG.AutoShootEnabled then
                local r = saPick(false)
                model = r and r.t and r.t.model or nil
            end
            if CFG.AutoShootEnabled and SA.target and SA.target:IsDescendantOf(Workspace) then
                model = SA.target
            end
        end
        if model and not model:IsDescendantOf(Workspace) then model = nil end
    end
    local root = TARGET_MARK.root
    local cam = currentCamera()
    if not model or not cam then
        if root then root.Visible = false end
        TARGET_MARK.model = nil
        return
    end
    local head = model:FindFirstChild("RRHitHead") or model:FindFirstChild("Head")
    local hrp = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("UpperTorso")
    if not head or not hrp or not head:IsA("BasePart") or not root then
        -- Wait: ensure root is created if missing
    end
    if not head or not hrp or not head:IsA("BasePart") or not hrp:IsA("BasePart") then
        if root then root.Visible = false end
        return
    end
    local hs, hon = cam:WorldToViewportPoint(head.Position)
    local rs, ron = cam:WorldToViewportPoint(hrp.Position)
    if (not hon and not ron) or hs.Z <= 0 or rs.Z <= 0 then
        if root then root.Visible = false end
        return
    end
    if not root then
        root = TARGET_MARK.make()
    end

    local topY = math.min(hs.Y, rs.Y) - 6
    local height = math.clamp(math.max(hs.Y, rs.Y) - topY + 12, 20, 700)
    local width = math.clamp(height * 0.62, 16, 440)
    local x = math.floor(hs.X - width * 0.5)
    local y = math.floor(topY)
    width = math.floor(width)
    height = math.floor(height)
    local hx = math.floor(hs.X)
    local hy = math.floor(hs.Y)

    if TARGET_MARK.x ~= x or TARGET_MARK.y ~= y or TARGET_MARK.w ~= width or TARGET_MARK.h ~= height then
        TARGET_MARK.x, TARGET_MARK.y, TARGET_MARK.w, TARGET_MARK.h = x, y, width, height
        local bLen = math.clamp(math.floor(math.min(width, height) * 0.24), 5, 16)
        local t = 2
        local b = TARGET_MARK.brackets
        -- Top-Left
        b[1].h.Position = UDim2.fromOffset(x, y); b[1].h.Size = UDim2.fromOffset(bLen, t)
        b[1].v.Position = UDim2.fromOffset(x, y); b[1].v.Size = UDim2.fromOffset(t, bLen)
        b[1].hBg.Position = UDim2.fromOffset(x - 1, y - 1); b[1].hBg.Size = UDim2.fromOffset(bLen + 2, t + 2)
        b[1].vBg.Position = UDim2.fromOffset(x - 1, y - 1); b[1].vBg.Size = UDim2.fromOffset(t + 2, bLen + 2)
        -- Top-Right
        b[2].h.Position = UDim2.fromOffset(x + width - bLen, y); b[2].h.Size = UDim2.fromOffset(bLen, t)
        b[2].v.Position = UDim2.fromOffset(x + width - t, y); b[2].v.Size = UDim2.fromOffset(t, bLen)
        b[2].hBg.Position = UDim2.fromOffset(x + width - bLen - 1, y - 1); b[2].hBg.Size = UDim2.fromOffset(bLen + 2, t + 2)
        b[2].vBg.Position = UDim2.fromOffset(x + width - t - 1, y - 1); b[2].vBg.Size = UDim2.fromOffset(t + 2, bLen + 2)
        -- Bottom-Left
        b[3].h.Position = UDim2.fromOffset(x, y + height - t); b[3].h.Size = UDim2.fromOffset(bLen, t)
        b[3].v.Position = UDim2.fromOffset(x, y + height - bLen); b[3].v.Size = UDim2.fromOffset(t, bLen)
        b[3].hBg.Position = UDim2.fromOffset(x - 1, y + height - t - 1); b[3].hBg.Size = UDim2.fromOffset(bLen + 2, t + 2)
        b[3].vBg.Position = UDim2.fromOffset(x - 1, y + height - bLen - 1); b[3].vBg.Size = UDim2.fromOffset(t + 2, bLen + 2)
        -- Bottom-Right
        b[4].h.Position = UDim2.fromOffset(x + width - bLen, y + height - t); b[4].h.Size = UDim2.fromOffset(bLen, t)
        b[4].v.Position = UDim2.fromOffset(x + width - t, y + height - bLen); b[4].v.Size = UDim2.fromOffset(t, bLen)
        b[4].hBg.Position = UDim2.fromOffset(x + width - bLen - 1, y + height - t - 1); b[4].hBg.Size = UDim2.fromOffset(bLen + 2, t + 2)
        b[4].vBg.Position = UDim2.fromOffset(x + width - t - 1, y + height - bLen - 1); b[4].vBg.Size = UDim2.fromOffset(t + 2, bLen + 2)
    end

    if TARGET_MARK.hx ~= hx or TARGET_MARK.hy ~= hy then
        TARGET_MARK.hx, TARGET_MARK.hy = hx, hy
        TARGET_MARK.diamond.Position = UDim2.fromOffset(hx, hy)
    end

    if TARGET_MARK.model ~= model then TARGET_MARK.model = model end
    root.Visible = true
end
GENV.__ZEX_TARGET_MARKER = targetMarkerStep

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
    -- Terdsak FOV is a raw pixel radius from the viewport centre.
    local silentRadius = math.min(tonumber(CFG.SilentFOV) or 150, vp.X * 0.5)
    local silentOn = CFG.FovEnabled and CFG.SilentEnabled and CFG.SilentCircle and silentRadius >= 30
    placeRing(FOV_CIRCLE, silentRadius, silentOn)
    if silentOn and FOV_STYLE.fov then fovStyle(FOV_STYLE.fov, silentRadius * 2, spin) end
    if not AIM_CIRCLE then AIM_CIRCLE = buildRing("aimfov") end
    local aimRadius = math.min(math.clamp(tonumber(CFG.AimBotFOV) or 350, 15, 600) * (vp.Y / 1080), vp.X)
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
                        text = text ~= "" and (text .. " Ãƒâ€šÃ‚Â· " .. d) or d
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
            if #active > 0 then text = text .. " Ãƒâ€šÃ‚Â· " .. table.concat(active, " + ") end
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
local ESP_RENDER_CONN = RunService.RenderStepped:Connect(function(dt)
    if setthreadidentity then pcall(setthreadidentity, 8) end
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
    -- aimbotStep runs at RenderPriority.Camera + 5 via BindToRenderStep("ZEX_AIMBOT_STEP")
    AIMBOT.autoStep(dt)
    AIMBOT.rapidStep()
    triggerStep()
    FLY.step()
    spinStep(dt)
    updateFovCircle()
    targetMarkerStep()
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
    if GunFeel and GunFeel.__ZEX_ORIG_COMPUTE then pcall(function() GunFeel.computeShot = GunFeel.__ZEX_ORIG_COMPUTE end) end
    if GunFeel and ORIGINAL_CAST then pcall(function() GunFeel.castPellet = ORIGINAL_CAST end) end
    if GunFeel and RECOIL_ORIG.recoilStep then pcall(function() GunFeel.recoilStep = RECOIL_ORIG.recoilStep end) end
    if GunFeel and RECOIL_ORIG.recoilShot then pcall(function() GunFeel.recoilShot = RECOIL_ORIG.recoilShot end) end
    if GunFeel and RECOIL_ORIG.kickShot then pcall(function() GunFeel.kickShot = RECOIL_ORIG.kickShot end) end
    if GunFeel and RECOIL_ORIG.pointKick then pcall(function() GunFeel.pointKick = RECOIL_ORIG.pointKick end) end
    if GunFeel and RECOIL_ORIG.bodyKick then pcall(function() GunFeel.bodyKick = RECOIL_ORIG.bodyKick end) end
    FLY.stop()
    spinRelease()
    if AIMBOT and AIMBOT.autoRelease then AIMBOT.autoRelease() end
    if AIMBOT and AIMBOT.auto then AIMBOT.auto.armed = false end
    pcall(function() RunService:UnbindFromRenderStep("ZEX_SPRINT_FIX") end)
    pcall(function() RunService:UnbindFromRenderStep("ZEX_AIMBOT_STEP") end)
    if GENV.__ZEX_SPRINT_HB then pcall(function() GENV.__ZEX_SPRINT_HB:Disconnect() end); GENV.__ZEX_SPRINT_HB = nil end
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

-- Function scope to stay under Luau 200-local register limit
local function __ZEX_BUILD_UI()

-- ============================================================
-- AIM TAB
-- ============================================================
-- Shared multi-select normalizer for the role dropdowns.
local function roleListCallback(field)
    return function(selection)
        local out, seen = {}, {}
        local function push(v)
            if type(v) ~= "string" or seen[v] then return end
            seen[v] = true
            out[#out + 1] = v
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
        CFG[field] = out
        cfgSave()
    end
end

-- Silent Aim (Terdsak)
local SilentSec = Tabs.Aim:AddLeftGroupbox("Silent Aim")
SilentSec:AddToggle("SilentEnabled", { Text = "Silent Aim", Default = CFG.SilentEnabled, Callback = function(v) CFG.SilentEnabled = v; if v then CFG.AimBotEnabled = false; Toggles.AimBotEnabled:SetValue(false) end; cfgSave() end })
SilentSec:AddDropdown("SilentPart", { Text = "Aim Part", Values = { "Smart", "Head", "Chest" }, Default = CFG.SilentPart, Tooltip = "Smart = Head unless far AND sprinting hard (or extreme range).", Callback = function(v) CFG.SilentPart = v; cfgSave() end })
SilentSec:AddSlider("SilentFOV", { Text = "FOV", Default = CFG.SilentFOV, Min = 30, Max = 600, Rounding = 0, Callback = function(v) CFG.SilentFOV = v; cfgSave() end })
SilentSec:AddSlider("SilentPredict", { Text = "Prediction (0 = Auto Ping)", Default = CFG.SilentPredict, Min = 0, Max = 0.25, Rounding = 3, Tooltip = "0 = Auto (ping-scaled, strong lead). Raise manually only if Auto still undershoots.", Callback = function(v) CFG.SilentPredict = v; cfgSave() end })
SilentSec:AddToggle("SilentCircle", { Text = "Show FOV Circle", Default = CFG.SilentCircle, Callback = function(v) CFG.SilentCircle = v; cfgSave() end })
SilentSec:AddToggle("TargetHighlight", { Text = "Target Marker", Default = CFG.TargetHighlight, Tooltip = "Draws a clean corner-bracket reticle and tag on the current Silent Aim / Auto Shoot target.", Callback = function(v) CFG.TargetHighlight = v; cfgSave() end })
SilentSec:AddToggle("SilentVisible", { Text = "Visible Only", Default = CFG.SilentVisible, Callback = function(v) CFG.SilentVisible = v; cfgSave() end })
SilentSec:AddToggle("SilentPreferUp", { Text = "Standing Targets First", Default = CFG.SilentPreferUp, Tooltip = "Knocked targets sort after everyone still on their feet.", Callback = function(v) CFG.SilentPreferUp = v; cfgSave() end })
SilentSec:AddToggle("SilentSAPlayers", { Text = "Players", Default = CFG.SilentSAPlayers, Callback = function(v) CFG.SilentSAPlayers = v; cfgSave() end })
SilentSec:AddToggle("SilentSANpcs", { Text = "NPCs", Default = CFG.SilentSANpcs, Callback = function(v) CFG.SilentSANpcs = v; cfgSave() end })
SilentSec:AddToggle("SilentSACivilians", { Text = "Civilians", Default = CFG.SilentSACivilians, Callback = function(v) CFG.SilentSACivilians = v; cfgSave() end })

-- Auto Shoot (Terdsak)
local AutoAimSec = Tabs.Aim:AddLeftGroupbox("Auto Shoot")
AutoAimSec:AddToggle("AutoShootEnabled", { Text = "Auto Shoot (enemies by role)", Default = CFG.AutoShootEnabled, Callback = function(v) CFG.AutoShootEnabled = v; cfgSave() end })
AutoAimSec:AddDropdown("AutoShootRoles", { Text = "Auto Shoot Roles (none = auto by my role)", Values = { "Criminal", "Police", "Civilian" }, Multi = true, Default = CFG.AutoShootRoles, Callback = roleListCallback("AutoShootRoles") })
AutoAimSec:AddSlider("AutoShootMaxDist", { Text = "Auto Shoot Max Distance", Default = CFG.AutoShootMaxDist, Min = 5, Max = 1000, Rounding = 0, Callback = function(v) CFG.AutoShootMaxDist = v; cfgSave() end })
AutoAimSec:AddToggle("AutoShootUseFOV", { Text = "Use FOV", Default = CFG.AutoShootUseFOV, Tooltip = "Only auto-shoot targets inside the Silent Aim FOV circle.", Callback = function(v) CFG.AutoShootUseFOV = v; cfgSave() end })
AutoAimSec:AddLabel("Keybind"):AddKeyPicker("AutoShootKey", {
    Default = (keyName(CFG.AutoShootKey) ~= "" and keyName(CFG.AutoShootKey)) or "None",
    Text = "Auto Shoot Key",
    ChangedCallback = function(v) local n = keyName(v); CFG.AutoShootKey = (n ~= "" and n) or "None"; cfgSave() end,
})
AutoAimSec:AddLabel("Enemies by role, standing only, within max distance (360° unless Use FOV is on).")

-- Aimbot Section
local AimSec = Tabs.Aim:AddRightGroupbox("Aimbot (Mouse)")
AimSec:AddToggle("AimBotEnabled", { Text = "Enabled", Default = CFG.AimBotEnabled, Callback = function(v) CFG.AimBotEnabled = v; if v then CFG.SilentEnabled = false; Toggles.SilentEnabled:SetValue(false) end; cfgSave() end })
AimSec:AddDropdown("AimBotMethod", {
    Text = "Method",
    Values = { "Auto", "Mouse", "Camera" },
    Default = CFG.AimBotMethod or "Auto",
    Tooltip = "Auto uses relative mouse delta when locked and seamlessly falls back to smooth Camera lock if blocked by executor/cursor.",
    Callback = function(v) if type(v) == "string" and v ~= "" then CFG.AimBotMethod = v; AIMBOT.mouseDead = nil; AIMBOT.mouseVerified = nil; cfgSave() end end,
})
AimSec:AddToggle("AimBotCircle", { Text = "FOV Circle", Default = CFG.AimBotCircle, Callback = function(v) CFG.AimBotCircle = v; cfgSave() end })
AimSec:AddToggle("AimBotVisible", { Text = "Visible Only", Default = CFG.AimBotVisible, Callback = function(v) CFG.AimBotVisible = v; cfgSave() end })
AimSec:AddToggle("AimBotTeam", { Text = "Team Check", Default = CFG.AimBotTeam, Callback = function(v) CFG.AimBotTeam = v; cfgSave() end })
AimSec:AddToggle("AimBotMenuPause", { Text = "Pause in Menu", Default = CFG.AimBotMenuPause, Callback = function(v) CFG.AimBotMenuPause = v; cfgSave() end })
AimSec:AddDropdown("AimBotPart", { Text = "Hit Part", Values = AIM_PART_ORDER, Default = tostring(CFG.AimBotPart or "Head"), Callback = function(v) if type(v) == "string" and v ~= "" then CFG.AimBotPart = v; cfgSave() end end })
AimSec:AddSlider("AimBotFOV", { Text = "FOV", Default = CFG.AimBotFOV, Min = 15, Max = 600, Rounding = 0, Callback = function(v) CFG.AimBotFOV = v; cfgSave() end })
AimSec:AddSlider("AimBotSmooth", { Text = "Smoothing", Default = CFG.AimBotSmooth, Min = 1, Max = 100, Rounding = 0, Callback = function(v) CFG.AimBotSmooth = v; cfgSave() end })
AimSec:AddSlider("AimBotPredict", { Text = "Prediction", Default = CFG.AimBotPredict, Min = 0, Max = 0.5, Rounding = 3, Callback = function(v) CFG.AimBotPredict = v; cfgSave() end })
AimSec:AddSlider("AimBotStrength", { Text = "Max Step", Default = CFG.AimBotStrength, Min = 40, Max = 900, Rounding = 0, Callback = function(v) CFG.AimBotStrength = v; cfgSave() end })
AimSec:AddSlider("AimBotMaxDist", { Text = "Max Distance (0=inf)", Default = CFG.AimBotMaxDist, Min = 0, Max = 5000, Rounding = 0, Callback = function(v) CFG.AimBotMaxDist = v; cfgSave() end })
AimSec:AddLabel("Keybind"):AddKeyPicker("AimBotKey", {
    Default = (keyName(CFG.AimBotKey) ~= "" and keyName(CFG.AimBotKey)) or "Q",
    Mode = CFG.AimBotKeyHold and "Hold" or "Toggle",
    Text = "Aimbot Key",
    ChangedCallback = function(v) local n = keyName(v); if n ~= "" then CFG.AimBotKey = n; cfgSave() end end,
})
AimSec:AddToggle("AimBotKeyHold", {
    Text = "Hold Mode",
    Default = CFG.AimBotKeyHold,
    Callback = function(v)
        CFG.AimBotKeyHold = v
        pcall(function()
            local kp = Options and Options.AimBotKey
            if kp and kp.SetValue and kp.Value then
                kp:SetValue({ kp.Value, v and "Hold" or "Toggle", kp.Modifiers })
            end
        end)
        cfgSave()
    end,
})
AimSec:AddDropdown("TargetRoles", {
    Text = "Target Roles",
    Values = { "Civilians", "Criminals", "Police" },
    Multi = true,
    Default = CFG.TargetRoles,
    Tooltip = "Roles the mouse aimbot and triggerbot may target. Nothing selected = all roles.",
    Callback = roleListCallback("TargetRoles"),
})
AimSec:AddToggle("IgnoreDowned", {
    Text = "Ignore Downed",
    Default = CFG.IgnoreDowned,
    Tooltip = "Aimbot and triggerbot skip knocked, arrested and surrendered players.",
    Callback = function(v) CFG.IgnoreDowned = v; cfgSave() end,
})

-- keep every key picker showing the key that is actually stored in config
do
local function syncKeyPicker(id, stored, mode)
    pcall(function()
        local kp = Options and Options[id]
        local kStr = keyName(stored)
        if kp and kp.SetValue and kStr ~= "" then
            kp:SetValue({ kStr, mode or kp.Mode or "Hold" })
        end
    end)
end
syncKeyPicker("AimBotKey", CFG.AimBotKey, CFG.AimBotKeyHold and "Hold" or "Toggle")
syncKeyPicker("AutoShootKey", CFG.AutoShootKey, "Toggle")
end

-- Triggerbot Section
local TrigSec = Tabs.Aim:AddLeftGroupbox("Triggerbot")
TrigSec:AddToggle("TrigEnabled", { Text = "Enabled", Default = CFG.TrigEnabled, Callback = function(v) CFG.TrigEnabled = v; cfgSave() end })
TrigSec:AddToggle("TrigUseFov", { Text = "Use Aimbot FOV", Default = CFG.TrigUseFov, Callback = function(v) CFG.TrigUseFov = v; cfgSave() end })
TrigSec:AddToggle("TrigWall", { Text = "Wall Check", Default = CFG.TrigWall, Callback = function(v) CFG.TrigWall = v; cfgSave() end })
TrigSec:AddToggle("TrigTeam", { Text = "Team Check", Default = CFG.TrigTeam, Callback = function(v) CFG.TrigTeam = v; cfgSave() end })
TrigSec:AddDropdown("TrigPart", { Text = "Hit Part", Values = AIM_PART_ORDER, Default = tostring(CFG.TrigPart or "Chest"), Callback = function(v) if type(v) == "string" and v ~= "" then CFG.TrigPart = v; cfgSave() end end })
TrigSec:AddSlider("TrigReaction", { Text = "Reaction Time", Default = CFG.TrigReaction, Min = 0, Max = 0.5, Rounding = 3, Callback = function(v) CFG.TrigReaction = v end })
TrigSec:AddSlider("TrigDelay", { Text = "Click Delay", Default = CFG.TrigDelay, Min = 0.03, Max = 1, Rounding = 3, Callback = function(v) CFG.TrigDelay = v end })

-- Gun Mods Section
local GunSec = Tabs.Aim:AddRightGroupbox("Gun Mods")
GunSec:AddToggle("NoRecoil", { Text = "No Recoil", Default = CFG.NoRecoil, Callback = function(v) CFG.NoRecoil = v; cfgSave() end })
GunSec:AddToggle("NoCameraKick", { Text = "No Camera Shake", Default = CFG.NoCameraKick, Callback = function(v) CFG.NoCameraKick = v; cfgSave() end })
GunSec:AddToggle("NoSpread", { Text = "No Spread", Default = CFG.NoSpread, Callback = function(v) CFG.NoSpread = v; cfgSave() end })
GunSec:AddToggle("RapidFireEnabled", { Text = "Rapid Fire", Default = CFG.RapidFireEnabled, Callback = function(v) CFG.RapidFireEnabled = v; AIMBOT.rateApply(); cfgSave() end })
GunSec:AddSlider("RapidMult", { Text = "Rapid Fire x", Default = CFG.RapidMult, Min = 1, Max = 4, Rounding = 0, Callback = function(v) CFG.RapidMult = math.clamp(v, 1, 4); AIMBOT.rateApply(); cfgSave() end })
GunSec:AddToggle("FullAutoGuns", { Text = "Full Auto All Guns", Default = CFG.FullAutoGuns, Callback = function(v) CFG.FullAutoGuns = v; AIMBOT.rateApply(); cfgSave() end })
GunSec:AddToggle("InstantReload", { Text = "Instant Reload", Default = CFG.InstantReload, Callback = function(v) CFG.InstantReload = v; AIMBOT.rateApply(); cfgSave() end })
GunSec:AddLabel("Applies to every gun in Config. The server can still drop shots above stock cadence.")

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

do
    local PostColorsSec = Tabs.World:AddRightGroupbox("Post Colors")
    PostColorsSec:AddLabel("CC Tint"):AddColorPicker("CCTint", { Default = CFG.CCTint, Title = "CC Tint", Callback = function(v) CFG.CCTint = v end })
end

-- Potato Graphics
do
    local PotatoSec = Tabs.World:AddLeftGroupbox("Performance")
    PotatoSec:AddToggle("PotatoGraphics", { Text = "Potato Graphics", Default = CFG.PotatoGraphics, Callback = function(v) potatoSet(v) end })
end
end

-- ============================================================
-- EXTRA TAB
-- ============================================================
-- Auto Shoot lives in the Aim tab (Terdsak layout).

local LootESP = (function()
local LootESP = {}
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LootMod
do
    local ok, mod = pcall(require, RS:WaitForChild("RobRushCharacter"):WaitForChild("Loot"))
    if ok and type(mod) == "table" then LootMod = mod end
end

local RARITY_COLORS = {
    [1] = Color3.fromRGB(220, 224, 232), -- Common
    [2] = Color3.fromRGB(95, 235, 140),  -- Uncommon
    [3] = Color3.fromRGB(70, 175, 255),  -- Rare
    [4] = Color3.fromRGB(190, 105, 255), -- Epic
    [5] = Color3.fromRGB(255, 195, 55),  -- Legendary
}

local function decodeItem(part)
    local itemId = part:GetAttribute("Item")
    if type(itemId) ~= "string" then return nil end
    local count = tonumber(part:GetAttribute("Count")) or 1
    local def = LootMod and LootMod.ITEMS and LootMod.ITEMS[itemId]
    local price = 0
    if LootMod and type(LootMod.sellPrice) == "function" then
        local ok, p = pcall(LootMod.sellPrice, itemId)
        if ok and type(p) == "number" then price = p end
    elseif def and type(def.value) == "number" then
        price = def.value
    end
    local name = (def and (def.name or def.displayName)) or itemId
    local rarity = (def and def.rarity) or 1
    return name, price * count, count, rarity
end

function LootESP.attach(ctx)
    local Tabs = ctx.Tabs
    local CFG = ctx.CFG
    local Library = ctx.Library
    CFG.LootEspEnabled = CFG.LootEspEnabled == true
    CFG.LootEspDist = CFG.LootEspDist or 300
    CFG.LootMinPrice = CFG.LootMinPrice or 0

    local guiParent = (gethui and gethui()) or CoreGui
    local folder = guiParent:FindFirstChild("ZEX_LOOT_ESP")
    if folder then pcall(function() folder:Destroy() end) end
    folder = Instance.new("Folder")
    folder.Name = "ZEX_LOOT_ESP"
    folder.Parent = guiParent

    local pool = {}
    local alive = true

    local function clearAll()
        for inst, entry in pairs(pool) do
            pcall(function() entry.bb:Destroy() end)
            pool[inst] = nil
        end
    end

    local function step()
        if not CFG.LootEspEnabled then
            clearAll()
            return
        end
        local cam = WS.CurrentCamera
        local camPos = cam and cam.CFrame.Position or Vector3.zero
        local maxDist = CFG.LootEspDist or 300
        local minPrice = CFG.LootMinPrice or 0
        local seen = {}

        for _, child in ipairs(WS:GetChildren()) do
            local n = child.Name
            if (n == "RRPlacedItem" or n == "RRDroppedItem") and child:IsA("BasePart") then
                local name, total, count, rarity = decodeItem(child)
                if name and total >= minPrice then
                    local dist = (child.Position - camPos).Magnitude
                    if dist <= maxDist then
                        seen[child] = true
                        local entry = pool[child]
                        if not entry then
                            local bb = Instance.new("BillboardGui")
                            bb.AlwaysOnTop = true
                            bb.Size = UDim2.fromOffset(180, 30)
                            bb.StudsOffset = Vector3.new(0, 1.3, 0)
                            bb.LightInfluence = 0
                            bb.Adornee = child
                            bb.Parent = folder

                            local tl = Instance.new("TextLabel")
                            tl.BackgroundTransparency = 1
                            tl.Size = UDim2.fromScale(1, 1)
                            tl.Font = Enum.Font.GothamMedium
                            tl.TextSize = 11
                            tl.TextStrokeTransparency = 0.45
                            tl.TextStrokeColor3 = Color3.fromRGB(10, 12, 16)
                            tl.Parent = bb

                            entry = { bb = bb, tl = tl }
                            pool[child] = entry
                        end
                        local qty = count > 1 and (" x" .. count) or ""
                        entry.tl.Text = string.format("%s%s\n$%d  ·  %dm", name, qty, math.floor(total), math.floor(dist))
                        entry.tl.TextColor3 = RARITY_COLORS[rarity] or RARITY_COLORS[1]
                    end
                end
            end
        end

        for inst, entry in pairs(pool) do
            if not seen[inst] then
                pcall(function() entry.bb:Destroy() end)
                pool[inst] = nil
            end
        end
    end

    task.spawn(function()
        while alive do
            pcall(step)
            task.wait(0.35)
        end
    end)

    local Group = Tabs.Extra:AddLeftGroupbox("Loot ESP")
    Group:AddToggle("LootEspEnabled", {
        Text = "Loot ESP",
        Default = CFG.LootEspEnabled,
        Callback = function(v)
            CFG.LootEspEnabled = v
            if not v then clearAll() end
        end,
    })
    Group:AddSlider("LootEspDist", {
        Text = "Max Distance",
        Default = CFG.LootEspDist,
        Min = 25,
        Max = 1000,
        Rounding = 0,
        Callback = function(v) CFG.LootEspDist = v end,
    })
    Group:AddSlider("LootMinPrice", {
        Text = "Min Price ($)",
        Default = CFG.LootMinPrice,
        Min = 0,
        Max = 5000,
        Rounding = 0,
        Callback = function(v) CFG.LootMinPrice = v end,
    })
    Group:AddButton("Rescan", function()
        pcall(step)
        if Library and Library.Notify then
            pcall(function() Library:Notify("Loot ESP refreshed", 2) end)
        end
    end)

    return { destroy = function() alive = false; clearAll(); pcall(function() folder:Destroy() end) end }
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
        subLbl.Text = string.format("%s | %d items | bag %s | cash %s", role, #items, fmtMoney(bagVal), fmtMoney(cash))
        if stale then subLbl.Text = subLbl.Text .. " | last" end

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

SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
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

end
__ZEX_BUILD_UI()

