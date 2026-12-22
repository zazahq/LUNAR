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

-- A hot reload must never leave the previous render loop alive: the old loop
-- keeps touching the overlay it lost when the new load reparented it, which
-- is what raises "cannot access 'Instance' (lacking capability Plugin)" once
-- per frame. The re-execution scrub below disconnects the stored handle and
-- the generation guard at the render connection stops any orphaned loop.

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
    Subtitle = "Rob Rush | Premium",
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
    CfgVersion      = 21,
    MenuKey         = Enum.KeyCode.RightShift,
    AccentColor     = Color3.fromRGB(255, 79, 216),

    -- Whitelist (names ignored by ESP, silent aim, aimbot and triggerbot)
    WhitelistOn     = true,
    SkipParty       = true,
    Whitelist       = {},

    -- Silent Aim (Terdsak module)
    SilentEnabled   = false,
    SilentPart      = "Smart",
    SilentFOV       = 150,
    SilentPredict   = 0, -- 0 = Auto (RTT + interp + jitter lead)
    SilentVisible   = true,
    SilentCircle    = true,
    TargetHighlight = true,
    TargetHL        = true,
    PredDotEnabled  = true,
    PredHitboxBox   = true,
    PredLeadLine    = true,
    PredDotSize     = 8,
    PredDotColor    = Color3.fromRGB(0, 255, 200),
    PredHitboxColor = Color3.fromRGB(255, 75, 110),
    SilentSAPlayers = true,
    SilentSANpcs    = true,
    SilentSACivilians = false,
    SilentPreferUp  = true,

    -- RAGE Silent Aim (standalone port, legacy shoot packet)
    RageEnabled       = false,
    RageKey           = "RightShift",
    RagePart          = "Head",
    RageFallbackPart  = "Head",
    RageFOV           = 230,
    RageCircle        = true,
    RageMarker        = true,
    RageVisible       = true,
    -- Shoot Through Walls: the target is still picked through Visible Only
    -- (white target highlight), but when the barrel line is covered the reported
    -- origin shifts to a clear vantage inside the server's 12.5-stud limit so
    -- the packet lands. No clear origin = the shot is skipped, no spray.
    RageThroughWalls  = true,
    RagePreferUp      = true,
    RageRoles         = { "Criminals", "Police", "Civilians" },
    RageMaxDist       = 400,
    RageVehicleBypass = true,
    RageVehicleLift   = 0,
    RageVehicleLead   = true,
    RagePredict       = true, -- RTT/velocity lead on players on foot (same solver as the AIM tab)
    RageAutoLead      = true,
    RageRotateBody    = true,
    RageRapid         = 1,
    RageTeamCheck     = false,
    RageFriendly      = false,
    RageAutoReload    = false,
    RageDryRun        = false,
    RageBreakGlass    = true,
    RageLead          = 1.10,
    -- Legacy origin-shift flag kept for config compatibility; the origin-shift
    -- search stays dormant behind RageWallManip. The server drops any reported
    -- origin >= 13 studs from the real one, so the usable cap is 12.5.
    RageWallManip     = false,
    RageWallRange     = 12.5,

    -- Target roles for the mouse aimbot and triggerbot
    TargetRoles      = { "Civilians", "Criminals", "Police" },
    IgnoreDowned     = true,

    -- Avatar skin (local)
    AvatarSkin = "Tung Tung Tung Sahur",
    AvatarSkinOn = false,
    AvatarFit = 1,
    AvatarSize = 1,

    -- Kill Aim / Aimbot (Mouse / Camera Hybrid)
    AimBotEnabled   = false,
    AimBotMethod    = "Auto",
    AimBotKeyHold   = true,
    AimBotKey       = "Q",
    AimBotPart      = "Head",
    AimBotFOV       = 350,
    AimBotSmooth    = 50,
    AimBotPredict   = 0, -- 0 = Auto (RTT + distance + car yaw), manual seconds otherwise
    AimBotVisible   = false,
    AimBotTeam      = false,
    AimBotCircle    = true,
    AimBotMaxDist   = 0,
    AimBotStrength  = 320,
    AimBotMenuPause = true,
    AimBotSticky    = true,
    AimBotCars      = true,
    AimBotNpcs      = true,
    AimBotAutoFire  = true, -- aim only: the lock presses LMB for you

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
    -- RAGE auto shoot cadence while Rapid Fire is on: fraction of the stock cd (0.92 measured on jp7_m3 only)
    RageRapidScale   = 0.92,
    FullAutoGuns     = false,
    InstantReload    = false,
    InstantHit       = false,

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
    FovColor1       = Color3.fromRGB(255, 255, 255),
    FovColor2       = Color3.fromRGB(255, 255, 255),
    FovBaseRotation = 0,
    FovSpin         = false,
    FovSpinSpeed    = 45,
    FovFill         = false,
    FovFillColor1   = Color3.fromRGB(255, 255, 255),
    FovFillColor2   = Color3.fromRGB(235, 235, 235),
    FovFillTransparency = 0.92,
    FovFillRotate   = 0,
    FovOutline      = true,
    FovOutlineColor = Color3.fromRGB(235, 250, 255),
    FovOutlineThickness = 1,
    FovOutlineRotation = 0,

    -- Camera / Screen Field of View
    CamFovEnabled   = false,
    CamFovValue     = 105,
    CamFovKeepADS   = true,
    -- Overhead view: the real camera sits CamHeight studs higher, same pitch and yaw,
    -- so low cover no longer hides targets from the view
    CamHeightEnabled = false,
    CamHeight       = 14,

    -- Loot & Terminal ESP
    LootEspEnabled      = false,
    LootEspDist         = 600,
    LootMinPrice        = 0,
    LootMaxLabels       = 45,
    LootShowComputers   = true,
    LootShowContainers  = true,
    LootShowItems       = true,
    LootShowEmpty       = false,
    LootComputerColor   = Color3.fromRGB(0, 245, 255),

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
    EspOOFRadius    = 260,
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
    -- Speed Boost launch assist, in g (CarPhysics.G_CAR = 60 studs/s^2). Uncalibrated: tune by feel.
    VehLaunch       = 1.0,
    VehExtraSpeed   = 0,
    VehHandling     = false,
    VehSpeedMult    = 1,
    VehGrip         = 1,
    VehFastReverse  = false,
    VehSafeExit     = true,
    AutoExecute     = true,
    AutoExecuteInit = false,
    VehFly          = false,
    VehFlySpeed     = 120,
    VehFlyNoclip    = true,
    VehFlyAccel     = 3,
    CarSpy          = false,
    CarSpyDist      = 1500,
    CarSpyEmpty     = true,
    CarSpyOccupied  = true,
    CarSpyHL        = true,
    CarSpyLabels    = true,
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

    -- RAGE: shoot the nearest hitbox when the head is buried or the body is rolled
    RageResolver    = true,

    -- RAGE auto shoot: no RMB, no aiming; fires at visible enemy players inside RageAutoDist
    RageAuto        = false,
    RageAutoDist    = 600,
    -- RAGE auto shoot, optional: only targets inside the RAGE FOV circle (screen centre)
    RageAutoFov     = false,
    RageAutoNoSprint = true,
    RageAutoStrict   = true,
    RageAutoReload   = true,
    -- RAGE auto shoot targets by role. Everyone by default: on a server where every player is a
    -- Criminal, the old "enemy by my role" rule left the auto shoot with nobody to shoot.
    RageAutoRoles   = { "Criminal", "Police", "Civilian" },
    -- Also fire at Knocked / Downed / Ragdoll targets that are still alive; they rank
    -- after every standing target. On by default: auto shoot used to drop a target
    -- the instant it got knocked mid-burst, which read as "it stops shooting him".
    RageAutoDowned  = true,

    -- Toggle keybinds: pickerId -> key name
    Keybinds        = {},
}

do
local CFG_DEFAULTS = {}
for k, v in pairs(CFG) do CFG_DEFAULTS[k] = v end
end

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

do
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
        if ver < 11 then
            -- v11: Kill Aim prediction is auto by default. The old fixed 100ms
            -- lead over-shot every moving car and strafing player. Car occupants
            -- are first-class targets now, and Instant Hit is opt-in.
            saved.CfgVersion = CFG.CfgVersion
            if tonumber(saved.AimBotPredict) == 0.10 then saved.AimBotPredict = 0 end
            saved.AimBotSticky = true
            saved.AimBotCars = true
            saved.AimBotNpcs = true
            saved.AimBotAutoFire = true
            saved.InstantHit = false
            migrated = true
        end
        if ver < 12 then
            -- v12: the RAGE tab is the standalone's option set. Old saved values
            -- (FOV 368, 520 studs, role list) are replaced by its defaults.
            saved.CfgVersion = CFG.CfgVersion
            saved.RageEnabled = false
            saved.RageKey = "RightShift"
            saved.RagePart = "Head"
            saved.RageFallbackPart = "Head"
            saved.RageFOV = 230
            saved.RageCircle = true
            saved.RageMarker = false
            saved.RageVisible = false
            saved.RageMaxDist = 400
            saved.RageVehicleBypass = true
            saved.RageVehicleLift = 0
            saved.RageVehicleLead = true
            saved.RageAutoLead = true
            saved.RageRotateBody = true
            saved.RageRapid = 1
            saved.RageTeamCheck = false
            saved.RageFriendly = false
            saved.RageAutoReload = false
            saved.RageDryRun = false
            saved.RageLead = 1.10
            migrated = true
        end
        if ver < 13 then
            -- v13: the RAGE tab is five controls. Vehicle targeting and lead come
            -- from the AIM-tab silent aim solver, so the bypass/lift/auto-lead
            -- fields are gone from the panel and reset here.
            saved.CfgVersion = CFG.CfgVersion
            saved.RageEnabled = false
            saved.RageFOV = 230
            saved.RageMaxDist = 400
            saved.RageLead = 1.00
            saved.RageVisible = false
            saved.RageVehicleLead = true
            migrated = true
        end
        if ver < 14 then
            -- v14: marker and standing-first are back in the RAGE panel.
            saved.CfgVersion = CFG.CfgVersion
            saved.RageMarker = true
            saved.RagePreferUp = true
            migrated = true
        end
        if ver < 15 then
            -- v15: wall manipulation is on by default. Existing v14 configs
            -- have neither key.
            saved.CfgVersion = CFG.CfgVersion
            saved.RageWallManip = false
            saved.RageWallRange = 12.5
            migrated = true
        end
        if ver < 16 then
            -- v16: wall manipulation is shelved (off, no UI); old configs
            -- holding true/50 are reset to the server-cap default.
            saved.CfgVersion = CFG.CfgVersion
            saved.RageWallManip = false
            saved.RageWallRange = 12.5
            migrated = true
        end
        if ver < 17 then
            -- v17: the FOV rings default to white. Saved cyan colours reset once.
            saved.CfgVersion = CFG.CfgVersion
            saved.FovColor1 = CFG.FovColor1
            saved.FovColor2 = CFG.FovColor2
            saved.FovFillColor1 = CFG.FovFillColor1
            saved.FovFillColor2 = CFG.FovFillColor2
            migrated = true
        end
        if ver < 18 then
            -- v18: RAGE targets inside the FOV through walls by default. Auto Shoot
            -- no longer requires visibility and wall-blocked packets are shifted to
            -- a clear reported origin inside the server's origin budget. Old v17
            -- configs had Visible Only and Only Shoot When Clear turned on, which
            -- was the reason hidden targets were never selected.
            saved.CfgVersion = CFG.CfgVersion
            saved.RageThroughWalls = true
            saved.RageVisible = false
            saved.RageAutoStrict = false
            migrated = true
        end
        if ver < 19 then
            -- v19: revert the through-wall targeting. It sprayed packets at hidden
            -- players and the server dropped every wall-blocked shot, so RAGE goes
            -- back to Visible Only + Only Shoot When Clear.
            saved.CfgVersion = CFG.CfgVersion
            saved.RageThroughWalls = false
            saved.RageVisible = true
            saved.RageAutoStrict = true
            migrated = true
        end
        if ver < 20 then
            -- v20: Shoot Through Walls resolved inside the packet path. Targeting
            -- stays Visible Only + FOV (the white target highlight is the gate),
            -- and wall-blocked shots shift the reported origin to a clear vantage
            -- inside the server's 12.5-stud limit instead of spraying from a
            -- blocked line. No clear origin = skipped.
            saved.CfgVersion = CFG.CfgVersion
            saved.RageThroughWalls = true
            saved.RageVisible = true
            saved.RageAutoStrict = true
            saved.RageAutoFov = true
            migrated = true
        end
        if ver < 21 then
            -- v21: on-foot prediction and shooting knocked targets are on. Old
            -- configs missing these keys would otherwise keep zero lead on runners
            -- and drop a target the moment it went downed.
            saved.CfgVersion = CFG.CfgVersion
            saved.RagePredict = true
            saved.RageAutoDowned = true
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
    saved.RageWallRange = math.clamp(tonumber(saved.RageWallRange) or CFG.RageWallRange, 0, 12.5)
    -- Legacy origin-shift flag kept for config compatibility. The live toggle is
    -- RageThroughWalls. The server drops any reported origin >= 13 studs from the
    -- real one, so the usable cap is 12.5.
    saved.RageWallManip = false
    if type(saved.RageThroughWalls) ~= "boolean" then saved.RageThroughWalls = CFG.RageThroughWalls end
    if type(saved.RageVisible) ~= "boolean" then saved.RageVisible = CFG.RageVisible end
    if typeof(saved.AimBotKey) == "EnumItem" then saved.AimBotKey = saved.AimBotKey.Name end
    if type(saved.AimBotPart) ~= "string" or saved.AimBotPart == "" then saved.AimBotPart = CFG.AimBotPart end
    if saved.AimBotMethod ~= "Auto" and saved.AimBotMethod ~= "Mouse" and saved.AimBotMethod ~= "Camera" then saved.AimBotMethod = "Auto" end
    saved.SilentFOV = math.clamp(tonumber(saved.SilentFOV) or CFG.SilentFOV, 30, 600)
    if saved.SilentPredict ~= nil then saved.SilentPredict = math.clamp(tonumber(saved.SilentPredict) or 0, 0, 0.45) end
    if saved.CamFovValue ~= nil then saved.CamFovValue = math.clamp(tonumber(saved.CamFovValue) or CFG.CamFovValue, 60, 120) end
    if saved.CamHeight ~= nil then saved.CamHeight = math.clamp(tonumber(saved.CamHeight) or CFG.CamHeight, 0, 40) end
    if saved.PredDotSize ~= nil then saved.PredDotSize = math.clamp(tonumber(saved.PredDotSize) or CFG.PredDotSize, 4, 20) end
    if saved.SilentPart ~= "Smart" and saved.SilentPart ~= "Head" and saved.SilentPart ~= "Chest" then saved.SilentPart = "Smart" end
    saved.AutoShootMaxDist = math.clamp(tonumber(saved.AutoShootMaxDist) or CFG.AutoShootMaxDist, 5, 1000)
    saved.RageFOV = math.clamp(tonumber(saved.RageFOV) or CFG.RageFOV, 30, 600)
    saved.RageMaxDist = math.clamp(tonumber(saved.RageMaxDist) or CFG.RageMaxDist, 10, 1000)
    saved.RageLead = math.clamp(tonumber(saved.RageLead) or CFG.RageLead, 0.5, 2.5)
    saved.RageVehicleLift = math.clamp(tonumber(saved.RageVehicleLift) or CFG.RageVehicleLift, 0, 3)
    saved.RageRapid = math.clamp(tonumber(saved.RageRapid) or CFG.RageRapid, 1, 4)
    if tonumber(saved.RageAutoDist) == 250 then saved.RageAutoDist = CFG.RageAutoDist end -- old default hid far targets
    saved.RageRapidScale = math.clamp(tonumber(saved.RageRapidScale) or CFG.RageRapidScale, 0.3, 1)
    if type(saved.RageKey) ~= "string" or saved.RageKey == "" then saved.RageKey = CFG.RageKey end
    local rageParts = { Head = true, Chest = true, Legs = true, Neck = true }
    local rageFallback = { Head = true, Chest = true, Legs = true, Neck = true }
    if type(saved.RagePart) ~= "string" or not rageParts[saved.RagePart] then saved.RagePart = CFG.RagePart end
    if type(saved.RageFallbackPart) ~= "string" or not rageFallback[saved.RageFallbackPart] then saved.RageFallbackPart = CFG.RageFallbackPart end
    if type(saved.RageRoles) == "table" then
        -- role dropdown saves either an array or a {role = true} map; keep one clean array
        local clean, seen = {}, {}
        local function push(v)
            if type(v) == "string" and not seen[v] then seen[v] = true; clean[#clean + 1] = v end
        end
        if #saved.RageRoles > 0 then
            for _, v in ipairs(saved.RageRoles) do push(v) end
        else
            for k, on in pairs(saved.RageRoles) do if on then push(k) end end
        end
        saved.RageRoles = clean
    else
        saved.RageRoles = CFG.RageRoles
    end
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
end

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
do
local function aimPartDefault(v)
    for i, k in ipairs(AIM_PART_ORDER) do if k == v then return i end end
    return 1
end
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
local CarHitRetryAt = 0
local function carHitModule()
    if CarHitModule ~= nil then
        if CarHitModule ~= false then return CarHitModule end
        -- ReplicatedStorage can be cold on the first frame; retry once a second
        -- instead of treating the vehicle resolver as permanently missing.
        if os.clock() - CarHitRetryAt < 1.0 then return nil end
        CarHitModule = nil
    end
    CarHitRetryAt = os.clock()
    local oldId = getthreadidentity and getthreadidentity()
    local ok, mod = pcall(function()
        local folder = ReplicatedStorage:FindFirstChild("RobRushCharacter")
            or ReplicatedStorage:FindFirstChild("RobRunCharacter")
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
    if inst:FindFirstAncestorOfClass("Accessory") or inst:FindFirstAncestorOfClass("Tool") then
        return true
    end
    if inst:IsA("BasePart") and not inst.CanCollide then
        if inst.Transparency >= 0.90 then return true end
        -- Ignore transient bullet dust/smoke/casing/blood/tracer debris spawned during rapid fire
        if not inst.Anchored and inst.Name ~= "RRHitHead" and not string.find(inst.Name, "Hitbox", 1, true) then
            local m = inst:FindFirstAncestorOfClass("Model")
            if not m or (not Players:GetPlayerFromCharacter(m) and m:GetAttribute("RRKind") == nil and m:GetAttribute("CarKey") == nil and not m:FindFirstChild("Chassis")) then
                return true
            end
        end
        local ln = string.lower(inst.Name)
        if string.find(ln, "fx", 1, true) or string.find(ln, "smoke", 1, true)
            or string.find(ln, "dust", 1, true) or string.find(ln, "casing", 1, true)
            or string.find(ln, "shell", 1, true) or string.find(ln, "tracer", 1, true)
            or string.find(ln, "debris", 1, true) or string.find(ln, "blood", 1, true) then
            return true
        end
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

-- Party mates share my RRParty id (set by the game on every member). They are never targeted by aimbot,
-- silent aim, RAGE, auto shoot or triggerbot. ESP still draws them.
function TARGET.partyMate(plr)
    if CFG.SkipParty == false then return false end
    local mine = LocalPlayer:GetAttribute("RRParty")
    if mine == nil or mine == "" then return false end
    return plr:GetAttribute("RRParty") == mine
end

function TARGET.valid(plr, part, teamCheck, seeFn, char, hum, ignoreRoles, ignoreDowned)
    if plr == LocalPlayer then return false end
    if whitelisted(plr) then return false end
    if not ignoreRoles and TARGET.partyMate(plr) then return false end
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

do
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
    local ok, vis = pcall(function()
        return win and win.MainFrame and win.MainFrame.Visible == true
    end)
    if ok and vis and Library.Toggled ~= false then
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

do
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
GENV.__ZEX_RENDER_GEN = (tonumber(GENV.__ZEX_RENDER_GEN) or 0) + 1
local MY_RENDER_GEN = GENV.__ZEX_RENDER_GEN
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
        local ok, match = pcall(function()
            return sg:IsA("ScreenGui") and (sg.Name == "ZEX_ESP" or sg.Name == "ZEX_LOOT_ESP" or sg.Name == "ZEX_CARSPY" or sg.Name == "ZEX_OVERLAY" or sg.Name == "ZEX_SILENT" or sg.Name == "ZEX_TRACER")
        end)
        if ok and match then
            pcall(function() sg:Destroy() end)
        end
    end
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("Highlight") and (d.Name == "ZEX_Chams" or d.Name == "ZEX_ChamsVisible" or d.Name == "ZEX_ChamsHidden" or d.Name == "ZEX_TargetHL" or d.Name == "ZEX_CarHL") then
            pcall(function() d:Destroy() end)
        end
    end
end

local function uiParent()
    local lp = game:GetService("Players").LocalPlayer
    local pg = lp and lp:FindFirstChild("PlayerGui")
    return pg or (gethui and gethui()) or CoreGui
end

local function espGui()
    if ESP_GUI and ESP_GUI.Parent then return ESP_GUI end
    local parent = uiParent()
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

-- OOF arrow images: one anti-aliased arrowhead drawn once into EditableImages and reused by every
-- off-screen indicator. Fill is white (tinted per role through ImageColor3), outline is black.
local OOF_IMG = { tried = false, fill = nil, outline = nil, size = 96 }
local function oofImages()
    if OOF_IMG.tried then return OOF_IMG.fill, OOF_IMG.outline end
    OOF_IMG.tried = true
    pcall(function()
        local N = OOF_IMG.size
        local poly = { { 48, 15 }, { 79, 81 }, { 48, 65 }, { 17, 81 } } -- tip, right wing, notch, left wing (pointing up)
        local function segDist(px, py, ax, ay, bx, by)
            local dx, dy = bx - ax, by - ay
            local t = math.clamp(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy), 0, 1)
            local cx, cy = ax + dx * t, ay + dy * t
            return math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2)
        end
        local function signed(px, py)
            local d, inside = math.huge, false
            local j = #poly
            for i = 1, #poly do
                local a, b = poly[i], poly[j]
                local sd = segDist(px, py, a[1], a[2], b[1], b[2])
                if sd < d then d = sd end
                if (a[2] > py) ~= (b[2] > py) and px < (b[1] - a[1]) * (py - a[2]) / (b[2] - a[2]) + a[1] then
                    inside = not inside
                end
                j = i
            end
            return inside and -d or d
        end
        local AssetService = game:GetService("AssetService")
        local fillImg = AssetService:CreateEditableImage({ Size = Vector2.new(N, N) })
        local outImg = AssetService:CreateEditableImage({ Size = Vector2.new(N, N) })
        local fb, ob = buffer.create(N * N * 4), buffer.create(N * N * 4)
        local round = 3.2   -- corner radius: the polygon is inset by this much and grown back
        local outline = 3.4 -- outline width in image pixels
        for y = 0, N - 1 do
            for x = 0, N - 1 do
                local sd = signed(x + 0.5, y + 0.5)
                local fa = math.clamp(0.5 - (sd - round), 0, 1)
                local oa = math.clamp(0.5 - (sd - round - outline), 0, 1) * 0.92
                local o = (y * N + x) * 4
                buffer.writeu8(fb, o, 255); buffer.writeu8(fb, o + 1, 255); buffer.writeu8(fb, o + 2, 255)
                buffer.writeu8(fb, o + 3, math.floor(fa * 255 + 0.5))
                buffer.writeu8(ob, o, 0); buffer.writeu8(ob, o + 1, 0); buffer.writeu8(ob, o + 2, 0)
                buffer.writeu8(ob, o + 3, math.floor(oa * 255 + 0.5))
            end
        end
        fillImg:WritePixelsBuffer(Vector2.zero, Vector2.new(N, N), fb)
        outImg:WritePixelsBuffer(Vector2.zero, Vector2.new(N, N), ob)
        OOF_IMG.fill, OOF_IMG.outline = Content.fromObject(fillImg), Content.fromObject(outImg)
    end)
    return OOF_IMG.fill, OOF_IMG.outline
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

    -- Off-screen arrows: two anti-aliased images (black outline under a tinted fill). If the client can't
    -- create EditableImages, the old 4-segment vector arrow is built instead.
    local imgFill, imgOut = oofImages()
    if imgFill and imgOut then
        local function arrowImage(name, content, z)
            local im = Instance.new("ImageLabel")
            im.Name = name
            im.BackgroundTransparency = 1
            im.BorderSizePixel = 0
            im.AnchorPoint = Vector2.new(0.5, 0.5)
            im.Size = UDim2.fromOffset(34, 34)
            im.ImageContent = content
            im.Visible = false
            im.ZIndex = z
            im.Parent = parent
            return im
        end
        e.oofB = arrowImage("oofOutline", imgOut, ESP_Z.box + 3)
        e.oofA = arrowImage("oofFill", imgFill, ESP_Z.box + 4)
        -- oofC/oofD alias the two images so the hide/destroy helpers that touch all four handles keep working
        e.oofC, e.oofD = e.oofA, e.oofB
        e.oofImg = true
    else
        e.oofA = espBox(parent, "oofA", ESP_Z.box + 3)
        e.oofA.AnchorPoint = Vector2.new(0.5, 0.5)
        local oaS = Instance.new("UIStroke"); oaS.Thickness = 1; oaS.Color = Color3.new(0, 0, 0); oaS.Transparency = 0.2; oaS.Parent = e.oofA
        e.oofB = espBox(parent, "oofB", ESP_Z.box + 3)
        e.oofB.AnchorPoint = Vector2.new(0.5, 0.5)
        local obS = Instance.new("UIStroke"); obS.Thickness = 1; obS.Color = Color3.new(0, 0, 0); obS.Transparency = 0.2; obS.Parent = e.oofB
        e.oofC = espBox(parent, "oofC", ESP_Z.box + 3)
        e.oofC.AnchorPoint = Vector2.new(0.5, 0.5)
        local ocS = Instance.new("UIStroke"); ocS.Thickness = 1; ocS.Color = Color3.new(0, 0, 0); ocS.Transparency = 0.25; ocS.Parent = e.oofC
        e.oofD = espBox(parent, "oofD", ESP_Z.box + 3)
        e.oofD.AnchorPoint = Vector2.new(0.5, 0.5)
        local odS = Instance.new("UIStroke"); odS.Thickness = 1; odS.Color = Color3.new(0, 0, 0); odS.Transparency = 0.25; odS.Parent = e.oofD
    end
    e.oofTxt = makeLabel(parent, "oofTxt", ESP_Z.box + 4, Enum.Font.GothamBold, 10)
    e.oofTxt.AnchorPoint = Vector2.new(0.5, 0.5)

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
    if e.oofC then e.oofC.Visible = false end
    if e.oofD then e.oofD.Visible = false end
    if e.oofTxt then e.oofTxt.Visible = false end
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
    if e.oofC then pcall(function() e.oofC:Destroy() end) end
    if e.oofD then pcall(function() e.oofD:Destroy() end) end
    if e.oofTxt then pcall(function() e.oofTxt:Destroy() end) end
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
    local boxColor = dim(CFG.EspRoleColors and roleCol or CFG.EspBoxColor, fade)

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
        setVisible(e.oofC, false)
        setVisible(e.oofD, false)
        setVisible(e.oofTxt, false)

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

        -- Bottom metadata: [Role] ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· 42m ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â· Weapon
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
            local halfW, halfH = vp.X * 0.5, vp.Y * 0.5
            local camCF = cam.CFrame
            local rootPos = root.Position
            local sp = cam:WorldToViewportPoint(rootPos)
            local look = camCF.LookVector
            local flatFwd = Vector3.new(look.X, 0, look.Z)
            if flatFwd.Magnitude < 0.05 then
                local up = camCF.UpVector
                flatFwd = Vector3.new(-up.X, 0, -up.Z)
            end
            flatFwd = (flatFwd.Magnitude > 0.01) and flatFwd.Unit or Vector3.new(0, 0, -1)
            local flatRight = Vector3.new(-flatFwd.Z, 0, flatFwd.X)
            local delta = rootPos - camCF.Position
            local yawDx = delta:Dot(flatRight)
            local yawDy = -delta:Dot(flatFwd)
            local yawMag = math.sqrt(yawDx * yawDx + yawDy * yawDy)
            local yux = (yawMag > 1e-3) and (yawDx / yawMag) or 0
            local yuy = (yawMag > 1e-3) and (yawDy / yawMag) or 1

            local ux, uy = yux, yuy
            if sp.Z > 0.4 then
                local sdx, sdy = sp.X - halfW, sp.Y - halfH
                local smag = math.sqrt(sdx * sdx + sdy * sdy)
                if smag > 1e-3 then
                    local sux, suy = sdx / smag, sdy / smag
                    local blend = math.clamp((sp.Z - 0.4) / 3.6, 0, 1)
                    local bx = yux + (sux - yux) * blend
                    local by = yuy + (suy - yuy) * blend
                    local bmag = math.sqrt(bx * bx + by * by)
                    if bmag > 1e-3 then
                        ux, uy = bx / bmag, by / bmag
                    end
                end
            end

            local px, py = -uy, ux
            local radiusSetting = tonumber(CFG.EspOOFRadius) or 260
            local activeRingR = 0
            if CFG.FovEnabled then
                if CFG.SilentEnabled and CFG.SilentCircle then
                    activeRingR = math.min(tonumber(CFG.SilentFOV) or 150, halfW)
                elseif CFG.AimBotEnabled and CFG.AimBotCircle then
                    activeRingR = math.min(math.clamp(tonumber(CFG.AimBotFOV) or 350, 0, 600) * (vp.Y / 1080), halfW)
                end
            end
            -- The RAGE ring is drawn independently of the FOV toggle, so the
            -- arrows have to clear it as well or they sit inside the circle.
            if CFG.RageEnabled and CFG.RageCircle then
                local rageR = math.min(math.clamp(tonumber(CFG.RageFOV) or 230, 30, 600) * (vp.Y / 1080), halfW)
                if rageR > activeRingR then activeRingR = rageR end
            end
            -- Always push arrows cleanly OUTSIDE the active FOV ring (+42px clearance)
            local wantR = radiusSetting
            if activeRingR > 0 then
                wantR = math.max(wantR, activeRingR + 42)
            end
            -- Directional clamp to rectangular viewport borders so wide/large FOV circles never crush arrows inward
            local margin = 28
            local maxRx = (math.abs(ux) > 1e-3) and ((halfW - margin) / math.abs(ux)) or 9999
            local maxRy = (math.abs(uy) > 1e-3) and ((halfH - margin) / math.abs(uy)) or 9999
            local maxEdgeR = math.max(55, math.min(maxRx, maxRy))
            local r = math.clamp(wantR, 48, maxEdgeR)

            local scale = math.clamp(1.26 - dist / 460, 0.90, 1.24)
            local arrowCol = dim(roleCol, fade * 0.32)

            -- Outward-pointing tactical delta arrowhead (sits cleanly outside the FOV ring)
            local tipX, tipY = halfW + ux * (r + 16 * scale), halfH + uy * (r + 16 * scale)
            local baseR = r - 1.5 * scale
            local spread = 9.8 * scale
            local wingLX, wingLY = halfW + ux * baseR + px * spread, halfH + uy * baseR + py * spread
            local wingRX, wingRY = halfW + ux * baseR - px * spread, halfH + uy * baseR - py * spread
            local notchX, notchY = halfW + ux * (r + 4.2 * scale), halfH + uy * (r + 4.2 * scale)

            local arrowSize = math.clamp(36 * scale, 30, 46)
            if e.oofImg then
                local ax, ay = halfW + ux * (r + 4 * scale), halfH + uy * (r + 4 * scale)
                local rot = math.deg(math.atan2(ux, -uy)) -- image points up; Rotation is clockwise
                local pos, sz = UDim2.fromOffset(ax, ay), UDim2.fromOffset(arrowSize, arrowSize)
                e.oofB.Position = pos; e.oofB.Size = sz; e.oofB.Rotation = rot
                e.oofA.Position = pos; e.oofA.Size = sz; e.oofA.Rotation = rot
                setColor(e.oofA, "ImageColor3", arrowCol)
                setVisible(e.oofB, true)
                setVisible(e.oofA, true)
            else
                placeLine(e.oofA, tipX, tipY, wingLX, wingLY, 2.6)
                setColor(e.oofA, "BackgroundColor3", arrowCol)
                setVisible(e.oofA, true)

                placeLine(e.oofB, tipX, tipY, wingRX, wingRY, 2.6)
                setColor(e.oofB, "BackgroundColor3", arrowCol)
                setVisible(e.oofB, true)

                placeLine(e.oofC, wingLX, wingLY, notchX, notchY, 2.0)
                setColor(e.oofC, "BackgroundColor3", arrowCol)
                setVisible(e.oofC, true)

                placeLine(e.oofD, wingRX, wingRY, notchX, notchY, 2.0)
                setColor(e.oofD, "BackgroundColor3", arrowCol)
                setVisible(e.oofD, true)

            end

            if CFG.EspDistance then
                local dTxt = tostring(math.floor(dist)) .. "m"
                if e.oofTxt.Text ~= dTxt then e.oofTxt.Text = dTxt end
                -- Keep distance tag tucked right behind the chevron but still outside the FOV circle
                local txtR = (activeRingR > 0) and math.max(r - 13 * scale, math.min(activeRingR + 16, maxEdgeR - 12)) or (r - 14 * scale)
                if e.oofImg then txtR = r - arrowSize * 0.5 - 9 end
                e.oofTxt.Position = UDim2.fromOffset(halfW + ux * txtR, halfH + uy * txtR)
                setColor(e.oofTxt, "TextColor3", arrowCol)
                setVisible(e.oofTxt, true)
            else
                setVisible(e.oofTxt, false)
            end
        else
            setVisible(e.oofA, false)
            setVisible(e.oofB, false)
            setVisible(e.oofC, false)
            setVisible(e.oofD, false)
            setVisible(e.oofTxt, false)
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
    pingSec = 0.075, pingAt = -1, pingLive = false,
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

-- Live EMA-smoothed ping sampler (5Hz, supports up to 480ms high-latency servers).
function SA.pingSeconds()
    local now = os.clock()
    if now - SA.pingAt < 0.20 then return SA.pingSec end
    SA.pingAt = now

    -- Player:GetNetworkPing() returns seconds and is the direct figure the
    -- engine uses. Stats.Network only reports what the last RTT sample was and
    -- reads 0 on some executors, which silently fell back to the 75ms default
    -- and under-led by ~100ms on a 175ms connection - the exact miss that shows
    -- up on moving cars and not on stationary targets.
    local raw = nil
    pcall(function()
        if LocalPlayer and LocalPlayer.GetNetworkPing then
            local p = LocalPlayer:GetNetworkPing()
            if type(p) == "number" and p > 0 then raw = p end
        end
    end)

    if not raw then
        pcall(function()
            local net = game:GetService("Stats").Network
            local item = net and net.ServerStatsItem and net.ServerStatsItem["Data Ping"]
            local p = item and item:GetValue()
            if type(p) == "number" and p > 0 then raw = p / 1000 end
        end)
    end

    if raw then
        local s = math.clamp(raw, 0.012, 0.48)
        if SA.pingSec > 0 then
            -- Fast attack on ping spikes, smooth decay
            local alpha = (s > SA.pingSec) and 0.44 or 0.26
            SA.pingSec = SA.pingSec + (s - SA.pingSec) * alpha
        else
            SA.pingSec = s
        end
        SA.pingLive = true
    end

    return SA.pingSec
end

-- Dual-window 2nd-order kinematics + remote lag/jitter detector:
--   â€¢ Short window (>=24ms) + medium rolling window (~105ms) cancels remote high-ping stall/burst spikes.
--   â€¢ Measures remote replication jitter (0..1) by comparing AssemblyLinearVelocity vs position steps.
--   â€¢ Distinguishes true ADAD strafe reversals from 1-tick network stalls so high-ping runners keep full lead.
function SA.sampleKinematics(key, refPart, physVel)
    if not key or not refPart or not refPart:IsA("BasePart") then
        return physVel or Vector3.zero, physVel or Vector3.zero, 1, Vector3.zero, 0
    end
    local now = os.clock()
    local pos = refPart.Position
    local raw = physVel or refPart.AssemblyLinearVelocity or Vector3.zero
    local rec = SA.velTrack[key]
    if not rec then
        rec = {
            pos = pos, at = now,
            medPos = pos, medAt = now, medVel = raw,
            vel = raw, smooth = raw, accel = Vector3.zero,
            stab = 1, jitter = 0, stopAt = 0,
        }
        SA.velTrack[key] = rec
        return raw, raw, 1, Vector3.zero, 0
    end

    -- Roll 105ms medium-window velocity anchor (averages across 2-3 network packets)
    local medDt = now - (rec.medAt or now)
    if medDt >= 0.095 and medDt <= 0.55 then
        rec.medVel = (pos - rec.medPos) / medDt
        rec.medPos = pos
        rec.medAt = now
    elseif medDt > 0.55 then
        rec.medPos = pos
        rec.medAt = now
        rec.medVel = raw
    end

    local dt = now - rec.at
    if dt < 0.024 then
        if raw.Magnitude > 0.2 then
            return raw * 0.58 + rec.vel * 0.42, rec.smooth, rec.stab, rec.accel, rec.jitter or 0
        end
        return rec.vel, rec.smooth, rec.stab, rec.accel, rec.jitter or 0
    end
    if dt <= 0.45 then
        local fdVel = (pos - rec.pos) / dt
        -- Clamp extreme single-tick teleport catch-up bursts from lagging remote clients
        local rawMag = raw.Magnitude
        local maxReasonable = math.max(rawMag * 1.65 + 14, 38)
        if fdVel.Magnitude > maxReasonable then
            fdVel = fdVel.Unit * maxReasonable
        end

        local rawHoriz = Vector3.new(raw.X, 0, raw.Z)
        local fdHoriz = Vector3.new(fdVel.X, 0, fdVel.Z)
        local instJitter = 0
        if rawHoriz.Magnitude > 4.5 or fdHoriz.Magnitude > 6.5 then
            local denom = math.max(rawHoriz.Magnitude, fdHoriz.Magnitude, 6.0)
            local diffRatio = (fdHoriz - rawHoriz).Magnitude / denom
            instJitter = math.clamp((diffRatio - 0.22) * 1.45, 0, 1)
        end
        local jAlpha = (instJitter > (rec.jitter or 0)) and 0.42 or 0.18
        rec.jitter = (rec.jitter or 0) + (instJitter - (rec.jitter or 0)) * jAlpha

        -- When remote target has high packet jitter, favor replicated physics velocity + 105ms rolling mean
        local medV = rec.medVel or fdVel
        local blended
        if rawMag > 0.5 then
            if rec.jitter > 0.28 then
                blended = raw * 0.62 + medV * 0.26 + fdVel * 0.12
            else
                blended = raw * 0.56 + fdVel * 0.30 + medV * 0.14
            end
        else
            blended = fdVel * 0.65 + medV * 0.35
        end

        local prevSmooth = rec.smooth
        local prevHoriz = Vector3.new(prevSmooth.X, 0, prevSmooth.Z)
        local curHoriz = Vector3.new(blended.X, 0, blended.Z)
        local stab = 1
        if prevHoriz.Magnitude > 3.0 and curHoriz.Magnitude > 1.8 then
            local cosSim = math.clamp(prevHoriz.Unit:Dot(curHoriz.Unit), -1, 1)
            stab = math.clamp(0.28 + 0.72 * math.max(0, cosSim), 0.28, 1.0)
            rec.stopAt = 0
        elseif curHoriz.Magnitude < 1.8 and prevHoriz.Magnitude > 4.5 then
            -- Only treat as real stop if AssemblyLinearVelocity ALSO dropped for >55ms (ignores 1-tick lag stalls!)
            if rawHoriz.Magnitude < 2.2 then
                if (rec.stopAt or 0) == 0 then rec.stopAt = now end
                if (now - rec.stopAt) >= 0.048 then
                    stab = 0.28
                else
                    stab = math.max(rec.stab * 0.82, 0.58)
                end
            else
                stab = math.max(rec.stab, 0.72)
            end
        else
            rec.stopAt = 0
        end

        local rawAccel = (blended - prevSmooth) / dt
        local horizAccel = Vector3.new(rawAccel.X, 0, rawAccel.Z)
        if horizAccel.Magnitude > 140 then
            horizAccel = horizAccel.Unit * 140
        end
        local alpha = math.clamp(dt / 0.050, 0.30, 0.82)
        rec.smooth = prevSmooth:Lerp(blended, alpha)
        rec.accel = rec.accel:Lerp(horizAccel, math.clamp(dt / 0.068, 0.22, 0.65))
        rec.vel = blended
        local stabRate = (stab < rec.stab) and 0.78 or math.clamp(dt / 0.052, 0.32, 0.78)
        rec.stab = rec.stab + (stab - rec.stab) * stabRate
        rec.pos = pos
        rec.at = now
    else
        rec.pos, rec.at = pos, now
        rec.medPos, rec.medAt, rec.medVel = pos, now, raw
        rec.vel, rec.smooth = raw, raw
        rec.accel = Vector3.zero
        rec.stab, rec.jitter, rec.stopAt = 1, 0, 0
    end
    return rec.vel, rec.smooth, rec.stab, rec.accel, rec.jitter or 0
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

-- Compact 10-point 3D window grid for seated occupants: covers upper glass band + fore/aft (Â±Z)
-- + lateral (Â±X) with zero redundant overlap, tested via pure-Lua CarHit after a 1-ray wall precheck.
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

-- Adaptive "Smart" hitbox evaluator:
-- Picks RRHitHead when shots are high-confidence (steady/close-mid, clean latency),
-- and dynamically shifts to Hitbox_Chest (2.2x center-of-mass envelope) on high ping,
-- remote packet jitter, rapid ADAD strafe juking, airborne jumps, low-HP finishers, or long sprints.
function SA.shouldSmartChest(model, rig, refOrigin)
    local hrp, chest = rig.hrp, rig.chest
    if not hrp or not chest then return false end
    local dist = refOrigin and (hrp.Position - refOrigin).Magnitude or 40
    local vel = hrp.AssemblyLinearVelocity or Vector3.zero
    local rec = SA.velTrack[model]
    if rec and rec.smooth and rec.smooth.Magnitude > vel.Magnitude then
        vel = vel * 0.5 + rec.smooth * 0.5
    end
    local horizSpeed = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
    local vertSpeed = math.abs(vel.Y)
    local pingSec = SA.pingSeconds()
    local jitter = (rec and rec.jitter) or 0
    local stab = (rec and rec.stab) or 1
    local hum = rig.hum

    -- Low-HP moving finisher: guarantee center-of-mass kill shot instead of risking small head miss
    if hum and hum.Health > 0 and hum.Health <= 28 and horizSpeed > 7.5 and dist > 14 then
        return true
    end
    -- High local ping or high remote packet jitter while target is moving
    if (pingSec >= 0.130 and horizSpeed > 9.5 and dist > 14)
        or (pingSec >= 0.185 and horizSpeed > 5.0)
        or (jitter >= 0.38 and horizSpeed > 7.5 and dist > 12) then
        return true
    end
    -- Erratic ADAD strafe juking or fast jump/fall arc
    if (stab < 0.60 and horizSpeed > 8.5 and dist > 16)
        or (vertSpeed > 10.5 and dist > 16) then
        return true
    end
    -- Mid/long-range sprinting or extreme distance
    if (dist > 68 and horizSpeed > 19.5) or dist > 122 then
        return true
    end
    return false
end

local function saPart(model, rig)
    rig = rig or SA.getRig(model)
    if TARGET.seated(model) then
        return rig.head or rig.chest or rig.hrp
    end
    if CFG.SilentPart == "Chest" then
        return rig.chest or rig.hrp
    elseif CFG.SilentPart == "Smart" then
        local cam = currentCamera()
        if SA.shouldSmartChest(model, rig, cam and cam.CFrame.Position) then
            return rig.chest or rig.hrp
        end
        return rig.head or rig.chest or rig.hrp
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
                            -- kind == nil / "miss" means the ray never touched the
                            -- bodywork: the head or shoulder is sticking out above
                            -- the roof. That is a clean shot, not a rejected one.
                            local pass = (kind == nil) or (kind == "miss") or (kind == "none")
                                or (kind == "through")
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

local function saVisible(model, origin, rig, forceFresh)
    rig = rig or SA.getRig(model)
    local ownCar = TARGET.seatCar(model)
    if ownCar then
        return SA.visibleSeated(model, rig, ownCar)
    end
    if not forceFresh and (SA.hidden[model] or 0) > os.clock() then return nil end
    local useChest = (CFG.SilentPart == "Chest")
    local speed = 0
    local dist = 40
    local hrp = rig.hrp
    if hrp then
        local vel = hrp.AssemblyLinearVelocity
        speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
        if origin then dist = (hrp.Position - origin).Magnitude end
        if CFG.SilentPart == "Smart" and SA.shouldSmartChest(model, rig, origin) then
            useChest = true
        end
    end

    -- Fast solid-building pre-reject on distant targets (>38 studs): if a solid building wall blocks
    -- head & chest centers >12 studs in front of the target, don't burn 42 micro-offset rays on them
    -- (prevents distant enemies behind houses near crosshair from starving SA.budget before close targets!).
    if dist > 38 then
        local cam = Workspace.CurrentCamera or currentCamera()
        local probeFrom = (cam and cam.CFrame.Position) or origin
        local pHead = rig.head
        local pChest = rig.chest or hrp
        if probeFrom and pHead and pChest and SA.budget >= 2 then
            local myChar = LocalPlayer.Character
            local filt = { model }
            if myChar then filt[#filt + 1] = myChar end
            local myCar = myChar and TARGET.seatCar(myChar)
            if myCar then filt[#filt + 1] = myCar end
            local params = TARGET.params
            params.FilterDescendantsInstances = filt
            SA.budget = SA.budget - 2
            local dH = pHead.Position - probeFrom
            local dC = pChest.Position - probeFrom
            local h1 = TARGET.rayThrough(probeFrom, dH, params)
            if not h1 then
                SA.hidden[model] = nil
                local pickP = useChest and pChest or pHead
                if pickP == pHead or not TARGET.rayThrough(probeFrom, dC, params) then
                    return pickP, Vector3.zero
                end
                return pHead, Vector3.zero
            end
            local h2 = TARGET.rayThrough(probeFrom, dC, params)
            if not h2 then
                SA.hidden[model] = nil
                return pChest, Vector3.zero
            end
            -- Both rays hit obstacles far in front of the target (>12 studs earlier = solid building/terrain, not thin cover)
            if h1.Distance < (dH.Magnitude - 12) and h2.Distance < (dC.Magnitude - 12)
                and not TARGET.seatCar(model)
                and not (h1.Instance and h1.Instance:FindFirstAncestorOfClass("Model") and h1.Instance:FindFirstAncestorOfClass("Model"):FindFirstChild("Chassis"))
                and not (h2.Instance and h2.Instance:FindFirstAncestorOfClass("Model") and h2.Instance:FindFirstAncestorOfClass("Model"):FindFirstChild("Chassis")) then
                if not forceFresh and speed < 14 then
                    SA.hidden[model] = os.clock() + 0.08
                end
                return nil
            end
        end
    end

    local order = useChest and SA.seeChest or SA_SEE
    local maxOffsets = (dist > 65) and 3 or #SA_OFF
    for i = 1, #order do
        local part = model:FindFirstChild(order[i])
        if part and part:IsA("BasePart") then
            local sz = part.Size * 0.24
            local pcf = part.CFrame
            for k = 1, maxOffsets do
                if SA.budget <= 0 then return nil end
                SA.budget = SA.budget - 1
                local off = SA_OFF[k] * sz
                if TARGET.canSeePoint(model, pcf:PointToWorldSpace(off), false) then
                    SA.hidden[model] = nil
                    return part, off
                end
            end
        end
    end
    if not forceFresh and SA.budget > 0 and speed < 14 then
        SA.hidden[model] = os.clock() + 0.06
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
                    if not ally and TARGET.partyMate(plr) then ally = true end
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
    local cam = Workspace.CurrentCamera or currentCamera()
    if not cam then return nil end
    local now = os.clock()
    if not forceFresh then
        local last = auto and SA.autoAt or SA.cacheAt
        local cached = auto and SA.auto or SA.cache
        -- 35Hz render scan keeps CPU near 0% while targetMarkerStep projects at full FPS
        if now - last < 0.028 then return cached end
    elseif now - SA.shotAt < 0.002 and SA.shot ~= nil then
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
    SA.budget = forceFresh and 260 or 150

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
    local maxScan = math.min(#rows, forceFresh and 12 or 8)
    for i = 1, maxScan do
        local r = rows[i]
        if r.part.Parent == r.t.model then
            local vpart, off = saVisible(r.t.model, from, r.rig, forceFresh)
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

    -- Continuity grace hold (150ms seated, 115ms on-foot) so transient 1-frame gunfire smoke/casings
    -- never drop target lock mid-burst while the enemy remains alive inside FOV.
    if result then
        local holdDur = TARGET.seated(result.t.model) and 0.15 or 0.115
        if auto then
            SA.autoGracePick = result
            SA.autoGraceUntil = now + holdDur
        else
            SA.graceModel = result.t.model
            SA.gracePick = result
            SA.graceUntil = now + holdDur
        end
    else
        local gp = auto and SA.autoGracePick or SA.gracePick
        local gUntil = auto and SA.autoGraceUntil or SA.graceUntil
        if gp and now < gUntil and gp.part and gp.part.Parent == gp.t.model and inFovModels[gp.t.model] then
            local rig = SA.getRig(gp.t.model)
            if rig.hum and rig.hum.Health > 0 then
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

-- Wire exact server-validated GunFeel.tripod barrel helper into TARGET.muzzlePos using calibrated
-- character base offset (character in computeShot is ground/foot base, ~3 studs below HRP).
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
        local charBase = root.Position + (SA.charOffset or Vector3.new(0, -3.0, 0))
        local d = targetPos - (charBase + Vector3.new(0, 4.4, 0))
        if d.Magnitude < 0.2 then return nil end
        local okG, _, gp = pcall(GunFeel.tripod, charBase, d.Unit, shotTri)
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
            local gp = (typeof(fallbackOrigin) == "Vector3" and fallbackOrigin) or (characterPos + Vector3.new(0, 4.4, 0))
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
--   â€¢ Vehicles: exact circular-arc yaw integration + longitudinal accel/braking + radial approach guard.
--   â€¢ On-foot: transverse/radial decomposition relative to barrel ray + RTT+interp reconciliation +
--     instant strafe-reversal/deceleration damping + ground-clamped parabolic jump/fall gravity arc.
function SA.computeLeadDelta(tModel, tCar, rawPt, shooterOrigin, manualOverride)
    local rig = tModel and SA.getRig(tModel)
    local hum = rig and rig.hum
    local seat = hum and hum.SeatPart
    local isSeated = (seat ~= nil) or (tCar ~= nil)
    local rayVec = (typeof(shooterOrigin) == "Vector3") and (rawPt - shooterOrigin) or Vector3.new(0, 0, -35)
    local dist = math.max(rayVec.Magnitude, 0.5)
    local flatRay = Vector3.new(rayVec.X, 0, rayVec.Z)
    local rayDirH = (flatRay.Magnitude > 0.2) and flatRay.Unit or Vector3.new(0, 0, -1)
    local pingSec = SA.pingSeconds()
    local manualLead = tonumber(manualOverride) or tonumber(CFG.SilentPredict) or 0

    if isSeated then
        local _, chassis = TARGET.getCarShape(tCar)
        chassis = chassis or (seat and seat:IsA("BasePart") and seat)
        if not chassis or not chassis:IsA("BasePart") then return Vector3.zero, true end
        local linVel, smoothVel, _, accel, jitter = SA.sampleKinematics(tCar or tModel, chassis, chassis.AssemblyLinearVelocity)
        local useLin = linVel:Lerp(smoothVel, 0.25 + (jitter or 0) * 0.25)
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
            -- Full RTT + server->client vehicle replicator interpolation buffer + remote jitter allowance (up to 450ms)
            local base = pingSec * 1.08 + 0.064 + (jitter or 0) * 0.028
            local speedBoost = math.clamp((flatSpeed - 12) / 75, 0, 0.34)
            lead = math.clamp(base * (1 + speedBoost * 0.36), 0.075, 0.45)
            if dist < 14 then
                local closeMin = math.clamp(0.68 + pingSec * 0.75, 0.68, 0.90)
                lead = lead * math.clamp(closeMin + (1 - closeMin) * (dist / 14), closeMin, 1.0)
            end
        end

        -- Exact analytic circular-arc integration for turning / drifting vehicles
        local wy = angVel.Y
        local dx, dz
        if math.abs(wy) > 0.08 and flatSpeed > 8 then
            local theta = math.clamp(wy * lead, -1.05, 1.05)
            local sinT, oneMinusCos = math.sin(theta), 1 - math.cos(theta)
            -- Roblox Y-up yaw: d/dt(v) = wy Ã— v = (wy*vz, 0, -wy*vx)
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

    -- On-foot prediction: high-ping RTT + remote jitter compensation + transverse/radial split + floor-clamped gravity arc
    local refPart = rig and rig.hrp
    if not refPart or not refPart:IsA("BasePart") then return Vector3.zero, false end
    local instVel, smoothVel, stab, accel, jitter = SA.sampleKinematics(tModel, refPart, refPart.AssemblyLinearVelocity)
    jitter = jitter or 0
    local smoothMix = math.clamp((1 - stab * 0.58) + jitter * 0.24, 0.18, 0.85)
    local vel = instVel:Lerp(smoothVel, smoothMix)
    local horiz = Vector3.new(vel.X, 0, vel.Z)
    local horizSpeed = horiz.Magnitude
    local vertSpeed = vel.Y
    if horizSpeed < 1.0 and math.abs(vertSpeed) < 2.6 then
        return Vector3.zero, false
    end

    local lead = manualLead
    if lead <= 0 then
        -- Live server-time hitboxes require full RTT + Humanoid interpolation (~56ms) + remote jitter buffer
        -- Scales smoothly up to 420ms so 150-350ms+ high-ping fights connect without undershooting
        local base = pingSec * 1.04 + 0.056 + jitter * 0.036
        local speedBoost = math.clamp((horizSpeed - 10) / 30, 0, 0.30)
        lead = math.clamp(base * (1 + speedBoost * 0.28), 0.065, 0.42)
    end

    -- Deceleration damping: if target is actively braking or reversing a strafe, trim lead immediately
    local decelFactor = 1.0
    if horizSpeed > 2.5 and accel.Magnitude > 4.0 and jitter < 0.55 then
        local alongAcc = accel:Dot(horiz.Unit)
        if alongAcc < -12 then
            decelFactor = math.clamp(1.0 + alongAcc / 115, 0.50, 1.0)
        elseif alongAcc > 10 and stab > 0.78 then
            decelFactor = math.clamp(1.0 + alongAcc / 210, 1.0, 1.14)
        end
    end

    -- Decompose horizontal velocity into transverse (cross-screen) and radial (along barrel ray)
    local radialSpeed = horiz:Dot(rayDirH)
    local radialVel = rayDirH * radialSpeed
    local transVel = horiz - radialVel

    -- Ping-adaptive CQC scaling: low ping keeps tight CQC envelope, high ping unlocks full lead even close-up
    local pingFlex = math.clamp(pingSec * 2.4 + jitter * 0.45, 0, 0.48)
    local cqcScale = 1.0
    if dist < 24 then
        local u = math.clamp((dist - 2.8) / 21.2, 0, 1)
        local minCqc = math.clamp(0.46 + pingFlex, 0.46, 0.88)
        cqcScale = minCqc + (1 - minCqc) * (u * u * (3 - 2 * u))
    end

    local stabFloor = math.clamp(0.48 + pingSec * 0.45 + jitter * 0.15, 0.48, 0.72)
    local transLead = lead * cqcScale * math.max(stab, stabFloor) * decelFactor
    local radialLead = lead * math.clamp(cqcScale * 0.88, 0.30, 0.96) * math.max(stab, 0.52)
    local horizDelta = transVel * transLead + radialVel * radialLead

    -- CQC hitbox envelope + anti-barrel-flip guard (widened proportionally on high ping so runners aren't under-led)
    if dist < 24 then
        local pingMult = 1 + math.clamp(pingSec * 3.0 + jitter * 0.65, 0, 1.35)
        local maxTrans = math.clamp(dist * 0.125 * pingMult, 0.65, 5.80)
        local transDelta = transVel * transLead
        if transDelta.Magnitude > maxTrans then
            transDelta = transDelta.Unit * maxTrans
        end
        local radDisp = radialSpeed * radialLead
        local minFront = math.max(2.0, dist * 0.40)
        if dist + radDisp < minFront then
            radDisp = minFront - dist
        end
        horizDelta = transDelta + rayDirH * radDisp
    end

    local vertDelta = 0
    if math.abs(vertSpeed) > 2.6 then
        local g = Workspace.Gravity or 196.2
        local vLead = math.min(lead * math.clamp(cqcScale, 0.58, 1.0), 0.28)
        -- Parabolic vertical displacement with floor clamp so falling targets don't aim underground
        vertDelta = vertSpeed * (vLead * 0.60) - 0.5 * g * (vLead * 0.48) * (vLead * 0.48)
        if vertSpeed < 0 and hum and hum.FloorMaterial ~= Enum.Material.Air then
            vertDelta = 0
        else
            vertDelta = math.clamp(vertDelta, -1.35, 1.20)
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
-- SILENT AIM (HOOKS GunFeel.computeShot â€” Rob Rush v2 compatible)
-- ============================================================
-- Uses GunFeel.tripod(character, aimDir, shotPos) directly for inputOrigin so
-- the shot ALWAYS spawns at the server-validated gun barrel position (~1.6 studs
-- from torso) at EVERY angle and distance â€” eliminating 3rd-person camera
-- sideways drift (which server v2 rejects) and close-range v70 overshoot.
if GunFeel and type(GunFeel.computeShot) == "function" then
    GunFeel.__ZEX_ORIG_COMPUTE = GunFeel.__ZEX_ORIG_COMPUTE or GunFeel.computeShot
    SA.combatRemote = ReplicatedStorage:FindFirstChild("RobRushWeapons")
        and ReplicatedStorage.RobRushWeapons:FindFirstChild("Combat")
    local installed = pcall(function()
        GunFeel.computeShot = function(weaponCfg, character, aimFrac, camCF, aimed, ignore)
            if typeof(character) == "Vector3" then
                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if myRoot then
                    local off = character - myRoot.Position
                    if off.Magnitude < 8 then SA.charOffset = off end
                end
            end

            local picked, rawPt, preTargetPt = nil, nil, nil
            local effCamCF = camCF
            if CFG.SilentEnabled and typeof(camCF) == "CFrame" and not UserInputService:GetFocusedTextBox() then
                -- Resolve fresh at shot time (with fallback to active render lock if fresh ray hit transient smoke)
                local r = (CFG.AutoShootEnabled and not CFG.AutoShootUseFOV)
                    and (saPick(true, true) or saPick(false, true))
                    or (saPick(false, true) or SA.live)
                if r and r.part and r.part.Parent then
                    local tModel = r.t and r.t.model
                    local rig = tModel and SA.getRig(tModel)
                    if not rig or not rig.hum or rig.hum.Health > 0 then
                        rawPt = r.part.CFrame:PointToWorldSpace(r.off or Vector3.zero)
                        picked = r
                        local approxOrigin = (typeof(character) == "Vector3" and (character + Vector3.new(0, 4.4, 0))) or camCF.Position
                        local preLead = SA.computeLeadDelta(tModel, tModel and TARGET.seatCar(tModel), rawPt, approxOrigin)
                        preTargetPt = rawPt + preLead
                        if (preTargetPt - camCF.Position).Magnitude > 0.5 then
                            effCamCF = CFrame.lookAt(camCF.Position, preTargetPt)
                        end
                    end
                end
            end

            -- Zero spread upvalue on GunFeel.spread (handles both numeric and table upvalues)
            if (CFG.NoSpread or picked ~= nil) and type(GunFeel.spread) == "function" and type(debug) == "table" then
                local okUp, up = pcall(debug.getupvalue, GunFeel.spread, 1)
                if okUp then
                    if type(up) == "table" and up.value ~= nil then
                        up.value = 0
                    elseif type(up) == "number" and type(debug.setupvalue) == "function" then
                        pcall(debug.setupvalue, GunFeel.spread, 1, 0)
                    end
                end
            end

            local spec = GunFeel.__ZEX_ORIG_COMPUTE(weaponCfg, character, aimFrac, effCamCF, aimed, ignore)
            if picked and rawPt and type(spec) == "table" then
                local charVec = (typeof(character) == "Vector3" and character) or nil
                local tModel = picked.t and picked.t.model
                local tCar = tModel and TARGET.seatCar(tModel)
                local seedOrigin = (typeof(spec.inputOrigin) == "Vector3" and spec.inputOrigin)
                    or (typeof(spec.origin) == "Vector3" and spec.origin)
                    or (charVec and (charVec + Vector3.new(0, 4.4, 0)))
                    or camCF.Position
                local leadDelta, isSeated = SA.computeLeadDelta(tModel, tCar, rawPt, seedOrigin)
                local targetPoint = rawPt + leadDelta

                local gunPos, aimDir
                if charVec then
                    gunPos, aimDir = SA.solveTripodShot(weaponCfg, charVec, aimFrac, spec.inputOrigin or spec.origin, spec.inputDir or spec.dir, targetPoint)
                else
                    gunPos = spec.inputOrigin or spec.origin or seedOrigin
                    local d = targetPoint - gunPos
                    aimDir = (d.Magnitude > 0.08) and d.Unit or (spec.inputDir or spec.dir)
                end

                -- For moving/parked vehicles, ensure the future barrel-to-target ray clears car pillars
                -- by re-selecting an open-window hitbox sample while preserving exact tripod gunPos.
                if isSeated and tCar and typeof(gunPos) == "Vector3" then
                    local clearRawPt = SA.resolveCarWindowPoint(tModel, tCar, picked.part, rawPt, gunPos, leadDelta)
                    if (clearRawPt - rawPt).Magnitude > 0.01 then
                        rawPt = clearRawPt
                        leadDelta = SA.computeLeadDelta(tModel, tCar, rawPt, gunPos)
                        targetPoint = rawPt + leadDelta
                        if charVec then
                            gunPos, aimDir = SA.solveTripodShot(weaponCfg, charVec, aimFrac, spec.inputOrigin or spec.origin, spec.inputDir or spec.dir, targetPoint)
                        elseif (targetPoint - gunPos).Magnitude > 0.08 then
                            aimDir = (targetPoint - gunPos).Unit
                        end
                    end
                end

                if typeof(gunPos) == "Vector3" and typeof(aimDir) == "Vector3" then
                    spec.origin = gunPos
                    spec.inputOrigin = gunPos
                    spec.inputDir = aimDir
                    spec.dir = aimDir
                    spec.start = 0
                    spec.__zexSilentDir = aimDir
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
    if type(spec) == "table" then
        if typeof(spec.__zexSilentDir) == "Vector3" then
            dir = spec.__zexSilentDir
        elseif CFG.NoSpread and typeof(spec.dir) == "Vector3" then
            dir = spec.dir
        end
    end
    local hit, origin = ORIGINAL_CAST(spec, dir)
    if bulletEmit then bulletEmit(spec, dir, hit) end
    return hit, origin
end

-- Instant Hit: resolve the pellet against the locked target before the game's
-- ray is allowed to stop on a wall, a car shell or a stray prop. The hit table
-- has the same fields CombatClient reads from a RaycastResult, so the server
-- receives the same shoot report it expects.
local function instantCast(spec, pelletDir)
    if type(spec) ~= "table" or typeof(pelletDir) ~= "Vector3" then return nil end
    if typeof(spec.origin) ~= "Vector3" then return nil end
    local range = tonumber(spec.range) or 0
    if range <= 0 then return nil end
    local origin = spec.origin + pelletDir * (tonumber(spec.start) or 0)
    if typeof(origin) ~= "Vector3" then return nil end

    local aim = GENV.__ZEX_AIMBOT
    local char, part, point
    if aim and aim.char and aim.char:IsDescendantOf(Workspace)
        and aim.part and aim.part.Parent == aim.char then
        char, part = aim.char, aim.part
        point = aim.point or aim.part.Position
    end
    if not char then
        local r = saPick(false, true)
        if r and r.part and r.part.Parent then
            char = r.t.model
            part = r.part
            point = part.CFrame:PointToWorldSpace(r.off or Vector3.zero)
        end
    end
    if not char or not part or typeof(point) ~= "Vector3" then return nil end

    local delta = point - origin
    if delta.Magnitude < 0.5 or delta.Magnitude > range then return nil end
    local dir = delta.Unit * range

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    local ignore = {}
    local myChar = LocalPlayer.Character
    if myChar then ignore[#ignore + 1] = myChar end
    params.FilterDescendantsInstances = ignore

    local hit = Workspace:Raycast(origin, dir, params)
    if hit then
        -- A car shell stops the vanilla ray. Ask the game's own resolver whether
        -- the pellet actually reaches the occupant through a window or over the roof.
        local person = TARGET.carPerson(hit.Instance, origin, dir, char)
        if person then hit = person end
    end
    if hit and hit.Instance and hit.Instance:IsDescendantOf(char) then
        return hit, origin, dir
    end
    -- Visible Only keeps the wall: no fake hit through cover. With it off the
    -- server is told the truth about where the pellets were aimed.
    if not CFG.SilentVisible then
        return {
            Position = point,
            Instance = part,
            Normal = -delta.Unit,
            Material = Enum.Material.Plastic,
            Distance = delta.Magnitude,
        }, origin, dir
    end
    return nil
end

local function rawCastPellet(spec, pelletDir)
    local stats = GENV.__ZEX_STATS
    if stats then stats.castCalls = stats.castCalls + 1 end
    if CFG.InstantHit then
        local hit, origin, dir = instantCast(spec, pelletDir)
        if hit then
            local stats2 = GENV.__ZEX_STATS
            if stats2 then stats2.instantHits = (stats2.instantHits or 0) + 1 end
            if bulletEmit then pcall(bulletEmit, spec, dir or pelletDir, hit) end
            return hit, origin
        end
    end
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
    local instant = CFG.InstantHit and true or false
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
            if b.rpm and type(w.rpm) == "number" then w.rpm = instant and 60000 or (b.rpm * mult) end
            if type(w.rr) == "table" then
                if b.cd then w.rr.cd = instant and 0.001 or (b.cd / mult) end
                if b.auto ~= nil then w.rr.auto = auto or b.auto end
            end
            if b.mode ~= nil then w.mode = auto and "auto" or b.mode end
            if b.rt then w.reloadTime = instant and 0.001 or (ireload and 0.05 or b.rt) end
            if type(w.shells) == "table" then
                if b.pre then w.shells.preTime = instant and 0.001 or (ireload and 0.02 or b.pre) end
                if b.cast then w.shells.castTime = instant and 0.001 or (ireload and 0.05 or b.cast) end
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
        tostring(CFG.InstantHit and 1 or 0),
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
    local maxDist = tonumber(CFG.AimBotMaxDist) or 0
    local camPos = cam.CFrame.Position
    local partChoice = (type(CFG.AimBotPart) == "string" and CFG.AimBotPart ~= "") and CFG.AimBotPart or "Head"
    local myParty = LocalPlayer:GetAttribute("RRParty")
    local inCone = 0
    local best, bestPart, bestChar, bestScore, bestScreen, bestRaw, bestVisible

    local locked = AIMBOT.lockedChar
    if locked and not locked:IsDescendantOf(Workspace) then
        AIMBOT.lockedChar = nil
        locked = nil
    end

    local function evaluateModel(char, hum, player)
        local seatedCar = TARGET.seatCar(char)
        local seated = seatedCar ~= nil
        local part, rawPt = aimSolve(char, partChoice, ref)
        if not part or not rawPt then return end

        -- Reject on the raw head/chest first so the expensive car solver and
        -- world rays only run for targets already inside the cone.
        local sp0, on0 = cam:WorldToViewportPoint(rawPt)
        if not on0 or sp0.Z <= 0 then return end
        local d0 = (Vector2.new(sp0.X, sp0.Y) - ref).Magnitude
        local isSticky = (locked ~= nil and char == locked)
        local limitFov = isSticky and (fov * 1.55) or fov
        if d0 > limitFov then return end

        local carVisible = true
        if seated and CFG.AimBotCars then
            local vpart, voff = SA.visibleSeated(char, SA.getRig(char), seatedCar)
            if vpart then
                part = vpart
                rawPt = vpart.CFrame:PointToWorldSpace(voff or Vector3.zero)
            else
                -- The head can still be peeking over the roof while the window
                -- sweep fails; fall back only when the plain line of sight is clear.
                if not TARGET.canSeePoint(char, rawPt) then return end
                carVisible = false
            end
        end

        if player then
            if TARGET.partyMate(player) then return end
            if not TARGET.valid(player, part, CFG.AimBotTeam, nil, char, hum) then return end
        else
            if not hum or hum.Health <= 0 or char:GetAttribute("RRState") == "Dead" then return end
            if CFG.IgnoreDowned and TARGET.downed(char) then return end
        end

        local visible = true
        if CFG.AimBotVisible then
            if seated and carVisible then
                visible = true
            elseif player then
                visible = TARGET.cachedSee(player, char)
            else
                visible = TARGET.canSeePoint(char, rawPt)
            end
            if not visible then return end
        end

        -- The old 100ms fixed lead threw every moving car shot past the roof.
        -- The shared solver uses RTT, jitter, ground speed, and yaw.
        local muzzle = TARGET.muzzlePos(rawPt) or camPos
        local lead = SA.computeLeadDelta(char, seatedCar, rawPt, muzzle, CFG.AimBotPredict)
        local point = rawPt + (lead or Vector3.zero)
        if (point - camPos).Magnitude < 0.5 then return end
        if maxDist > 0 and (point - camPos).Magnitude > maxDist then return end

        local sp, onScreen = cam:WorldToViewportPoint(point)
        if not onScreen or sp.Z <= 0 then return end
        local screen = Vector2.new(sp.X, sp.Y)
        local distPx = (screen - ref).Magnitude
        if distPx > limitFov then return end

        inCone = inCone + 1
        local score = distPx + math.clamp((point - camPos).Magnitude / 500, 0, 2)
        if isSticky and CFG.AimBotSticky then score = score * 0.45 end
        if not bestScore or score < bestScore then
            best, bestPart, bestChar, bestScore, bestScreen, bestRaw, bestVisible =
                point, part, char, score, screen, rawPt, visible
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char, hum = getChar(player)
            if char then evaluateModel(char, hum, player) end
        end
    end

    if CFG.AimBotNpcs then
        if os.clock() - SA.npcAt >= 0.25 then pcall(saTargets) end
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
    AIMBOT.visible = bestVisible
    AIMBOT.rawPart = bestPart
    AIMBOT.rawPoint = bestRaw
    return best, bestPart, bestChar, bestScreen, ref
end

local function aimbotClick(down, at)
    local vp = viewport()
    local x, y = vp.X * 0.5, vp.Y * 0.5
    if at then
        x = math.clamp(at.X, 0, vp.X)
        y = math.clamp(at.Y, 0, vp.Y)
    end
    local ok = pcall(function()
        game:GetService("VirtualInputManager"):SendMouseButtonEvent(x, y, 0, down, game, 0)
    end)
    if ok then return true end
    if down then
        if type(mouse1press) == "function" then pcall(mouse1press) return true end
    else
        if type(mouse1release) == "function" then pcall(mouse1release) return true end
    end
    return false
end

local function aimbotStopFire()
    if AIMBOT.firing then
        AIMBOT.firing = false
        aimbotClick(false)
    end
end

do
local function aimbotRelease()
    aimbotStopFire()
    AIMBOT.target, AIMBOT.part, AIMBOT.char = nil, nil, nil
    AIMBOT.point, AIMBOT.rawPart, AIMBOT.rawPoint, AIMBOT.visible = nil, nil, nil, nil
    AIMBOT.lockedChar = nil
    AIMBOT.remX, AIMBOT.remY = 0, 0
    AIMBOT.probeFrames = 0
    AIMBOT.prevLook = nil
end

local function aimbotAutoFire(screen, ref)
    if not CFG.AimBotAutoFire or not screen or not AIMBOT.char then
        aimbotStopFire()
        return
    end
    local cam = currentCamera()
    if not cam then aimbotStopFire(); return end
    local vp = cam.ViewportSize
    local fovPx = math.clamp(tonumber(CFG.AimBotFOV) or 350, 15, 600) * (vp.Y / 1080)
    local centre = ref or Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local want = ((screen - centre).Magnitude <= math.max(10, fovPx * 0.07)) and AIMBOT.visible ~= false
    if want and not AIMBOT.firing then
        AIMBOT.firing = true
        if not aimbotClick(true, screen) then AIMBOT.firing = false end
    elseif not want and AIMBOT.firing then
        AIMBOT.firing = false
        aimbotClick(false, screen)
    end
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
    AIMBOT.point = point
    if not point then aimbotStopFire(); DIAG.aim = (AIMBOT.inCone or 0) > 0 and 8 or 6; return end

    local cam = currentCamera(); if not cam then aimbotStopFire(); DIAG.aim = 5; return end
    local camPos = cam.CFrame.Position
    if (point - camPos).Magnitude < 0.5 then aimbotStopFire(); DIAG.aim = 7; return end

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
        aimbotAutoFire(screen, ref)
        DIAG.aim = 0
        DIAG.aimMode = "Camera"
        return
    end

    local vp = cam.ViewportSize
    local origin2D = ref or Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local dx, dy = screen.X - origin2D.X, screen.Y - origin2D.Y
    if math.abs(dx) < 0.35 and math.abs(dy) < 0.35 then
        AIMBOT.prevLook = nil
        aimbotAutoFire(screen, ref)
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
    aimbotAutoFire(screen, ref)
    DIAG.aim = 0
    DIAG.aimMode = "Mouse"
end

pcall(function()
    RunService:UnbindFromRenderStep("ZEX_AIMBOT_STEP")
    RunService:BindToRenderStep("ZEX_AIMBOT_STEP", Enum.RenderPriority.Camera.Value + 5, aimbotStep)
end)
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

do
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
end

-- fire() drops every shot while RRSprint is true, and Animate re-stamps that
-- attribute at the end of the frame. Clear it from a later render priority and
-- keep RRShotInput set so Animate keeps the sprint cooldown alive.
AIMBOT.autoSprintFix = function()
    local S = AIMBOT.auto
    if not S or not S.armed then return end
    local ch = LocalPlayer.Character
    if not ch then return end
    if CFG.AutoShootSprintSpoof == true and ch:GetAttribute("RRSprint") == true then
        -- Off by default: this only hides the sprint from the local client, the server still sees the run.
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
    if on then if FLY.start() then Library:Notify({Title = "Fly | RISKY", Description = "W A S D | Space up | Left Ctrl down | can raise RRACStrikes", Time = 6}); return true else Library:Notify({Title = "Fly | RISKY", Description = "No living character. Respawn first.", Time = 4}); return false end end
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

-- An Instance whose Destroy() ran on another thread throws on every property
-- read here ("lacking capability Plugin"). Treat a dead parent as absent.
local function liveInstance(inst)
    if not inst then return false end
    local ok, parent = pcall(function() return inst.Parent end)
    return ok and parent ~= nil
end

-- Rings live in their own ScreenGui so the ESP toggle can disable ZEX_ESP
-- without taking the FOV circle down with it.
local function overlayGui()
    if liveInstance(OVERLAY_GUI) then
        if not OVERLAY_GUI.Enabled then OVERLAY_GUI.Enabled = true end
        return OVERLAY_GUI
    end
    -- PlayerGui is reachable from RenderStepped callbacks without the Plugin
    -- capability. Parented to CoreGui/gethui, every frame after the first
    -- threw "cannot access 'Instance' (lacking capability Plugin)" when the
    -- render thread touched the marker it built itself.
    local parent = uiParent()
    -- Reuse the overlay from a previous execution instead of destroying it:
    -- the old render loop still holds its frames and dies on every frame if
    -- they vanish under it.
    local existing
    local okScan, children = pcall(function() return parent:GetChildren() end)
    if okScan then
        for _, sg in ipairs(children) do
            local isGui = false
            pcall(function() isGui = sg:IsA("ScreenGui") and sg.Name == "ZEX_OVERLAY" end)
            if isGui then existing = sg; break end
        end
    end
    if liveInstance(existing) then
        -- The previous execution's scrub can switch this gui off on the first frame, before this
        -- instance adopts it, and its FOV ring frames outlive it as ghost circles.
        pcall(function()
            for _, c in ipairs(existing:GetChildren()) do
                if c.Name == "fov" or c.Name == "aimfov" or c.Name == "ragefov" then c:Destroy() end
            end
            existing.Enabled = true
        end)
        OVERLAY_GUI = existing
        return existing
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
-- SILENT AIM TARGET MARKER + PREDICTION DOT & HITBOX OVERLAY
-- ============================================================
local TARGET_MARK = {
    root = nil,
    brackets = nil,
    diamond = nil,
    dot = nil,
    hbFrame = nil,
    hbStroke = nil,
    hbFill = nil,
    leadLine = nil,
    rawPip = nil,
    predHalo = nil,
    predHaloStroke = nil,
    predDot = nil,
    x = -1, y = -1, w = -1, h = -1,
    hx = -1, hy = -1,
    bracketsVis = nil,
    model = nil,
}

function TARGET_MARK.make()
    if liveInstance(TARGET_MARK.root) then return TARGET_MARK.root end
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

    -- Active Hitbox 2D projected bounding box (shows exact head/chest hitbox being targeted)
    local hbFrame = Instance.new("Frame")
    hbFrame.Name = "ActiveHitbox"
    hbFrame.BackgroundColor3 = CFG.PredHitboxColor or accent
    hbFrame.BackgroundTransparency = 0.86
    hbFrame.BorderSizePixel = 0
    hbFrame.Visible = false
    hbFrame.ZIndex = 4
    hbFrame.Parent = root
    local hbCorner = Instance.new("UICorner")
    hbCorner.CornerRadius = UDim.new(0, 3)
    hbCorner.Parent = hbFrame
    local hbStroke = Instance.new("UIStroke")
    hbStroke.Thickness = 1.4
    hbStroke.Color = CFG.PredHitboxColor or accent
    hbStroke.Transparency = 0.12
    hbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    hbStroke.Parent = hbFrame

    -- Connecting prediction lead vector line (from current hitbox center -> predicted server shot point)
    local leadLine = Instance.new("Frame")
    leadLine.Name = "PredLeadLine"
    leadLine.AnchorPoint = Vector2.new(0.5, 0.5)
    leadLine.BackgroundColor3 = CFG.PredDotColor or Color3.fromRGB(0, 255, 200)
    leadLine.BackgroundTransparency = 0.18
    leadLine.BorderSizePixel = 0
    leadLine.Visible = false
    leadLine.ZIndex = 5
    leadLine.Parent = root
    local llStroke = Instance.new("UIStroke")
    llStroke.Thickness = 1
    llStroke.Color = Color3.fromRGB(6, 10, 14)
    llStroke.Transparency = 0.35
    llStroke.Parent = leadLine

    -- Small anchor pip on raw hitbox center
    local rawPip = Instance.new("Frame")
    rawPip.Name = "RawHitboxPip"
    rawPip.AnchorPoint = Vector2.new(0.5, 0.5)
    rawPip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    rawPip.BorderSizePixel = 0
    rawPip.Size = UDim2.fromOffset(4, 4)
    rawPip.Visible = false
    rawPip.ZIndex = 6
    rawPip.Parent = root
    local rpCorner = Instance.new("UICorner")
    rpCorner.CornerRadius = UDim.new(1, 0)
    rpCorner.Parent = rawPip
    local rpStroke = Instance.new("UIStroke")
    rpStroke.Thickness = 1
    rpStroke.Color = Color3.new(0, 0, 0)
    rpStroke.Transparency = 0.25
    rpStroke.Parent = rawPip

    -- Predicted intercept outer halo ring
    local predHalo = Instance.new("Frame")
    predHalo.Name = "PredHalo"
    predHalo.AnchorPoint = Vector2.new(0.5, 0.5)
    predHalo.BackgroundTransparency = 1
    predHalo.BorderSizePixel = 0
    predHalo.Size = UDim2.fromOffset(16, 16)
    predHalo.Visible = false
    predHalo.ZIndex = 6
    predHalo.Parent = root
    local phCorner = Instance.new("UICorner")
    phCorner.CornerRadius = UDim.new(1, 0)
    phCorner.Parent = predHalo
    local predHaloStroke = Instance.new("UIStroke")
    predHaloStroke.Thickness = 1.2
    predHaloStroke.Color = CFG.PredDotColor or Color3.fromRGB(0, 255, 200)
    predHaloStroke.Transparency = 0.38
    predHaloStroke.Parent = predHalo

    -- Main Predicted Shot Dot ("Draw Dot")
    local predDot = Instance.new("Frame")
    predDot.Name = "PredDot"
    predDot.AnchorPoint = Vector2.new(0.5, 0.5)
    predDot.BackgroundColor3 = CFG.PredDotColor or Color3.fromRGB(0, 255, 200)
    predDot.BorderSizePixel = 0
    predDot.Size = UDim2.fromOffset(8, 8)
    predDot.Visible = false
    predDot.ZIndex = 7
    predDot.Parent = root
    local pdCorner = Instance.new("UICorner")
    pdCorner.CornerRadius = UDim.new(1, 0)
    pdCorner.Parent = predDot
    local pdStroke = Instance.new("UIStroke")
    pdStroke.Thickness = 1.5
    pdStroke.Color = Color3.fromRGB(8, 12, 16)
    pdStroke.Transparency = 0.1
    pdStroke.Parent = predDot

    TARGET_MARK.root = root
    TARGET_MARK.brackets = brackets
    TARGET_MARK.diamond = diamond
    TARGET_MARK.dot = dot
    TARGET_MARK.hbFrame = hbFrame
    TARGET_MARK.hbStroke = hbStroke
    TARGET_MARK.leadLine = leadLine
    TARGET_MARK.rawPip = rawPip
    TARGET_MARK.predHalo = predHalo
    TARGET_MARK.predHaloStroke = predHaloStroke
    TARGET_MARK.predDot = predDot
    return root
end

-- Target highlight: ONE persistent Highlight for the whole session. Setting Adornee from nil
-- costs ~50 ms in this client, switching straight from one character to another costs ~0.1 ms,
-- so the instance is never un-adorned: hidden = fully transparent and parked on my own
-- character. Colours are written only when the visibility state flips.
local TARGET_HL = { hl = nil, shown = false, vis = nil, visAt = 0, visModel = nil }
TARGET_HL.WHITE = Color3.fromRGB(255, 255, 255)
TARGET_HL.RED = Color3.fromRGB(255, 45, 45)

function TARGET_HL.ensure()
    local hl = TARGET_HL.hl
    if hl and liveInstance(hl) and hl.Parent then return hl end
    hl = Instance.new("Highlight")
    hl.Name = "ZEX_TargetHL"
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillTransparency = 1
    hl.OutlineTransparency = 1
    hl.FillColor = TARGET_HL.WHITE
    hl.OutlineColor = TARGET_HL.WHITE
    hl.Adornee = LocalPlayer.Character
    hl.Parent = Workspace
    TARGET_HL.hl = hl
    TARGET_HL.shown = false
    TARGET_HL.vis = nil
    return hl
end

function TARGET_HL.step(model)
    if CFG.TargetHL ~= true then model = nil end
    if not model then
        local hl = TARGET_HL.hl
        if hl and TARGET_HL.shown then
            TARGET_HL.shown = false
            hl.FillTransparency = 1
            hl.OutlineTransparency = 1
            local mine = LocalPlayer.Character
            if mine and hl.Adornee ~= mine then hl.Adornee = mine end
        end
        return
    end
    local hl = TARGET_HL.ensure()
    if hl.Adornee ~= model then
        hl.Adornee = model
        TARGET_HL.visAt = 0
    end
    local now = os.clock()
    if now - TARGET_HL.visAt >= 0.15 then
        TARGET_HL.visAt = now
        local ok, part = pcall(TARGET.seeAny, model)
        local vis = ok and part ~= nil
        if vis ~= TARGET_HL.vis then
            TARGET_HL.vis = vis
            local c = vis and TARGET_HL.WHITE or TARGET_HL.RED
            hl.FillColor = c
            hl.OutlineColor = c
        end
    end
    if not TARGET_HL.shown then
        TARGET_HL.shown = true
        hl.FillTransparency = 0.55
        hl.OutlineTransparency = 0
    end
end
pcall(TARGET_HL.ensure) -- pays the one-time adorn cost at load, not on the first target
GENV.__ZEX_TARGET_HL = TARGET_HL

local function targetMarkerStep()
    local rageOn = CFG.RageEnabled == true
    local rageOnly = rageOn and not (CFG.SilentEnabled or CFG.AutoShootEnabled or CFG.AimBotEnabled)
    local wantBrackets = false -- corner-bracket Target Marker removed; the Target Highlight replaces it
    local wantDot = (not rageOnly) and CFG.PredDotEnabled == true
    local wantHitbox = (not rageOnly) and CFG.PredHitboxBox == true
    local anyVisual = wantBrackets or wantDot or wantHitbox or CFG.TargetHL == true
    local enabled = anyVisual and (CFG.SilentEnabled or CFG.AutoShootEnabled or CFG.AimBotEnabled or rageOn)
        and not UserInputService:GetFocusedTextBox()

    local model, pickedPart, pickedOff, isAimbotLock = nil, nil, nil, false
    if enabled then
        if CFG.AimBotEnabled and AIMBOT.char and AIMBOT.char:IsDescendantOf(Workspace) then
            model = AIMBOT.char
            pickedPart = (AIMBOT.part and AIMBOT.part.Parent == model and AIMBOT.part) or saPart(model)
            isAimbotLock = true
        elseif rageOn then
            -- Reuse the target RAGE already picked this frame instead of running
            -- a second full scan. Auto Shoot keeps its target in autoRow; with
            -- the menu open the render loop keeps the last pick without scanning.
            local RAGE = TARGET.RAGE
            local r
            if TARGET.menuOpen() then
                r = RAGE.cache
            elseif CFG.RageAuto and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                r = RAGE.autoRow or RAGE.cache
            else
                r = RAGE.pick(false, true)
            end
            if r then
                model = r.model
                pickedPart = r.part
            end
        elseif CFG.AutoShootEnabled and not CFG.AutoShootUseFOV then
            local r = SA.auto or saPick(true)
            if r and r.t and r.t.model and r.t.model:IsDescendantOf(Workspace) then
                model = r.t.model
                pickedPart = r.part
                pickedOff = r.off
            elseif SA.target and SA.target:IsDescendantOf(Workspace) then
                model = SA.target
            end
        else
            if CFG.SilentEnabled or CFG.AutoShootEnabled then
                local r = saPick(false)
                if r and r.t and r.t.model then
                    model = r.t.model
                    pickedPart = r.part
                    pickedOff = r.off
                end
            end
            if not model and CFG.AutoShootEnabled and SA.target and SA.target:IsDescendantOf(Workspace) then
                model = SA.target
            end
        end
        if model and not model:IsDescendantOf(Workspace) then model = nil end
    end
    TARGET_HL.step(model)

    local root = TARGET_MARK.root
    local cam = currentCamera()
    if root and not liveInstance(root) then
        -- Overlay was destroyed by an older execution: forget the handle and
        -- let the next valid target rebuild it inside the shared overlay.
        TARGET_MARK.root = nil
        root = nil
    end
    if not model or not cam then
        if root then root.Visible = false end
        TARGET_MARK.model = nil
        return
    end
    local rig = SA.getRig(model)
    local head = rig.head or model:FindFirstChild("RRHitHead") or model:FindFirstChild("Head")
    local hrp = rig.hrp or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("UpperTorso")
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

    -- 1. Corner brackets + head diamond (Target Marker)
    if TARGET_MARK.bracketsVis ~= wantBrackets then
        TARGET_MARK.bracketsVis = wantBrackets
        local b = TARGET_MARK.brackets
        for i = 1, 4 do
            b[i].h.Visible = wantBrackets
            b[i].v.Visible = wantBrackets
            b[i].hBg.Visible = wantBrackets
            b[i].vBg.Visible = wantBrackets
        end
        TARGET_MARK.diamond.Visible = wantBrackets
    end

    if wantBrackets then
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
            b[1].h.Position = UDim2.fromOffset(x, y); b[1].h.Size = UDim2.fromOffset(bLen, t)
            b[1].v.Position = UDim2.fromOffset(x, y); b[1].v.Size = UDim2.fromOffset(t, bLen)
            b[1].hBg.Position = UDim2.fromOffset(x - 1, y - 1); b[1].hBg.Size = UDim2.fromOffset(bLen + 2, t + 2)
            b[1].vBg.Position = UDim2.fromOffset(x - 1, y - 1); b[1].vBg.Size = UDim2.fromOffset(t + 2, bLen + 2)

            b[2].h.Position = UDim2.fromOffset(x + width - bLen, y); b[2].h.Size = UDim2.fromOffset(bLen, t)
            b[2].v.Position = UDim2.fromOffset(x + width - t, y); b[2].v.Size = UDim2.fromOffset(t, bLen)
            b[2].hBg.Position = UDim2.fromOffset(x + width - bLen - 1, y - 1); b[2].hBg.Size = UDim2.fromOffset(bLen + 2, t + 2)
            b[2].vBg.Position = UDim2.fromOffset(x + width - t - 1, y - 1); b[2].vBg.Size = UDim2.fromOffset(t + 2, bLen + 2)

            b[3].h.Position = UDim2.fromOffset(x, y + height - t); b[3].h.Size = UDim2.fromOffset(bLen, t)
            b[3].v.Position = UDim2.fromOffset(x, y + height - bLen); b[3].v.Size = UDim2.fromOffset(t, bLen)
            b[3].hBg.Position = UDim2.fromOffset(x - 1, y + height - t - 1); b[3].hBg.Size = UDim2.fromOffset(bLen + 2, t + 2)
            b[3].vBg.Position = UDim2.fromOffset(x - 1, y + height - bLen - 1); b[3].vBg.Size = UDim2.fromOffset(t + 2, bLen + 2)

            b[4].h.Position = UDim2.fromOffset(x + width - bLen, y + height - t); b[4].h.Size = UDim2.fromOffset(bLen, t)
            b[4].v.Position = UDim2.fromOffset(x + width - t, y + height - bLen); b[4].v.Size = UDim2.fromOffset(t, bLen)
            b[4].hBg.Position = UDim2.fromOffset(x + width - bLen - 1, y + height - t - 1); b[4].hBg.Size = UDim2.fromOffset(bLen + 2, t + 2)
            b[4].vBg.Position = UDim2.fromOffset(x + width - t - 1, y + height - bLen - 1); b[4].vBg.Size = UDim2.fromOffset(t + 2, bLen + 2)
        end

        if TARGET_MARK.hx ~= hx or TARGET_MARK.hy ~= hy then
            TARGET_MARK.hx, TARGET_MARK.hy = hx, hy
            TARGET_MARK.diamond.Position = UDim2.fromOffset(hx, hy)
        end
    end

    -- Resolve exact targeted hitbox part (RRHitHead / Hitbox_Chest)
    local activePart = (pickedPart and pickedPart:IsA("BasePart") and pickedPart.Parent == model) and pickedPart or saPart(model, rig) or head

    -- 2. Active Hitbox projected 2D frame
    if wantHitbox and activePart then
        local pcf = activePart.CFrame
        local hsx, hsy, hsz = activePart.Size.X * 0.5, activePart.Size.Y * 0.5, activePart.Size.Z * 0.5
        local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
        local validCorners = 0
        for i = 1, 8 do
            local c = CORNERS[i]
            local wp = pcf:PointToWorldSpace(Vector3.new(hsx * c.X, hsy * c.Y, hsz * c.Z))
            local sp = cam:WorldToViewportPoint(wp)
            if sp.Z > 0.1 then
                validCorners = validCorners + 1
                if sp.X < minX then minX = sp.X end
                if sp.X > maxX then maxX = sp.X end
                if sp.Y < minY then minY = sp.Y end
                if sp.Y > maxY then maxY = sp.Y end
            end
        end
        if validCorners >= 4 then
            local hbx = math.floor(minX)
            local hby = math.floor(minY)
            local hbw = math.clamp(math.ceil(maxX - minX), 6, 320)
            local hbh = math.clamp(math.ceil(maxY - minY), 6, 320)
            local hbCol = CFG.PredHitboxColor or Color3.fromRGB(255, 75, 110)
            TARGET_MARK.hbFrame.Position = UDim2.fromOffset(hbx, hby)
            TARGET_MARK.hbFrame.Size = UDim2.fromOffset(hbw, hbh)
            setColor(TARGET_MARK.hbFrame, "BackgroundColor3", hbCol)
            setColor(TARGET_MARK.hbStroke, "Color", hbCol)
            setVisible(TARGET_MARK.hbFrame, true)
        else
            setVisible(TARGET_MARK.hbFrame, false)
        end
    else
        setVisible(TARGET_MARK.hbFrame, false)
    end

    -- 3. Live Prediction Dot ("Draw Dot") + Lead Vector Line
    if wantDot and activePart then
        local rawPt = activePart.CFrame:PointToWorldSpace(pickedOff or Vector3.zero)
        local leadDelta
        if isAimbotLock then
            local leadT = math.max(0, tonumber(CFG.AimBotPredict) or 0)
            local seatCar = TARGET.seatCar(model)
            local _, chassis = TARGET.getCarShape(seatCar)
            local vPart = chassis or hrp
            leadDelta = (vPart and vPart.AssemblyLinearVelocity or Vector3.zero) * leadT
        else
            local tCar = TARGET.seatCar(model)
            local shooterOrigin = TARGET.muzzlePos(rawPt) or cam.CFrame.Position
            local ld, isSeated = SA.computeLeadDelta(model, tCar, rawPt, shooterOrigin)
            if isSeated and tCar and shooterOrigin then
                local clearRaw = SA.resolveCarWindowPoint(model, tCar, activePart, rawPt, shooterOrigin, ld)
                if (clearRaw - rawPt).Magnitude > 0.01 then
                    rawPt = clearRaw
                    ld = SA.computeLeadDelta(model, tCar, rawPt, shooterOrigin)
                end
            end
            leadDelta = ld
        end
        local predPt = rawPt + (leadDelta or Vector3.zero)
        local psp = cam:WorldToViewportPoint(predPt)
        local rsp = cam:WorldToViewportPoint(rawPt)
        if psp.Z > 0.1 then
            local dotSz = math.clamp(tonumber(CFG.PredDotSize) or 8, 4, 20)
            local dotCol = CFG.PredDotColor or Color3.fromRGB(0, 255, 200)
            local px, py = psp.X, psp.Y
            TARGET_MARK.predDot.Position = UDim2.fromOffset(px, py)
            TARGET_MARK.predDot.Size = UDim2.fromOffset(dotSz, dotSz)
            setColor(TARGET_MARK.predDot, "BackgroundColor3", dotCol)
            setVisible(TARGET_MARK.predDot, true)

            local haloSz = dotSz + 8
            TARGET_MARK.predHalo.Position = UDim2.fromOffset(px, py)
            TARGET_MARK.predHalo.Size = UDim2.fromOffset(haloSz, haloSz)
            setColor(TARGET_MARK.predHaloStroke, "Color", dotCol)
            setVisible(TARGET_MARK.predHalo, true)

            if CFG.PredLeadLine and rsp.Z > 0.1 then
                local ddx, ddy = px - rsp.X, py - rsp.Y
                local sep = math.sqrt(ddx * ddx + ddy * ddy)
                if sep >= 3.5 then
                    placeLine(TARGET_MARK.leadLine, rsp.X, rsp.Y, px, py, 1.6)
                    setColor(TARGET_MARK.leadLine, "BackgroundColor3", dotCol)
                    setVisible(TARGET_MARK.leadLine, true)
                    TARGET_MARK.rawPip.Position = UDim2.fromOffset(rsp.X, rsp.Y)
                    setVisible(TARGET_MARK.rawPip, true)
                else
                    setVisible(TARGET_MARK.leadLine, false)
                    setVisible(TARGET_MARK.rawPip, false)
                end
            else
                setVisible(TARGET_MARK.leadLine, false)
                setVisible(TARGET_MARK.rawPip, false)
            end
        else
            setVisible(TARGET_MARK.predDot, false)
            setVisible(TARGET_MARK.predHalo, false)
            setVisible(TARGET_MARK.leadLine, false)
            setVisible(TARGET_MARK.rawPip, false)
        end
    else
        setVisible(TARGET_MARK.predDot, false)
        setVisible(TARGET_MARK.predHalo, false)
        setVisible(TARGET_MARK.leadLine, false)
        setVisible(TARGET_MARK.rawPip, false)
    end

    if TARGET_MARK.model ~= model then TARGET_MARK.model = model end
    root.Visible = true
end
GENV.__ZEX_TARGET_MARKER = targetMarkerStep
GENV.__ZEX_TARGET_MARK = TARGET_MARK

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
    local og = OVERLAY_GUI
    if og and liveInstance(og) and not og.Enabled then og.Enabled = true end
    if not liveInstance(FOV_CIRCLE) then FOV_CIRCLE = buildRing("fov") end
    -- Terdsak FOV is a raw pixel radius from the viewport centre.
    local silentRadius = math.min(tonumber(CFG.SilentFOV) or 150, vp.X * 0.5)
    local silentOn = CFG.FovEnabled and CFG.SilentEnabled and CFG.SilentCircle and silentRadius >= 30
    placeRing(FOV_CIRCLE, silentRadius, silentOn)
    if silentOn and FOV_STYLE.fov then fovStyle(FOV_STYLE.fov, silentRadius * 2, spin) end
    if not liveInstance(AIM_CIRCLE) then AIM_CIRCLE = buildRing("aimfov") end
    local aimRadius = math.min(math.clamp(tonumber(CFG.AimBotFOV) or 350, 15, 600) * (vp.Y / 1080), vp.X)
    local aimOn = CFG.FovEnabled and CFG.AimBotEnabled and CFG.AimBotCircle
    placeRing(AIM_CIRCLE, aimRadius, aimOn)
    if aimOn and FOV_STYLE.aimfov then fovStyle(FOV_STYLE.aimfov, aimRadius * 2, spin) end
    if not (FOV_STYLE.ragefov and liveInstance(FOV_STYLE.ragefov.root)) then buildRing("ragefov") end
    local rageRadius = math.clamp(tonumber(CFG.RageFOV) or 230, 30, 600) * (vp.Y / 1080)
    local rageOn = CFG.RageEnabled and CFG.RageCircle and rageRadius >= 30
    placeRing(FOV_STYLE.ragefov.root, rageRadius, rageOn)
    if rageOn then fovStyle(FOV_STYLE.ragefov, rageRadius * 2, spin) end
end

-- ============================================================
-- RAGE SILENT AIM (legacy shoot packet - standalone port)
-- ============================================================
-- Hold RMB -> computeShot + castPellet + Combat:FireServer("shoot", origin,
-- hitPos, hitInstance, false). This is the packet SilentAimStandalone uses and
-- the server accepts the reported hitbox, so a seated occupant can be hit
-- through the car bodywork without breaking the glass first. The camera and the
-- character never move; the server consumes ammo because it receives a real
-- shoot packet. Standing targets are aimed at their current hitbox with no RTT
-- lead; seated targets get velocity * ping.
local RAGE = {
    cache = nil, cacheAt = -1,
    nextShot = 0, nextReload = 0,
    glassTries = setmetatable({}, { __mode = "k" }),
    blindAt = setmetatable({}, { __mode = "k" }),
    stats = { sent = 0, body = 0, glass = 0, miss = 0, veh = 0, wall = 0, alt = 0, noTarget = 0, err = 0, blind = 0, blocked = 0, carShift = 0, last = "", target = "" },
}
TARGET.RAGE = RAGE
RAGE.folder = ReplicatedStorage:FindFirstChild("RobRushWeapons")
RAGE.combat = RAGE.folder and RAGE.folder:FindFirstChild("Combat")
RAGE.compute = GunFeel and (GunFeel.__ZEX_ORIG_COMPUTE or GunFeel.computeShot) or nil
RAGE.cast = ORIGINAL_CAST or (GunFeel and GunFeel.castPellet) or nil

-- Server hit feedback. Combat sends ("hit", victim, weapon, position, kind,
-- shooter, damage, headshot, killed, confirmed). kind == "car" means the shot
-- stopped on the bodywork; head/body confirm the occupant was reached.
do
local RAGE_HITS = GENV.__ZEX_RAGE_HITS
if type(RAGE_HITS) ~= "table" then
    RAGE_HITS = { hits = 0, head = 0, body = 0, car = 0, kills = 0, last = "" }
    GENV.__ZEX_RAGE_HITS = RAGE_HITS
end
RAGE.hits = RAGE_HITS
if not GENV.__ZEX_RAGE_HIT_HOOK and RAGE.combat and RAGE.combat.OnClientEvent then
    GENV.__ZEX_RAGE_HIT_HOOK = RAGE.combat.OnClientEvent:Connect(function(tag, _, _, _, kind, shooter, _, isHead, killed)
        if tag ~= "hit" or shooter ~= LocalPlayer then return end
        RAGE_HITS.at = os.clock()
        if kind == "car" then
            RAGE_HITS.car = RAGE_HITS.car + 1
            RAGE_HITS.last = "car"
        elseif kind == "head" or isHead == true then
            RAGE_HITS.head = RAGE_HITS.head + 1
            RAGE_HITS.hits = RAGE_HITS.hits + 1
            RAGE_HITS.last = "head"
        elseif kind == "body" then
            RAGE_HITS.body = RAGE_HITS.body + 1
            RAGE_HITS.hits = RAGE_HITS.hits + 1
            RAGE_HITS.last = "body"
        end
        if killed == true then RAGE_HITS.kills = RAGE_HITS.kills + 1 end
    end)
end
end


-- Server shot echo. Every accepted shoot packet comes back as ("shot",
-- shooterName, ...). A packet the server rejects (origin outside its sphere or
-- embedded in geometry) leaves no echo. track the last echo so fire() can
-- rotate away from a rejected vantage instead of retrying it forever.
do
local RAGE_ECHO = GENV.__ZEX_RAGE_ECHO
if type(RAGE_ECHO) ~= "table" then
    RAGE_ECHO = { at = 0 }
    GENV.__ZEX_RAGE_ECHO = RAGE_ECHO
end
RAGE_ECHO.at = 0
RAGE.echo = RAGE_ECHO
if not GENV.__ZEX_RAGE_ECHO_HOOK and RAGE.combat and RAGE.combat.OnClientEvent then
    GENV.__ZEX_RAGE_ECHO_HOOK = RAGE.combat.OnClientEvent:Connect(function(tag, shooter)
        -- The shooter may arrive as the Player, its Name / DisplayName or its UserId.
        local mine = shooter == LocalPlayer
            or (type(shooter) == "string" and (shooter == LocalPlayer.Name or shooter == LocalPlayer.DisplayName))
            or (type(shooter) == "number" and shooter == LocalPlayer.UserId)
        if tag == "shot" and mine then
            RAGE_ECHO.at = os.clock()
        end
    end)
end
end


function RAGE.brokenGlass(inst)
    if typeof(inst) ~= "Instance" then return false end
    if not inst.Parent then return true end
    local ok, v = pcall(function() return inst:GetAttribute("RRBroken") end)
    if ok and v == true then return true end
    return inst.Transparency >= 0.95
end

-- Typed parts from the config. Head maps to RRHitHead, the same part the
-- standalone reports; the fallback is used when the primary is missing.
function RAGE.partFor(model)
    if not model then return nil end
    local rig = SA.getRig(model)
    local part = rig and rig.head
    if part and part:IsA("BasePart") and part.Name == "RRHitHead" then return part end
    -- The rig cache can be built before the hitbox replicates. Look for the
    -- exact part before falling back to the visual Head, which the server does
    -- not treat as a head hitbox.
    local rr = model:FindFirstChild("RRHitHead")
    if rr and rr:IsA("BasePart") then return rr end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = d.Name
            if n == "RRHitHead" or (string.find(n, "Hitbox", 1, true) and string.find(n, "Head", 1, true)) then
                return d
            end
        end
    end
    return nil
end

-- Target scan for the head hitbox, same shape as the AIM-tab silent aim:
-- project the rig and accept the model when any of its hitboxes lands inside the
-- circle. That is what makes an occupant a target - the car moves the head
-- across the screen, so a single head projection is not enough. The shoot point
-- is always RRHitHead.
--
-- Lock and switching: the candidate list is rebuilt every pick and ranked by
-- distance to the crosshair (cursor while RMB is held). The held target stays
-- locked only while it is inside 1.25x the circle and no other target beats it
-- by the switch margin; moving the crosshair onto another person switches on
-- the next pick instead of waiting for the lock to expire.
-- idle = nobody is shooting (RMB up, Auto Shoot off): the pick only feeds the Target Highlight, so it
-- runs at a slow rate and never pays for a Shoot Through Walls search. Doing the full pick every frame
-- was what made the game stutter as soon as a player entered the FOV circle, visible or not.
function RAGE.pick(forceFresh, idle)
    if UserInputService:GetFocusedTextBox() then return nil end
    local cam = currentCamera()
    if not cam then return nil end
    local now = os.clock()
    if not forceFresh and RAGE.cache and now - RAGE.cacheAt < (idle and 0.15 or 0.035) then return RAGE.cache end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local vp = cam.ViewportSize
    -- Rank by the cursor while the trigger is down; the rest of the time the
    -- marker and the scan use the screen centre, because a parked cursor in a
    -- corner would otherwise reject every target.
    local cx, cy = vp.X * 0.5, vp.Y * 0.5
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local mouse = UserInputService:GetMouseLocation()
        if mouse.X > 1 and mouse.Y > 1 then cx, cy = mouse.X, mouse.Y end
    end
    local fovPx = math.clamp(tonumber(CFG.RageFOV) or 230, 30, 600) * (vp.Y / 1080)
    local maxDist = math.clamp(tonumber(CFG.RageMaxDist) or 400, 10, 1000)

    -- Prefer Up is a bias, not a filter: a downed target carries a fraction of
    -- the FOV as penalty instead of outranking a standing target that sits
    -- dead on the crosshair.
    local downPenalty = CFG.RagePreferUp and (fovPx * 0.35) or 0
    local function scoreFor(d, key)
        return d + ((key == 1) and downPenalty or 0)
    end

    local rows = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and not whitelisted(plr) and not TARGET.partyMate(plr) then
            local model, hum = getChar(plr)
            -- Same skip list as Auto Shoot: a target fire() just failed on waits a moment.
            local skipUntil = model and RAGE.autoSkip[model]
            if skipUntil and skipUntil > now then model = nil end
            local rig = model and SA.getRig(model)
            local head = RAGE.partFor(model)
            if head and hum and hum.Health > 0 then
                local anchor = rig.hrp or head
                local dist = (anchor.Position - hrp.Position).Magnitude
                if dist <= maxDist then
                    local d = SA.screenDist(cam, cx, cy, rig, head, dist, fovPx)
                    if d and d <= fovPx then
                        local car = TARGET.seatCar(model)
                        local seated = (hum.SeatPart ~= nil) or (car ~= nil)
                        local key = (CFG.RagePreferUp and TARGET.downed(model)) and 1 or 0
                        rows[#rows + 1] = {
                            plr = plr, model = model, hum = hum, rig = rig,
                            part = head, rawPt = head.Position, d = d, dist = dist,
                            seated = seated, seatCar = car, key = key,
                            score = scoreFor(d, key),
                        }
                    end
                end
            end
        end
    end

    -- Fill the kinematics window for the candidates that are actually on screen,
    -- exactly like the AIM-tab scan does: sampleKinematics needs a few frames of
    -- history before computeLeadDelta can blend velocity and position steps.
    for i = 1, #rows do
        local r = rows[i]
        local _, chassis = TARGET.getCarShape(r.seatCar)
        local kinPart = chassis or r.rig.hrp or r.part
        if kinPart then SA.sampleKinematics(r.seatCar or r.model, kinPart) end
    end

    -- Closest to the crosshair wins; the Prefer Up penalty only demotes downed
    -- targets. Ties go to the nearer body so two overlapping rigs still resolve.
    table.sort(rows, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        return a.dist < b.dist
    end)

    -- At most 2 uncached planner searches per pick; the rest are tried by the next picks.
    local planBudget = idle and false or { left = 2 }
    local function rowUsable(r)
        if not CFG.RageVisible then return true end
        -- Shoot Through Walls: a target hidden behind cover is still usable when
        -- a clear reported origin exists inside the 12.5-stud budget.
        return RAGE.usable(r, cam, planBudget)
    end

    local best
    for i = 1, #rows do
        local r = rows[i]
        if rowUsable(r) then
            r.aimPt = r.rawPt
            best = r
            break
        end
    end

    -- Sticky lock: the held target is re-validated every pick (alive, same head
    -- hitbox, inside 1.25x the circle) and stays locked until another target is
    -- clearly closer to the crosshair. The challenger must win by a margin, so
    -- a burst on a moving car never flip-flops between two rows, while sliding
    -- the crosshair onto another person switches on the very next pick.
    local heldRow
    local held = RAGE.lock
    local heldSkip = held and held.model and RAGE.autoSkip[held.model]
    if held and held.model and held.model.Parent and held.model ~= (best and best.model)
        and not (heldSkip and heldSkip > now) then
        local head = RAGE.partFor(held.model)
        local hum = held.model:FindFirstChildOfClass("Humanoid")
        if head and hum and hum.Health > 0 then
            local rawPt = head.Position
            local rig = SA.getRig(held.model)
            local dist = (rawPt - hrp.Position).Magnitude
            local d = SA.screenDist(cam, cx, cy, rig, head, dist, fovPx)
            if d and d <= fovPx * 1.25 then
                local car = TARGET.seatCar(held.model)
                local key = (CFG.RagePreferUp and TARGET.downed(held.model)) and 1 or 0
                local row = {
                    plr = held.plr, model = held.model, hum = hum, rig = rig,
                    part = head, rawPt = rawPt, d = d, dist = dist,
                    seated = (hum.SeatPart ~= nil) or (car ~= nil), seatCar = car,
                    key = key, score = scoreFor(d, key), locked = true,
                }
                if rowUsable(row) then heldRow = row end
            end
        end
    end

    local chosen = best
    if heldRow then
        if not best then
            chosen = heldRow
        else
            local margin = math.max(10, fovPx * 0.08)
            if heldRow.d > fovPx or best.score <= heldRow.score - margin then
                chosen = best
            else
                chosen = heldRow
            end
        end
    end

    if chosen == heldRow and heldRow then
        -- Keep the kinematics window fresh while the lock outlives the strict
        -- FOV scan (1.25x band): computeLeadDelta needs recent samples, not the
        -- velocity captured once at lock time.
        local _, chassis = TARGET.getCarShape(heldRow.seatCar)
        local kinPart = chassis or (heldRow.rig and (heldRow.rig.hrp or heldRow.part))
        if kinPart and kinPart:IsA("BasePart") then
            SA.sampleKinematics(heldRow.seatCar or heldRow.model, kinPart)
        end
    end

    RAGE.cache = chosen
    RAGE.cacheAt = now
    RAGE.lock = chosen
    return chosen
end

function RAGE.cameraClear(model, point, fromPos)
    local cam = currentCamera()
    if not cam or typeof(point) ~= "Vector3" then return false end
    local from = (typeof(fromPos) == "Vector3") and fromPos or cam.CFrame.Position
    local filter = {}
    local char = LocalPlayer.Character
    if char then filter[#filter + 1] = char end
    if model then filter[#filter + 1] = model end
    if RAGE.folder then filter[#filter + 1] = RAGE.folder end
    local params = TARGET.params
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = filter
    local hit = workspace:Raycast(from, point - from, params)
    if not hit then return true end
    return hit.Instance == model or hit.Instance:IsDescendantOf(model)
end

do
local RAGE_RAY = RaycastParams.new()

-- Only large solid geometry counts as a wall. Parking meters, poles, signs and
-- other street furniture are skipped: the legacy packet reports the hitbox and
-- the server accepts it, exactly like the working standalone. A building wall
-- still blocks the shot.
function RAGE.solidWall(inst)
    if typeof(inst) ~= "Instance" or not inst:IsA("BasePart") then return true end
    local s = inst.Size
    return math.max(s.X, s.Y, s.Z) >= 6
end

-- External geometry only. Target car and occupant are excluded; glass is
-- shootable. Returns the distance from origin to the first solid wall, or
-- nil when the segment is clear (or degenerate).
-- Assigning FilterDescendantsInstances copies the whole list and this runs several times per shot
-- plus once per candidate in the planner, so the filter is only rebuilt when its members change.
local wfKey = {}
function RAGE.wallFilter(target)
    local char = LocalPlayer.Character
    local myCar = char and TARGET.seatCar(char)
    local tm = target and target.model or nil
    local tc = target and target.seatCar or nil
    if wfKey.folder == RAGE.folder and wfKey.char == char and wfKey.car == myCar and wfKey.tm == tm and wfKey.tc == tc then
        return
    end
    wfKey.folder, wfKey.char, wfKey.car, wfKey.tm, wfKey.tc = RAGE.folder, char, myCar, tm, tc
    local filter = {}
    if RAGE.folder then filter[#filter + 1] = RAGE.folder end
    if char then filter[#filter + 1] = char end
    if myCar then filter[#filter + 1] = myCar end
    if tm then filter[#filter + 1] = tm end
    if tc then filter[#filter + 1] = tc end
    RAGE_RAY.FilterType = Enum.RaycastFilterType.Exclude
    RAGE_RAY.FilterDescendantsInstances = filter
    RAGE_RAY.IgnoreWater = true
end

function RAGE.wallDistance(origin, point, target)
    if typeof(origin) ~= "Vector3" or typeof(point) ~= "Vector3" then return nil end
    local delta = point - origin
    local total = delta.Magnitude
    if total < 0.5 then return nil end
    RAGE.wallFilter(target)
    local dir = delta / total
    local traveled = 0
    -- Glass panes and phased tops are skipped; everything else stops the
    -- server's replay ray. Small props and furniture used to be skipped here
    -- (max size < 6), which reported a "clear" line through a cupboard or
    -- column: the server accepted the packet, clamped hitPos to the prop and
    -- dealt zero damage. If any solid geometry is in the way, it is cover.
    for _ = 1, 12 do
        local hit = workspace:Raycast(origin + dir * traveled, dir * (total - traveled), RAGE_RAY)
        if not hit then return nil end
        if TARGET.phased(hit.Instance) or TARGET.glass(hit.Instance) then
            traveled = traveled + hit.Distance + 0.06
            if traveled >= total - 0.15 then return nil end
        else
            return traveled + hit.Distance
        end
    end
    return nil
end

function RAGE.wallBlocked(origin, point, target)
    if typeof(origin) ~= "Vector3" or typeof(point) ~= "Vector3" then return true end
    if (point - origin).Magnitude < 0.5 then return false end
    return RAGE.wallDistance(origin, point, target) ~= nil
end

-- Server-eye line check. Casts from a candidate origin to the reported point
-- with only the shooter excluded (the target is IN the ray) and returns the
-- target hitbox the ray reaches first, or nil when building geometry, furniture,
-- a prop, a car body or a non-hitbox accessory stops it. This is the same test
-- the server's replay performs, so a plan that passes it has a line that lands
-- on a real hitbox instead of clamping to cover.
RAGE_LINE_RAY = RAGE_LINE_RAY or RaycastParams.new()
local lfKey = {}
function RAGE.lineFilter(target)
    local char = LocalPlayer.Character
    local myCar = char and TARGET.seatCar(char)
    if lfKey.folder == RAGE.folder and lfKey.char == char and lfKey.car == myCar then return end
    lfKey.folder, lfKey.char, lfKey.car = RAGE.folder, char, myCar
    local filter = {}
    if char then filter[#filter + 1] = char end
    if RAGE.folder then filter[#filter + 1] = RAGE.folder end
    if myCar then filter[#filter + 1] = myCar end
    RAGE_LINE_RAY.FilterType = Enum.RaycastFilterType.Exclude
    RAGE_LINE_RAY.FilterDescendantsInstances = filter
    RAGE_LINE_RAY.IgnoreWater = true
end

function RAGE.isHitbox(inst)
    if typeof(inst) ~= "Instance" then return false end
    local n = inst.Name
    return n == "RRHitHead" or string.sub(n, 1, 7) == "Hitbox_"
end

function RAGE.lineHitbox(origin, point, target)
    if typeof(origin) ~= "Vector3" or typeof(point) ~= "Vector3" then return nil end
    if not (target and target.model) then return nil end
    local delta = point - origin
    local total = delta.Magnitude
    if total < 0.05 then return nil end
    local dir = delta / total
    RAGE.lineFilter(target)
    local traveled = 0
    -- Up to 8 passes: glass panes, phased tops and the target's own visual
    -- hats/hair/accessories (non-hitbox descendants) do not stop a bullet.
    -- Anything else -- wall, furniture, prop, another player -- stops it.
    for _ = 1, 8 do
        local hit = workspace:Raycast(origin + dir * traveled, dir * (total - traveled), RAGE_LINE_RAY)
        if not hit then return nil end
        local inst = hit.Instance
        if inst and inst:IsDescendantOf(target.model) then
            if RAGE.isHitbox(inst) then return inst, hit end
            traveled = traveled + hit.Distance + 0.03
            if traveled >= total - 0.05 then return nil end
        elseif inst and (TARGET.phased(inst) or TARGET.glass(inst)) then
            traveled = traveled + hit.Distance + 0.05
            if traveled >= total - 0.05 then return nil end
        else
            return nil
        end
    end
    return nil
end

-- Visible Only. The head point alone is too strict: a doorway, window frame or fence grazes the
-- single centre ray and a person standing in plain view reads as "behind a wall". The target counts
-- as visible when the camera ray or the solid-wall check clears the head point, or when any hitbox
-- (head edges, chest, belly, legs) has a clear line from the muzzle, the camera or the head. The
-- multi-point sweep is cached per target so it stays cheap.
RAGE.visCache = RAGE.visCache or setmetatable({}, { __mode = "k" })
-- A "not visible" verdict costs the most (camera ray, wall walk and the multi-point sweep), and it is
-- repeated for every walled-off player, so it is held longer the further the player is. Close players
-- stay at 0.05 s so someone stepping out of cover is still picked up at once.
function RAGE.visTtl(entry, row)
    if entry.visible then return 0.06 end
    local d = row.dist or 0
    if d < 60 then return 0.03 end
    if d < 150 then return 0.12 end
    if d < 300 then return 0.3 end
    return 0.5
end
-- Cached verdict or nil; lets a scan cap how many fresh visibility checks it pays for.
function RAGE.visPeek(row)
    local entry = RAGE.visCache[row.model]
    if entry and os.clock() - entry.at < RAGE.visTtl(entry, row) then return entry.visible end
    return nil
end
RAGE.VIS_BUDGET = 6
function RAGE.visible(row, cam)
    local now = os.clock()
    local entry = RAGE.visCache[row.model]
    if entry and now - entry.at < RAGE.visTtl(entry, row) then return entry.visible end
    -- Overhead View raises the camera for the player's eyes; the shot itself is computed from the
    -- game's own camera and the barrel, so visibility is judged from there. A raised camera "saw" players
    -- the barrel could not reach, and the picked target then never got a shot.
    local camPos = (ESP_Z.camBaseCF and ESP_Z.camBaseCF.Position) or cam.CFrame.Position
    local visible = RAGE.cameraClear(row.model, row.rawPt, camPos)
        or not RAGE.wallBlocked(camPos, row.rawPt, row)
    if not visible then
        if (row.dist or 0) < 120 then
            local ok, part = pcall(TARGET.seeAny, row.model)
            visible = ok and part ~= nil
        end
    end
    -- The camera ray, the wall walk and the edge samples above are optimistic: they said "visible" for a
    -- player standing behind a second wall. A shot leaves from the barrel, so the verdict is confirmed with
    -- the real muzzle line: it must reach one of the target's hitboxes without a solid wall in between.
    if visible then
        local okm, muzzle = pcall(TARGET.muzzlePos, row.rawPt)
        if okm and typeof(muzzle) == "Vector3" then
            local reach = RAGE.lineHitbox(muzzle, row.rawPt, row) ~= nil
            if not reach then
                for i = 1, #TARGET.SEE_PARTS do
                    local bp = row.model:FindFirstChild(TARGET.SEE_PARTS[i])
                    if bp and bp:IsA("BasePart") and RAGE.lineHitbox(muzzle, bp.Position, row) ~= nil then
                        reach = true
                        break
                    end
                end
            end
            visible = reach
        end
    end
    RAGE.visCache[row.model] = { visible = visible, at = now }
    return visible
end

-- One test for "can this row be shot right now", used by both the RAGE pick (RMB) and the Auto Shoot
-- pick: a clear camera/barrel line, or a Shoot Through Walls plan inside the origin budget.
function RAGE.usable(row, cam, budget)
    if RAGE.visible(row, cam) then return true end
    if CFG.RageThroughWalls ~= true or budget == false then return false end
    if budget then
        local fe = RAGE.feasibleCache[row.model]
        local cached = fe ~= nil and os.clock() - fe.at < (fe.ttl or 0.15)
        if not cached then
            if budget.left <= 0 then return false end
            budget.left = budget.left - 1
        end
    end
    return RAGE.shotFeasible(row, row.part, row.rawPt)
end

-- Auto shoot target: enemy players by role (AutoShootRoles, empty = by my role), alive, not downed,
-- visible, inside RageAutoDist. Tiers, best first: on foot with a weapon, in a vehicle with a weapon,
-- on foot unarmed, in a vehicle unarmed. Nearest to me wins inside a tier.
RAGE.autoRow, RAGE.autoAt = nil, 0
RAGE.AUTO_RESCAN = 0.03
-- A target fire() could not shoot (wall on the barrel line, out of range) is skipped for a
-- moment so the next candidate gets the shots instead of the auto shoot stalling on one row.
RAGE.autoSkip = RAGE.autoSkip or setmetatable({}, { __mode = "k" })
RAGE.AUTO_SKIP_SECS = 0.1
-- Planner searches (shotFeasible) allowed per scan; the rest wait for the next 0.05 s scan.
RAGE.AUTO_HEAVY_MAX = 3
-- Per-target shot history. sentAt: last packet that went out. failN: consecutive attempts that could not
-- shoot (backoff, so a walled-off target is not retried every 150 ms). wallStreak: through-wall packets
-- sent since the last server hit.
RAGE.sentAt = RAGE.sentAt or setmetatable({}, { __mode = "k" })
RAGE.failN = RAGE.failN or setmetatable({}, { __mode = "k" })
RAGE.wallStreak = RAGE.wallStreak or setmetatable({}, { __mode = "k" })
RAGE.NODMG_SHOTS = 6
function RAGE.autoSkipTarget(row, secs)
    if row and row.model then
        local m, now = row.model, os.clock()
        secs = secs or RAGE.AUTO_SKIP_SECS
        if secs < 1 then
            if now - (RAGE.sentAt[m] or -9) < 1.0 then
                -- This target was being hit a moment ago: a one-frame failure (he shifted, the plan
                -- missed by a hair) must not pause the burst. Retry almost at once with fresh plans.
                secs = 0.03
                RAGE.feasibleCache[m] = nil
                RAGE.wallFailAt[m] = nil
                RAGE.visCache[m] = nil
            else
                local n = (RAGE.failN[m] or 0) + 1
                RAGE.failN[m] = n
                secs = secs * math.min(2 ^ (n - 1), 6)
            end
        end
        RAGE.autoSkip[m] = now + secs
    end
    -- Why and how far, for the debug line: close-range failures show up as e.g. "autowall@4".
    RAGE.stats.skipInfo = tostring(RAGE.stats.last) .. "@" .. tostring(math.floor((row and row.dist) or -1))
    RAGE.stats.skips = (RAGE.stats.skips or 0) + 1
    RAGE.autoAt = 0
    RAGE.cache = nil
end
RAGE.AUTO_RESCAN_HELD = 0.07
-- Nothing usable last scan (everyone far, behind walls, out of range): scanning again 30 ms later only
-- repeats the same raycasts for every player in the server, which is what made crowded lobbies lag.
RAGE.AUTO_RESCAN_EMPTY = 0.03
RAGE.AUTO_RESCAN_FAR = 0.08 -- nobody within AUTO_NEAR studs: nothing to react to yet
RAGE.AUTO_NEAR = 160
function RAGE.pickAuto()
    local now = os.clock()
    -- While a target is held and still valid, a full player scan every 30 ms is wasted work on every
    -- frame of the burst; re-evaluate the pick a little slower. Losing the target (skip, death, cover)
    -- zeroes autoAt and rescans at once.
    if now - RAGE.autoAt < (RAGE.autoRow and RAGE.AUTO_RESCAN_HELD or (RAGE.autoEmpty and (RAGE.autoNear and RAGE.AUTO_RESCAN_EMPTY or RAGE.AUTO_RESCAN_FAR) or RAGE.AUTO_RESCAN)) then
        local r = RAGE.autoRow
        local skipUntil = r and RAGE.autoSkip[r.model]
        if r and r.model.Parent and r.hum.Health > 0
            and not (skipUntil and skipUntil > now)
            and (CFG.RageAutoDowned or not TARGET.downed(r.model)) then
            return r
        end
    end
    RAGE.autoAt = now
    RAGE.autoRow = nil
    local cam = currentCamera()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not cam or not hrp then return nil end
    local maxDist = math.clamp(tonumber(CFG.RageAutoDist) or 250, 10, 1000)
    -- Optional: restrict to the RAGE FOV circle, same pixel radius and screen centre as the ring
    local useFov = CFG.RageAutoFov == true
    local vp = cam.ViewportSize
    local fcx, fcy = vp.X * 0.5, vp.Y * 0.5
    local fovPx = math.clamp(tonumber(CFG.RageFOV) or 230, 30, 600) * (vp.Y / 1080)
    -- why: how many alive players each filter threw out in this scan (RAGE.autoWhy, for debugging)
    local why = { seen = 0, party = 0, role = 0, dist = 0, fov = 0, vis = 0, wall = 0, skip = 0 }
    RAGE.autoWhy = why
    local roles = CFG.RageAutoRoles
    local function roleWanted(role)
        if type(roles) ~= "table" then return true end
        for i = 1, #roles do if roles[i] == role then return true end end
        return false
    end
    -- Pass 1: cheap filters only, no raycasts. Pass 2 walks the candidates best-first and stops
    -- at the first usable one, so a crowded server no longer pays a visibility sweep per player.
    local cands = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and not whitelisted(plr) then
            local model, hum = getChar(plr)
            local head = model and RAGE.partFor(model)
            local downed = model ~= nil and TARGET.downed(model) == true
            if head and hum and hum.Health > 0 and (CFG.RageAutoDowned or not downed) then
                local role = plr:GetAttribute("RRRole")
                local ally = TARGET.partyMate(plr)
                why.seen = why.seen + 1
                if ally then why.party = why.party + 1 elseif not roleWanted(role) then why.role = why.role + 1 end
                if not ally and roleWanted(role) then
                    local rig = SA.getRig(model)
                    local anchor = (rig and rig.hrp) or head
                    local dist = (anchor.Position - hrp.Position).Magnitude
                    local inFov = true
                    if useFov and dist <= maxDist then
                        local fd = rig and SA.screenDist(cam, fcx, fcy, rig, head, dist, fovPx)
                        inFov = fd ~= nil and fd <= fovPx
                    end
                    local skipUntil = RAGE.autoSkip[model]
                    if dist > maxDist then why.dist = why.dist + 1
                    elseif not inFov then why.fov = why.fov + 1
                    elseif skipUntil and skipUntil > now then why.skip = why.skip + 1
                    else
                        local car = TARGET.seatCar(model)
                        local seated = (hum.SeatPart ~= nil) or (car ~= nil)
                        local wid = model:GetAttribute("Weapon")
                        local armed = type(wid) == "string" and wid ~= "" and wid ~= "Fists"
                        local key = ((armed and 0 or 2) + (seated and 1 or 0)) * 100000 + dist
                        if downed then key = key + 400000 end -- standing targets always outrank downed ones
                        cands[#cands + 1] = {
                            plr = plr, model = model, hum = hum, rig = rig,
                            part = head, rawPt = head.Position, d = 0, dist = dist,
                            seated = seated, seatCar = car, key = 0, score = key,
                        }
                    end
                end
            end
        end
    end
    table.sort(cands, function(a, b) return a.score < b.score end)
    local canPlan = CFG.RageThroughWalls == true
    local heavy = 0
    local planReach = 0
    if canPlan then
        local pc = LocalPlayer.Character
        local pwid = pc and pc:GetAttribute("Weapon")
        local pwc = pwid and WeaponConfig and WeaponConfig[pwid]
        planReach = (pwc and tonumber(pwc.range) or 0) + RAGE.WALL_LIMIT + 4
    end
    local best
    -- Pass A: plain view only, nearest tier first. A far player in the open must not wait behind
    -- walled-off players that would otherwise use up the planner budget of the scan.
    local fresh = 0
    for i = 1, #cands do
        local row = cands[i]
        local v = RAGE.visPeek(row)
        if v == nil then
            -- Cap on uncached checks per scan; the rest are picked up by the next scans (about 30 ms apart).
            if fresh < RAGE.VIS_BUDGET then
                fresh = fresh + 1
                v = RAGE.visible(row, cam)
            end
        end
        if v then
            best = row
            break
        elseif v == false and not canPlan then
            why.vis = why.vis + 1
        end
    end
    -- Pass B: nobody in plain view, so look for a Shoot Through Walls plan.
    for i = 1, (canPlan and not best) and #cands or 0 do
        local row = cands[i]
        if canPlan and planReach > 0 and row.dist > planReach then
            -- out of weapon range even with the full origin shift: no plan can exist
            why.wall = why.wall + 1
        elseif canPlan then
            local fe = RAGE.feasibleCache[row.model]
            local cached = fe ~= nil and now - fe.at < (fe.ttl or 0.15)
            if not cached then
                heavy = heavy + 1
                if heavy > RAGE.AUTO_HEAVY_MAX then break end
            end
            if RAGE.shotFeasible(row, row.part, row.rawPt) then best = row break else why.wall = why.wall + 1 end
        else
            why.vis = why.vis + 1
        end
    end
    if best then
        local _, chassis = TARGET.getCarShape(best.seatCar)
        local kinPart = chassis or (best.rig and (best.rig.hrp or best.part))
        if kinPart then SA.sampleKinematics(best.seatCar or best.model, kinPart) end
    end
    RAGE.autoRow = best
    RAGE.autoEmpty = (best == nil)
    RAGE.autoNear = false
    for i = 1, #cands do
        if cands[i].dist <= RAGE.AUTO_NEAR then RAGE.autoNear = true break end
    end
    return best
end

-- Players that flip, roll or sink into the floor leave RRHitHead where a shot cannot reach it.
-- When the head is buried or the body is far from upright, report the nearest hitbox that is
-- still above the floor instead. RAGE only.
RAGE.RESOLVE_PARTS = { "RRHitHead", "Hitbox_Chest", "Hitbox_Belly", "Hitbox_Legs" }
function RAGE.resolvePart(model, head)
    if CFG.RageResolver == false or not model or not head then return head, false end
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root then return head, false end
    RAGE.wallFilter({ model = model, seatCar = TARGET.seatCar(model) })
    local floorHit = workspace:Raycast(root.Position, Vector3.new(0, -16, 0), RAGE_RAY)
    local floorY = floorHit and floorHit.Position.Y or nil
    local buried = floorY ~= nil and head.Position.Y < floorY + 0.15
    local rolled = root.CFrame.UpVector.Y < 0.35
    if not buried and not rolled then return head, false end
    local cam = currentCamera()
    if not cam then return head, false end
    local camPos = cam.CFrame.Position
    local best, bestD
    for i = 1, #RAGE.RESOLVE_PARTS do
        local p = model:FindFirstChild(RAGE.RESOLVE_PARTS[i])
        if p and p:IsA("BasePart") and (floorY == nil or p.Position.Y > floorY + 0.15) then
            local d = (p.Position - camPos).Magnitude
            if not bestD or d < bestD then best, bestD = p, d end
        end
    end
    if not best or best == head then return head, false end
    RAGE.stats.resolved = (RAGE.stats.resolved or 0) + 1
    return best, true
end

RAGE.overlap = RAGE.overlap or OverlapParams.new()
RAGE.wallFailAt = RAGE.wallFailAt or setmetatable({}, { __mode = "k" })

-- Hard ceiling on the reported-origin shift. Measured live: the server
-- accepts origins up to 12.95 studs from the real position and drops 13.00+
-- with no shot echo and no ammo cost.
RAGE.WALL_LIMIT = 12.5
-- The 13-stud check runs against the server's copy of the shooter, which lags
-- the client by roughly the RTT. A 12.5-stud shift while sprinting can therefore
-- pass on the next physics tick and get dropped with no damage (the "shoots but
-- nothing happens" shots). Shrink the usable budget by speed * ping plus a
-- fixed guard so the reported origin stays inside the server sphere in motion.
function RAGE.shiftLimit(radius)
    local limit = math.clamp(tonumber(radius) or RAGE.WALL_LIMIT, 0, RAGE.WALL_LIMIT)
    if limit < 1 then return limit end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local speed = 0
    if hrp then
        local v = hrp.AssemblyLinearVelocity or Vector3.zero
        speed = v.Magnitude
    end
    local ping = 0.08
    if SA and type(SA.pingSeconds) == "function" then
        local ok, p = pcall(SA.pingSeconds)
        if ok and type(p) == "number" then ping = math.clamp(p, 0, 0.48) end
    end
    local margin = 0.45 + speed * (ping + 0.05)
    return math.max(limit - margin, 0)
end
local WALL_PROBE_DIRS = {
    Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0),
    Vector3.new(0, 1, 0), Vector3.new(0, -1, 0),
    Vector3.new(0, 0, 1), Vector3.new(0, 0, -1),
}

-- True when a candidate origin sits inside or within ~0.4 studs of any solid
-- geometry. Spherecast against the real shape first (concave wall meshes can
-- span a huge bounding box over an empty room interior), then six short probe
-- rays: a shape cast that starts inside a part can ignore its own initial
-- overlap, the probe rays catch it. Small props count here too: the server
-- rejects an origin embedded in a column, cupboard or street furniture.
function RAGE.originBlocked(point, target)
    if typeof(point) ~= "Vector3" then return true end
    RAGE.wallFilter(target)
    local function blocks(inst)
        return inst ~= nil and not TARGET.phased(inst) and not TARGET.glass(inst)
    end
    local okSphere, sphereHit = pcall(workspace.Spherecast, workspace, point, 0.35, Vector3.new(0, 0.01, 0), RAGE_RAY)
    if okSphere and blocks(sphereHit and sphereHit.Instance) then return true end
    for i = 1, #WALL_PROBE_DIRS do
        local hit = workspace:Raycast(point, WALL_PROBE_DIRS[i] * 0.45, RAGE_RAY)
        if hit and blocks(hit.Instance) then return true end
    end
    return false
end

function RAGE.wallDirs()
    if RAGE.wallDirsCache then return RAGE.wallDirsCache end
    local dirs = {}
    local n, golden = 32, math.pi * (3 - math.sqrt(5))
    for i = 0, n - 1 do
        local y = 1 - (i + 0.5) * 2 / n
        local r = math.sqrt(math.max(0, 1 - y * y))
        local a = golden * i
        dirs[i + 1] = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
    end
    RAGE.wallDirsCache = dirs
    return dirs
end

-- Finds a reported origin within `radius` studs of the shooter's real
-- HumanoidRootPart whose ray lands on the requested hitbox with nothing in
-- between. The server measures the shift from the shooter root (not from the
-- tripod muzzle) and drops anything past ~12.95 studs, so the budget is
-- centred on the root. Candidates that pass the origin probe are confirmed
-- with the same workspace ray the server replays: first world hit must be the
-- target hitbox itself.
-- Order: the real muzzle, eye/head/camera peeks, forward-and-up peeks over low
-- cover, then a 32-point Fibonacci sphere at ascending radii around the root.
-- `part` may be nil for legacy callers (any target hitbox accepted).
function RAGE.findWallOrigin(target, point, origin, range, radius, part)
    if typeof(point) ~= "Vector3" or typeof(origin) ~= "Vector3" then return nil end
    local dist = (point - origin).Magnitude
    if dist < 1.0 then return nil end
    local dir = (point - origin) / dist
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local base = (hrp and hrp.Position) or origin
    local maxRange = tonumber(range) or 0
    if maxRange > 0 then maxRange = maxRange - 0.5 end
    local limit = math.clamp(tonumber(radius) or RAGE.WALL_LIMIT, 0, RAGE.WALL_LIMIT)
    if limit < 1 then return nil end
    local seated = target and target.seated == true
    local reject = target and target.model and RAGE.rejectAt and RAGE.rejectAt[target.model]
    local rejectOrigin = (reject and os.clock() - reject.t < 0.8) and reject.origin or nil
    local budget = 160

    local function acceptable(q)
        if (q - base).Magnitude > limit + 0.001 then return false end
        if maxRange > 0 and (point - q).Magnitude > maxRange then return false end
        if rejectOrigin and (q - rejectOrigin).Magnitude < 0.5 then return false end
        if seated then
            if RAGE.originBlocked(q, target) then return false end
            return not RAGE.wallBlocked(q, point, target)
        end
        -- One ray first: if the line does not land on the requested hitbox the
        -- candidate is dead without paying for the 7-probe origin test.
        local hp = RAGE.lineHitbox(q, point, target)
        if hp == nil or (part ~= nil and hp ~= part) then return false end
        return not RAGE.originBlocked(q, target)
    end

    local tried = {}
    local function try(q)
        if budget <= 0 then return false end
        if q.Y < base.Y - 3.0 or q.Y > base.Y + 6.5 then return false end
        local key = math.floor(q.X * 8 + 0.5) .. ":" .. math.floor(q.Y * 8 + 0.5) .. ":" .. math.floor(q.Z * 8 + 0.5)
        if tried[key] then return false end
        tried[key] = true
        budget = budget - 1
        return acceptable(q)
    end

    -- The last vantage that worked for this target, and small steps around it, come first: a target
    -- that moves a little keeps a nearby clear line, and the server already accepted that area.
    local pc = target and target.model and RAGE.planCache[target.model]
    if pc and typeof(pc.origin) == "Vector3" and os.clock() - pc.at < 1.5 then
        local o = pc.origin
        local steps = { 0, 0.35, 0.8, 1.5 }
        for si = 1, #steps do
            for di = 1, (steps[si] == 0 and 1 or #WALL_PROBE_DIRS) do
                local q = steps[si] == 0 and o or (o + WALL_PROBE_DIRS[di] * steps[si])
                if try(q) then return q end
            end
        end
    end

    -- Real muzzle and eye-level peeks first: smallest change, most natural.
    local head = char and (char:FindFirstChild("RRHitHead") or char:FindFirstChild("Head"))
    local cam = currentCamera()
    local fixed = {
        origin,
        head and head.Position or nil,
        base + Vector3.new(0, 1.5, 0),
        base + Vector3.new(0, 3.0, 0),
        cam and cam.CFrame.Position or nil,
    }
    for i = 1, #fixed do
        local q = fixed[i]
        if typeof(q) == "Vector3" and try(q) then return q end
    end

    -- Forward/up peeks over low cover and around corners along the shot line.
    local flat = Vector3.new(dir.X, 0, dir.Z)
    if flat.Magnitude > 0.05 then flat = flat.Unit else flat = Vector3.zero end
    local forward = { 1.5, 3, 4.5, 6, 8, 10, 12 }
    local lifts = { 0, 1.5, 3.0, -1.5 }
    for li = 1, #lifts do
        local lift = Vector3.new(0, lifts[li], 0)
        for fi = 1, #forward do
            local q = base + flat * forward[fi] + lift
            if try(q) then return q end
        end
    end

    -- Fibonacci sphere around the shooter root: shift sideways, up or down.
    local dirs = RAGE.wallDirs()
    local radii = { 1.5, 2.5, 3.5, 5, 6.5, 8, 9.5, 11, 12.5 }
    for rIdx = 1, #radii do
        local d = radii[rIdx]
        if d <= limit then
            for i = 1, #dirs do
                if budget <= 0 then return nil end
                local q = base + dirs[i] * d
                if q.Y >= base.Y - 3.0 and q.Y <= base.Y + 6.5 then
                    if try(q) then return q end
                end
            end
        end
    end
    return nil
end
end

-- Hitboxes worth reporting through cover, head first. RRHitHead is the only
-- guaranteed headshot; chest/belly/legs are fallbacks when the head is the
-- only part buried in cover and the body is reachable from a clear origin.
RAGE.SHOT_PARTS = { "RRHitHead", "Hitbox_Chest", "Hitbox_Belly", "Hitbox_Legs" }

-- Through-wall shot planner. Given the reported origin (GunFeel tripod muzzle)
-- and the point the packet wants to report, returns:
--   origin, point, part, shifted
-- or nil when no line inside the 12.5-stud budget reaches any target hitbox.
-- The caller must skip the shot on nil: the server clamps wall-blocked hitPos
-- to the wall face, so sending anyway only burns ammo.
RAGE.planCache = RAGE.planCache or setmetatable({}, { __mode = "k" })
RAGE.rejectAt = RAGE.rejectAt or setmetatable({}, { __mode = "k" })
RAGE.noEcho = RAGE.noEcho or setmetatable({}, { __mode = "k" })
-- After a failed origin search the target is not searched again for this long; cheap checks still run.
RAGE.PLAN_RETRY = 0.06

function RAGE.wallShotPlan(target, part, point, origin, range, radius, lead, seated)
    if not (target and target.model) or typeof(point) ~= "Vector3" or typeof(origin) ~= "Vector3" then return nil end
    local rng = tonumber(range) or 0
    local limit = RAGE.shiftLimit(radius)
    if limit < 1 then return nil end
    local l = (typeof(lead) == "Vector3") and lead or Vector3.zero
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local base = (hrp and hrp.Position) or origin
    local now = os.clock()

    local function inRange(q, pt)
        return rng <= 0 or (pt - q).Magnitude <= rng - 0.5
    end

    -- Standing line is confirmed against the real geometry and must end on the
    -- requested hitbox. Seated lines pass through the target car and are
    -- resolved separately by CarHit replay, so they keep the solid-wall test.
    local function directClear(q, hb, pt)
        if seated then return not RAGE.wallBlocked(q, pt, target) end
        return RAGE.lineHitbox(q, pt, target) == hb
    end

    local function remember(q, hb)
        RAGE.planCache[target.model] = { origin = q, part = hb or part, hrp = base, at = now }
    end

    -- Reuse the last working vantage while it still sits inside the budget,
    -- is out of geometry and its ray still lands on the hitbox. This turns a
    -- 256-candidate search per shot into one ray: the fix for slow auto fire.
    local cached = RAGE.planCache[target.model]
    if cached and now - cached.at < 0.5 then
        local cq = cached.origin
        if (cq - base).Magnitude <= limit + 0.05
            and inRange(cq, point)
            and not RAGE.originBlocked(cq, target)
            and directClear(cq, part, point) then
            cached.at = now
            cached.hrp = base
            cached.part = part
            return { origin = cq, point = point, part = part, shifted = true, cached = true }
        end
    end

    -- Current hit point from the real origin (costs one raycast).
    if inRange(origin, point) and directClear(origin, part, point) then
        return { origin = origin, point = point, part = part, shifted = false }
    end

    -- Unshifted body hitbox first: a visible target whose head line is grazed
    -- by cover or his own limbs is shot from the real muzzle instead of
    -- paying a 160-candidate shifted-origin search (and a server origin check).
    if not seated then
        for i = 1, #RAGE.SHOT_PARTS do
            local hb = target.model:FindFirstChild(RAGE.SHOT_PARTS[i])
            if hb and hb:IsA("BasePart") and hb ~= part then
                local hbPoint = hb.Position + RAGE.leadFor(target, hb, origin)
                if inRange(origin, hbPoint) and directClear(origin, hb, hbPoint) then
                    return { origin = origin, point = hbPoint, part = hb, shifted = false }
                end
            end
        end
    end

    -- A search just failed for this target: skip the 160-candidate sweeps (head and body) for a moment.
    local failedAt = RAGE.wallFailAt[target.model]
    if failedAt and now - failedAt.t < RAGE.PLAN_RETRY then return nil end

    -- Head / current part: search the origin budget around the real root.
    local found = inRange(origin, point) and RAGE.findWallOrigin(target, point, origin, rng, limit, part) or nil
    if found then
        remember(found, part)
        return { origin = found, point = point, part = part, shifted = true }
    end
    if seated then return nil end -- seated occupants go through the CarHit replay path

    -- Body fallbacks: clear from the real origin first, then shifted.
    for i = 1, #RAGE.SHOT_PARTS do
        local name = RAGE.SHOT_PARTS[i]
        local hb = target.model:FindFirstChild(name)
        if hb and hb:IsA("BasePart") and hb ~= part then
            local hbLead = RAGE.leadFor(target, hb, origin)
            local hbPoint = hb.Position + hbLead
            if inRange(origin, hbPoint) then
                if directClear(origin, hb, hbPoint) then
                    return { origin = origin, point = hbPoint, part = hb, shifted = false }
                end
                local hbFound = RAGE.findWallOrigin(target, hbPoint, origin, rng, limit, hb)
                if hbFound then
                    remember(hbFound, hb)
                    return { origin = hbFound, point = hbPoint, part = hb, shifted = true }
                end
            end
        end
    end
    return nil
end

-- Auto Shoot preflight: with Shoot Through Walls on, only keep a candidate
-- when a clear reported origin exists inside the budget. The plan is cached
-- per target and reused by the next shot (wallShotPlan's planCache), so a
-- hidden muzzle no longer re-ran the full search on every scan and shot.
RAGE.feasibleCache = RAGE.feasibleCache or setmetatable({}, { __mode = "k" })
RAGE.FEASIBLE_BAD_TTL = 0.15
function RAGE.shotFeasible(row, part, point)
    if CFG.RageThroughWalls ~= true then return true end
    if not (row and row.model and part) then return false end
    local char = LocalPlayer.Character
    local wid = char and char:GetAttribute("Weapon")
    local wc = wid and WeaponConfig and WeaponConfig[wid]
    if not (wc and wc.kind == "gun") then return false end
    local now = os.clock()
    local entry = RAGE.feasibleCache[row.model]
    -- A workable plan is re-checked often (target may step behind cover); an
    -- impossible line is held longer so an unreachable target does not pay a
    -- full 160-candidate search several times per second.
    if entry and now - entry.at < (entry.ttl or 0.15) then return entry.ok end
    local pt = typeof(point) == "Vector3" and point or part.Position
    local origin = TARGET.muzzlePos(pt)
    local ok = false
    if typeof(origin) == "Vector3" then
        local lead = RAGE.leadFor(row, part, origin)
        if lead.Magnitude > 0.01 then pt = part.Position + lead end
        local radius = math.clamp(tonumber(CFG.RageWallRange) or RAGE.WALL_LIMIT, 0, RAGE.WALL_LIMIT)
        ok = RAGE.wallShotPlan(row, part, pt, origin, tonumber(wc.range) or 0, radius, lead, row.seated == true) ~= nil
    end
    -- An impossible line is held longer the further the player is (a far target behind walls does not
    -- become reachable in 150 ms); a workable plan is re-checked often.
    local ttl = 0.15
    if not ok then
        local d = row.dist or 0
        ttl = d < 40 and RAGE.FEASIBLE_BAD_TTL or (d < 100 and 0.3 or 0.6)
    end
    RAGE.feasibleCache[row.model] = { ok = ok, at = now, ttl = ttl }
    return ok
end

-- Where the server's CarHit replay lands for a reported origin: returns the
-- person hit when the car-relative ray reaches the seated occupant before the
-- bodywork, or nil when bodywork blocks it ("body"/"through"/miss).
function RAGE.carPersonAt(car, origin, point, range)
    if not car or typeof(origin) ~= "Vector3" or typeof(point) ~= "Vector3" then return nil end
    local rng = tonumber(range) or 0
    if rng <= 0 or (point - origin).Magnitude < 0.1 then return nil end
    local shape, chassis = TARGET.getCarShape(car)
    if not shape or not chassis then return nil end
    local carHit = carHitModule()
    if not (carHit and type(carHit.cast) == "function") then return nil end
    local cf = chassis.CFrame
    local ok, kind, _, person = pcall(carHit.cast, car, shape, cf,
        cf:PointToObjectSpace(origin),
        cf:VectorToObjectSpace((point - origin).Unit),
        rng, LocalPlayer.Character)
    if ok and kind == "person" and person and typeof(person.Instance) == "Instance" then
        return person
    end
    return nil
end

-- Tall/large-car aim: the CarHit hulls of a Van or Titan swallow the ray from
-- the real muzzle before it reaches the occupant. Search small origin shifts
-- (same 12.5-stud server budget) for the nearest one whose car-relative ray
-- resolves as "person".
function RAGE.findCarOrigin(target, car, point, origin, range, radius)
    if not car or typeof(point) ~= "Vector3" or typeof(origin) ~= "Vector3" then return nil end
    local limit = RAGE.shiftLimit(radius)
    if limit < 1 then return nil end
    local probeTarget = target or { seatCar = car }
    local dirs = RAGE.wallDirs()
    local radii = { 3, 5, 7, 9, 11, RAGE.WALL_LIMIT }
    local minY = origin.Y - 5
    local budget = 96
    for rIdx = 1, #radii do
        local d = radii[rIdx]
        if d <= limit then
            for i = 1, #dirs do
                if budget <= 0 then return nil end
                local q = origin + dirs[i] * d
                if q.Y >= minY then
                    budget = budget - 1
                    if not RAGE.originBlocked(q, probeTarget)
                        and not RAGE.wallBlocked(q, point, probeTarget) then
                        local person = RAGE.carPersonAt(car, q, point, range)
                        if person and (not (target and target.model)
                            or person.Instance:IsDescendantOf(target.model)) then
                            return q, person
                        end
                    end
                end
            end
        end
    end
    return nil
end

-- Builds the fourth argument of the shoot packet the way the native
-- CombatClient does. From the decompiled source:
--
--   Combat:FireServer("shoot", origin, hitPos, hitInst, carData)
--   carData = { carModel, chassisCF:PointToObjectSpace(origin),
--                          chassisCF:VectorToObjectSpace(dir) }
--
-- The server replays CarHit.cast with those three values, which is the only
-- path that resolves a seated occupant. Passing a boolean made the server read
-- `true` where it expects the table and skip the car resolution entirely.
function RAGE.carDataFor(car, origin, dir)
    if not car or typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then
        return nil
    end
    if dir.Magnitude < 1e-4 then return nil end
    local shape, chassis = TARGET.getCarShape(car)
    if not chassis or not chassis:IsA("BasePart") or not shape then return nil end
    local cf = chassis.CFrame
    return {
        car,
        cf:PointToObjectSpace(origin),
        cf:VectorToObjectSpace(dir.Unit),
    }, shape, cf
end

-- Legacy client-reported hit packet: the same call SilentAimStandalone uses.
-- The server accepts hitPos/hitInstance from the client, so a seated occupant
-- can be reported through the car bodywork instead of the door panel.
function RAGE.sendShot(origin, hitPos, hitPart, carData)
    if typeof(origin) ~= "Vector3" or typeof(hitPos) ~= "Vector3" then return false end
    if typeof(hitPart) ~= "Instance" then return false end
    if not RAGE.combat then return false end
    local ok = pcall(function()
        RAGE.combat:FireServer("shoot", origin, hitPos, hitPart, (type(carData) == "table" and carData or false))
    end)
    return ok
end

-- Vehicle and on-foot prediction from the AIM-tab silent aim solver.
-- SA.sampleKinematics blends the replicated physics velocity with position steps
-- over a 24ms/105ms window and measures remote jitter; SA.computeLeadDelta then
-- integrates the circular arc for a turning car, the longitudinal acceleration and
-- the server->client replicator buffer. Standing players used to get zero lead,
-- so a runner at 16 studs/s and 100ms ping was reported ~1.6 studs behind its
-- server-side hitbox and the shot did nothing. On-foot lead is capped tight
-- because the head hitbox is small; seated keeps the 40-stud vehicle cap.
function RAGE.leadFor(target, part, shooterOrigin)
    if not (target and part) then return Vector3.zero end
    local seated = target.seated == true
    if seated then
        if not CFG.RageVehicleLead then return Vector3.zero end
    elseif CFG.RagePredict == false then
        return Vector3.zero
    end
    local delta
    if seated then
        delta = SA.computeLeadDelta(target.model, target.seatCar, part.Position, shooterOrigin)
    else
        -- 0 forces auto lead; the AIM tab's manual SilentPredict override must not leak into RAGE
        delta = SA.computeLeadDelta(target.model, target.seatCar, part.Position, shooterOrigin, 0)
    end
    if typeof(delta) ~= "Vector3" then return Vector3.zero end
    if seated then
        local mult = tonumber(CFG.RageLead) or 1
        if mult ~= 1 then delta = delta * mult end
        if delta.Magnitude > 40 then delta = delta.Unit * 40 end
    else
        if delta.Magnitude > 6 then delta = delta.Unit * 6 end
    end
    return delta
end

function RAGE.predict(target, part, shooterOrigin)
    if not (target and part) then return nil end
    return part.Position + RAGE.leadFor(target, part, shooterOrigin)
end

-- Walks the head hitbox from the top down and returns the first point whose
-- barrel ray lands on RRHitHead before any body hitbox. A ray from a barrel
-- ~4 studs below the eyes can enter Hitbox_Chest first depending on the vehicle
-- window line and the avatar's head size; this is what turns a torso hit into a
-- headshot. Returns nil when no point qualifies.
function RAGE.chooseHeadPoint(target, car, part, gunPos, lead, shot, seated)
    if not (target and target.model and part and typeof(gunPos) == "Vector3") then return nil end
    if not shot then return nil end
    local l = (typeof(lead) == "Vector3") and lead or Vector3.zero
    local virtualOrigin = gunPos - l
    local sz = part.Size
    local pcf = part.CFrame
    local targetRef = { model = target.model, seatCar = car }
    -- Top-down walk. The crown is the last point a chest or a car door can
    -- occlude, so it is tried first; the lateral points cover avatars whose head
    -- is offset from the seat centre. Fractions of the hitbox size.
    local candidates = {
        Vector3.new(0, 0.49, 0),
        Vector3.new(0, 0.44, 0),
        Vector3.new(0.20, 0.40, 0),
        Vector3.new(-0.20, 0.40, 0),
        Vector3.new(0, 0.32, 0),
        Vector3.new(0, 0.20, 0),
        Vector3.new(0, 0, 0),
    }
    for i = 1, #SA.offSeated do candidates[#candidates + 1] = SA.offSeated[i] end

    -- Some vehicles have no CarHit shape. carPerson returns nil for them, which
    -- is "cannot verify", not "blocked". Treating it as blocked is what stopped
    -- the shots on those cars.
    local noShape = false
    if seated and car then
        local _, _, ns = TARGET.getCarShape(car)
        noShape = (ns == true)
    end

    local function pathPass(cand, strict)
        local d = cand - virtualOrigin
        if d.Magnitude < 0.5 then return false end
        if seated and car and not noShape then
            local person, _, kind = TARGET.carPerson(nil, virtualOrigin, d, target.model, car)
            if kind == "person" then
                if person == nil then return false end
                if strict and person.Instance ~= part then return false end
            elseif kind == "through" or kind == nil or kind == "miss" or kind == "none" then
                -- ray misses the car volume, or the resolver could not build a
                -- shape for this vehicle: the model cast below decides.
            else
                -- roof, pillar, door or bodywork between barrel and point.
                return false
            end
        end
        return not RAGE.wallBlocked(virtualOrigin, cand, targetRef)
    end

    -- Pass 1: the barrel ray enters RRHitHead first. This is the only point that
    -- is a guaranteed head hit.
    for i = 1, #candidates do
        local u = candidates[i]
        local cand = pcf:PointToWorldSpace(Vector3.new(u.X * sz.X, u.Y * sz.Y, u.Z * sz.Z))
        if pathPass(cand, true) then
            shot.origin = virtualOrigin
            shot.start = 0
            local okc, hit = pcall(RAGE.cast, shot, (cand - virtualOrigin).Unit)
            if okc and hit and hit.Instance == part then
                return cand
            end
        end
    end

    -- Pass 2: a head point clear of building walls. CarHit returns "body" for a
    -- crown point on most vehicles (the roof, pillar or window frame belongs to
    -- the same volume), so it is not used to veto this fallback. The packet still
    -- reports RRHitHead, and skipping the shot was worse than a torso resolution.
    for i = 1, #candidates do
        local u = candidates[i]
        local cand = pcf:PointToWorldSpace(Vector3.new(u.X * sz.X, u.Y * sz.Y, u.Z * sz.Z))
        local d = cand - virtualOrigin
        if d.Magnitude >= 0.5 and not RAGE.wallBlocked(virtualOrigin, cand, targetRef) then
            return cand
        end
    end
    return nil
end

function RAGE.vehicleLead(target, part)
    local delta = RAGE.leadFor(target, part, nil)
    return delta
end

function RAGE.rtt()
    return (SA and type(SA.pingSeconds) == "function" and SA.pingSeconds()) or 0.08
end

-- The server validates the shot against the shooter's facing. Rotate the root
-- Y-only toward the reported point, send the packet, restore the exact CFrame
-- inside the same call. Nothing is held between shots: rotating the root while
-- the player is seated turned the vehicle with it.
-- `fromOrigin` is the reported shot origin: when through-walls shifted it away
-- from the real root, the facing has to match the ray from that origin to the
-- hit point, not the ray from the root.
function RAGE.faceTarget(point, skip, fromOrigin)
    if skip then return false end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or typeof(point) ~= "Vector3" then return false end
    local base = (typeof(fromOrigin) == "Vector3") and fromOrigin or hrp.Position
    local flat = Vector3.new(point.X - base.X, 0, point.Z - base.Z)
    if flat.Magnitude < 0.01 then return false end
    local oldCF = hrp.CFrame
    local ok = pcall(function()
        hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flat.Unit, Vector3.yAxis)
    end)
    if not ok then return false end
    -- The rotation has to still be in place when the shoot packet leaves, so the
    -- restore is handed back instead of run here. Putting it back before
    -- sendShot() sent every shot from the old facing, which is invisible on a
    -- stationary target and fatal on a moving one.
    return function()
        pcall(function()
            hrp.CFrame = oldCF
        end)
    end
end

function RAGE.faceRelease() end

-- Same remote the game fires from its aim loop: (target model, view direction,
-- view origin). Sent from the muzzle with the exact direction to the reported
-- hit point, immediately before the shoot packet, so the server reads this aim
-- instead of the last center-screen sample. This is the "we are aiming at that
-- head" spoof the old script used.
function RAGE.spoofAim(model, origin, point)
    if not RAGE.combat then return end
    if typeof(origin) ~= "Vector3" or typeof(point) ~= "Vector3" then return end
    local delta = point - origin
    if delta.Magnitude < 0.01 then return end
    pcall(function()
        RAGE.combat:FireServer("aim", model, delta.Unit, origin)
    end)
end

-- Mirrors the game's aimstate remote on RMB transitions. The client usually
-- sends the same value on its own; a duplicate boolean set is harmless and it
-- covers the case where RMB is not bound to the game's aim in this loadout.
function RAGE.setAimState(on)
    if (RAGE.aimState or false) == on then return end
    RAGE.aimState = on
    local char = LocalPlayer.Character
    local crouch = char and char:GetAttribute("RRCrouch") == true
    pcall(function()
        RAGE.combat:FireServer("aimstate", on, crouch)
    end)
end

function RAGE.fire(forced)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not char or not hum or hum.Health <= 0 or not hrp then return end
    -- Shooting from a seat is allowed: the game computes the same ground base
    -- from the seated root. The only thing that must not happen is faceTarget,
    -- because a seated root is welded to the vehicle.
    local shooterSeated = hum.SeatPart ~= nil
    if LocalPlayer:GetAttribute("RRGearBusy") then return end

    local wid = char:GetAttribute("Weapon")
    local cfg = wid and WeaponConfig and WeaponConfig[wid]
    if not cfg or cfg.kind ~= "gun" or not cfg.rr then return end
    if not RAGE.compute or not RAGE.cast or not RAGE.combat then return end

    local now = os.clock()
    if RAGE.pending then
        if (RAGE.echo and RAGE.echo.at or 0) >= RAGE.pending.at then
            RAGE.noEcho[RAGE.pending.model] = nil
            RAGE.pending = nil
        elseif now - RAGE.pending.at > math.max(0.35, RAGE.rtt() * 2 + 0.2) then
            local p = RAGE.pending
            RAGE.pending = nil
            -- One missing echo is not proof: the server also drops packets sent faster than the gun's
            -- cooldown, with the same silence. Blacklisting the only working vantage on that single
            -- miss is what left the shooter in a wall pocket firing once or twice and then nothing.
            local misses = (RAGE.noEcho[p.model] or 0) + 1
            RAGE.noEcho[p.model] = misses
            if misses >= 2 then
                RAGE.noEcho[p.model] = nil
                RAGE.rejectAt[p.model] = { t = now, origin = p.origin }
                RAGE.planCache[p.model] = nil
                RAGE.feasibleCache[p.model] = nil
                RAGE.stats.rejected = (RAGE.stats.rejected or 0) + 1
                RAGE.stats.last = "originreject"
            end
        end
    end
    local slot = LocalPlayer:GetAttribute("RRWeaponSlot") or 0
    local mag = tonumber(LocalPlayer:GetAttribute("RRMag_" .. slot))
    if mag and mag <= 0 then
        -- Empty magazine: let go of the synthetic shot-input flag before asking for
        -- the reload. Auto Shoot holds RRShotInput while it has a target, and the
        -- reload request was being ignored while that flag stayed on, so the gun
        -- sat empty (no more shots) until the target left the screen. Keep the
        -- flag while autoReload is using it to cancel a sprint before reloading.
        if not RAGE.reloadWait then RAGE.releaseShotInput() end
        if now >= RAGE.nextReload and not RAGE.sprintLocked() then
            -- Server reload measured at ~2.0s; retry only after it has had time
            -- to finish, or a slow frame could resend and restart the timer.
            RAGE.nextReload = now + 2.5
            pcall(function() RAGE.combat:FireServer("reload") end)
        end
        return
    end

    local target = forced or RAGE.pick()
    if not target then
        RAGE.stats.noTarget = RAGE.stats.noTarget + 1
        return
    end

    local part = target.part
    if not (part and part:IsA("BasePart") and part.Parent == target.model) then
        part = RAGE.partFor(target.model)
    end
    if not part or not part:IsA("BasePart") then
        RAGE.stats.miss = RAGE.stats.miss + 1
        RAGE.stats.last = "nopart"
        RAGE.autoSkipTarget(target)
        return
    end

    local fallback
    part, fallback = RAGE.resolvePart(target.model, part)

    local seated = target.seated == true
    local cam = currentCamera()
    if not cam then return end
    local ground = tonumber(char:GetAttribute("RRGround")) or 3
    local charBase = hrp.Position - Vector3.new(0, ground, 0)
    local aimFrac = (char:GetAttribute("RRCrouch") == true) and 1 or 0
    local origin = charBase
    if seated then
        origin = hrp.Position + Vector3.new(0, 1.5, 0)
    end
    local car = target.seatCar
    if not car and target.hum and target.hum.SeatPart then
        car = target.hum.SeatPart:FindFirstAncestorOfClass("Model") or target.hum.SeatPart.Parent
    end
    local lead = RAGE.leadFor(target, part, origin)
    local headPos = part.Position + lead
    -- Overhead View moves the camera; the shot solver keeps the game's own position.
    local aimCamPos = (ESP_Z.camBaseCF and ESP_Z.camBaseCF.Position) or cam.CFrame.Position
    local aimCF = CFrame.lookAt(aimCamPos, headPos)

    local ignoreList = { char, RAGE.folder }
    if seated and car then
        table.insert(ignoreList, car)
    end

    local ok, shot = pcall(RAGE.compute, cfg, origin, aimFrac, aimCF, true, ignoreList)
    if not ok or type(shot) ~= "table" then
        RAGE.stats.err = RAGE.stats.err + 1
        RAGE.stats.last = "compute:" .. tostring(shot)
        RAGE.nextShot = now + 0.05
        return
    end
    local dir = (type(shot.pellets) == "table" and shot.pellets[1]) or shot.dir
    if typeof(dir) ~= "Vector3" then
        RAGE.stats.err = RAGE.stats.err + 1
        RAGE.stats.last = "nodir"
        RAGE.nextShot = now + 0.05
        return
    end

    -- computeShot returns the camera direction, which is parallel-displaced from
    -- the muzzle. Casting that vector from the barrel lands on chest, shoulder
    -- or legs depending on range. Solve the direction from the real barrel to
    -- the head instead, exactly like the AIM-tab silent aim does.
    local gunPos, aimDir = SA.solveTripodShot(cfg, charBase, aimFrac,
        shot.inputOrigin or shot.origin, shot.inputDir or dir, headPos)
    if typeof(gunPos) ~= "Vector3" then
        gunPos = (typeof(shot.inputOrigin) == "Vector3" and shot.inputOrigin)
            or (typeof(shot.origin) == "Vector3" and shot.origin) or origin
    end
    if typeof(aimDir) ~= "Vector3" then aimDir = dir end

    -- Seated targets only: find the head point clear of the car frame. Standing
    -- targets skip this multi-candidate search entirely (it cost up to 20+
    -- raycasts per shot): the direct cast below already lands on a real hitbox
    -- and a body hitbox deals full damage.
    if seated then
        local chosen = RAGE.chooseHeadPoint(target, car, part, gunPos, lead, shot, seated)
        if chosen then
            headPos = chosen + lead
            local gp2, ad2 = SA.solveTripodShot(cfg, charBase, aimFrac, gunPos, aimDir, headPos)
            if typeof(gp2) == "Vector3" and typeof(ad2) == "Vector3" then
                gunPos, aimDir = gp2, ad2
            end
        end
    end

    shot.origin = gunPos
    shot.start = 0
    local okc, hit = pcall(RAGE.cast, shot, aimDir)
    local pelletOrigin = gunPos
    local hitInst = (okc and hit and hit.Instance) or nil

    -- Standing targets: when the barrel ray enters a body hitbox before the
    -- head (shoulder graze, low cover, sloped approach), report that hitbox;
    -- body damage still counts. A non-hitbox descendant (hat, accessory, tool)
    -- is ignored instead of dropping the shot -- the strict line check skips
    -- target cosmetics and reaches the actual hitbox behind them. That early
    -- return was the "visible target and it just will not shoot" bug.
    if hitInst ~= part and not seated then
        local bodyHit = (typeof(hitInst) == "Instance") and hitInst:IsDescendantOf(target.model)
        local hitName = (typeof(hitInst) == "Instance") and tostring(hitInst.Name) or ""
        local isHitbox = hitName == "RRHitHead" or string.sub(hitName, 1, 7) == "Hitbox_"
        if bodyHit and isHitbox then
            part = hitInst
            headPos = hit.Position + lead
            RAGE.stats.body = (RAGE.stats.body or 0) + 1
        end
    end

    local sendPos, sendPart = headPos, part
    local bypass = (seated == true)
    local carData = false
    local vehiclePacket = bypass and car and (CFG.RageVehicleBypass ~= false)

    if vehiclePacket then
        local data, shape, cf = RAGE.carDataFor(car, pelletOrigin, aimDir)
        if data then
            carData = data
            -- Ask the game's own module where this car-relative ray lands first.
            -- "person" carries the occupant hitbox, which is the hitPos/hitInst
            -- the server wants for a seated target; anything else keeps the
            -- head point and lets the car bodywork resolve it.
            local carHit = carHitModule()
            local weaponRange = tonumber(shot.range) or 0
            if carHit and type(carHit.cast) == "function" and weaponRange > 0 then
                local okc2, kind, _, person = pcall(carHit.cast, car, shape, cf,
                    data[2], data[3], weaponRange, LocalPlayer.Character)
                if okc2 and kind == "person" and person then
                    local pInst = person.Instance
                    if typeof(pInst) == "Instance" and pInst:IsDescendantOf(target.model) then
                        sendPos = person.Position
                        sendPart = pInst
                    end
                end
            end

            -- Fallback head point, optionally lifted when the car body keeps
            -- eating the occupant's hitbox.
            if sendPart == part then
                local lift = tonumber(CFG.RageVehicleLift) or 0
                if lift > 0 then
                    sendPos = sendPos + Vector3.new(0, lift, 0)
                end
            end
        end
    end

    -- Shoot Through Walls: the server replays the shot from the reported origin
    -- and clamps a wall-blocked hitPos to the wall face, so a blocked packet
    -- deals nothing. When the barrel line is covered, search the 12.5-stud
    -- origin budget (and the body hitboxes) for a clear line and report from
    -- there. Nothing clear inside the budget = skip the shot; never spray.
    local wallShifted = false
    local wallPartSwitched = false
    local haveReadLine = typeof(sendPos) == "Vector3"
    local lineNeedsPlan = false
    if haveReadLine then
        lineNeedsPlan = RAGE.wallBlocked(pelletOrigin, sendPos, target)
        if not lineNeedsPlan and not vehiclePacket and not seated then
            -- Strict server-eye line: a prop or another player in the way means
            -- this packet clamps. A clear line that enters a different hitbox of
            -- the same target is not cover: report that hitbox, no planning.
            local lp, lhit = RAGE.lineHitbox(pelletOrigin, sendPos, target)
            if lp == sendPart then
                -- clear
            elseif lp ~= nil and lhit then
                local d = lhit.Position - pelletOrigin
                if d.Magnitude > 0.05 then
                    sendPart = lp
                    sendPos = lhit.Position + d.Unit * 0.15
                    RAGE.stats.rehit = (RAGE.stats.rehit or 0) + 1
                else
                    lineNeedsPlan = true
                end
            else
                lineNeedsPlan = true
            end
        end
    end
    if haveReadLine and CFG.RageThroughWalls == true then
        if lineNeedsPlan then
            local radius = math.clamp(tonumber(CFG.RageWallRange) or RAGE.WALL_LIMIT, 0, RAGE.WALL_LIMIT)
            local plan = radius > 0
                and RAGE.wallShotPlan(target, sendPart, sendPos, pelletOrigin,
                    tonumber(shot.range) or 0, radius, lead, seated) or nil
            if plan then
                pelletOrigin = plan.origin
                sendPos = plan.point
                if plan.part ~= sendPart then
                    sendPart = plan.part
                    wallPartSwitched = true
                end
                wallShifted = plan.shifted == true
                RAGE.wallFailAt[target.model] = nil
                -- Re-solve the head point from the shifted muzzle so the ray
                -- still enters RRHitHead instead of a shoulder or the cover.
                -- Keep it only when the shifted ray still lands on RRHitHead.
                if wallShifted and not seated and sendPart == part and part.Name == "RRHitHead" then
                    local chosen2 = RAGE.chooseHeadPoint(target, car, part, pelletOrigin, lead, shot, seated)
                    if chosen2 then
                        local pt2 = chosen2 + lead
                        if RAGE.lineHitbox(pelletOrigin, pt2, target) == part then
                            sendPos = pt2
                        end
                    end
                end
            else
                RAGE.wallFailAt[target.model] = { t = now }
                RAGE.stats.blocked = RAGE.stats.blocked + 1
                RAGE.stats.last = "nowall"
                RAGE.nextShot = now + 0.04
                RAGE.autoSkipTarget(target, 0.12)
                return
            end
        end
    elseif haveReadLine and lineNeedsPlan and not seated and not vehiclePacket then
        -- Shoot Through Walls off: a head line grazed by cover or a prop (typical at close range) falls
        -- back to a body hitbox with a clear line from the same barrel. Nothing is shifted.
        for i = 1, #RAGE.SHOT_PARTS do
            local hb = target.model:FindFirstChild(RAGE.SHOT_PARTS[i])
            if hb and hb:IsA("BasePart") and hb ~= sendPart then
                local hbPoint = hb.Position + RAGE.leadFor(target, hb, pelletOrigin)
                if RAGE.lineHitbox(pelletOrigin, hbPoint, target) == hb
                    and not RAGE.wallBlocked(pelletOrigin, hbPoint, target) then
                    sendPart, sendPos = hb, hbPoint
                    lineNeedsPlan = false
                    RAGE.stats.alt = RAGE.stats.alt + 1
                    break
                end
            end
        end
    end
    if haveReadLine and CFG.RageThroughWalls ~= true and CFG.RageWallManip == true and lineNeedsPlan then
        -- Legacy origin-shift path (dormant config flag): kept for compatibility.
        local failedAt = RAGE.wallFailAt[target.model]
        local searchCooldown = failedAt and (now - failedAt.t) < 0.6
        if not searchCooldown and RAGE.wallBlocked(pelletOrigin, sendPos, target) then
            local radius = math.clamp(tonumber(CFG.RageWallRange) or RAGE.WALL_LIMIT, 0, RAGE.WALL_LIMIT)
            local found = radius > 0
                and RAGE.findWallOrigin(target, sendPos, pelletOrigin,
                    tonumber(shot.range) or 0, RAGE.shiftLimit(radius)) or nil
            if found then
                pelletOrigin = found
                wallShifted = true
                RAGE.wallFailAt[target.model] = nil
            else
                RAGE.wallFailAt[target.model] = { t = now }
                RAGE.stats.blocked = RAGE.stats.blocked + 1
            end
        end
    end

    -- The car-relative ray the server replays must start at the origin that
    -- actually goes on the wire, so rebuild it after an origin shift and move
    -- the reported point onto the occupant hitbox when the replay finds one.
    if wallShifted and vehiclePacket then
        local data = RAGE.carDataFor(car, pelletOrigin, (sendPos - pelletOrigin).Unit)
        carData = data or false
        if data then
            local person = RAGE.carPersonAt(car, pelletOrigin, sendPos, tonumber(shot.range) or 0)
            if person and person.Instance:IsDescendantOf(target.model) then
                sendPos = person.Position
                sendPart = person.Instance
            end
        end
    end

    -- Tall and large cars: the bodywork hulls on a Van or Titan swallow the
    -- ray before the occupant, so the replay above resolves as "body" and the
    -- shot deals nothing. Search the same 12.5-stud origin budget for a
    -- vantage whose car-relative ray resolves as "person" and report from it.
    if vehiclePacket then
        local rng = tonumber(shot.range) or 0
        local needCarShift = (sendPart == part) or (RAGE.carPersonAt(car, pelletOrigin, headPos, rng) == nil)
        if needCarShift then
            local found, person = RAGE.findCarOrigin(target, car, headPos, pelletOrigin, rng)
            if found and person then
                pelletOrigin = found
                sendPos = person.Position
                sendPart = person.Instance
                carData = RAGE.carDataFor(car, pelletOrigin, (sendPos - pelletOrigin).Unit) or false
                RAGE.stats.carShift = (RAGE.stats.carShift or 0) + 1
            end
        end
    end

    local range = tonumber(shot.range) or 0
    if range > 0 and (sendPos - pelletOrigin).Magnitude > range - 0.5 then
        RAGE.stats.miss = RAGE.stats.miss + 1
        RAGE.stats.last = "range"
        RAGE.nextShot = now + 0.05
        RAGE.autoSkipTarget(target)
        return
    end

    -- Fail closed when Shoot Through Walls is the active resolver: a packet
    -- whose reported line still crosses a wall would be clamped to the wall face
    -- by the server, so it is skipped instead of spending ammo.
    local blockedNow = RAGE.wallBlocked(pelletOrigin, sendPos, target)
    -- Server-eye fail close for on-foot targets: the final reported line must
    -- reach a real hitbox of the target, not a prop, wall or accessory. If the
    -- ray lands on a different hitbox than the one named, name the one it hits.
    if not blockedNow and CFG.RageThroughWalls == true and not vehiclePacket and not seated
        and typeof(sendPart) == "Instance" and sendPart:IsA("BasePart") then
        local linePart = RAGE.lineHitbox(pelletOrigin, sendPos, target)
        if linePart == nil then
            blockedNow = true
        elseif linePart ~= sendPart then
            sendPart = linePart
            RAGE.stats.rehit = (RAGE.stats.rehit or 0) + 1
        end
    end
    if blockedNow and CFG.RageThroughWalls == true then
        RAGE.stats.blocked = RAGE.stats.blocked + 1
        RAGE.stats.last = "nowall"
        RAGE.nextShot = now + 0.03
        RAGE.autoSkipTarget(target, 0.12)
        return
    end

    -- Auto Shoot only: never ship a packet whose reported line runs through a wall or prop.
    if forced and CFG.RageAutoStrict ~= false and blockedNow then
        RAGE.stats.blocked = RAGE.stats.blocked + 1
        RAGE.stats.last = "autowall"
        RAGE.nextShot = now + 0.03
        RAGE.autoSkipTarget(target, 0.2)
        return
    end

    RAGE.stats.target = target.plr.Name
    RAGE.stats.hitPart = sendPart

    -- Through-wall packets that the server echoes but never turns into a hit are wasted ammo (the plan
    -- thinks the line is clear, the server's replay disagrees). After NODMG_SHOTS in a row with no hit
    -- event, drop the target for a while instead of emptying the magazine into the wall.
    if wallShifted then
        local st = RAGE.wallStreak[target.model]
        if st and (RAGE.hits and RAGE.hits.at or 0) >= st.t0 then st = nil; RAGE.wallStreak[target.model] = nil end
        if st and st.n >= RAGE.NODMG_SHOTS then
            RAGE.wallStreak[target.model] = nil
            RAGE.stats.last = "nodmg"
            RAGE.stats.nodmg = (RAGE.stats.nodmg or 0) + 1
            RAGE.autoSkipTarget(target, 3.0)
            return
        end
    end

    local restore = RAGE.faceTarget(sendPos, shooterSeated, pelletOrigin)
    -- Same aim remote the AIM tab fires from its compute hook: the server reads
    -- this direction as "the shot was aimed at the head" instead of its last
    -- centre-screen sample, which is what stopped torso resolutions.
    local aimModel = (target.model:GetAttribute("RRKind")) and target.model or nil
    RAGE.spoofAim(aimModel, pelletOrigin, sendPos)
    if wallShifted then
        RAGE.pending = { at = now, model = target.model, origin = pelletOrigin, part = sendPart }
    end
    local sent = RAGE.sendShot(pelletOrigin, sendPos, sendPart, carData)
    -- Facing is restored only after the packet is on the wire.
    if typeof(restore) == "function" then restore() end
    if sent then
        RAGE.stats.sent = RAGE.stats.sent + 1
        RAGE.sentAt[target.model] = now
        RAGE.failN[target.model] = nil
        if wallShifted then
            local st = RAGE.wallStreak[target.model]
            if not st then st = { n = 0, t0 = now }; RAGE.wallStreak[target.model] = st end
            st.n = st.n + 1
        end
        if wallShifted then
            RAGE.stats.wall = RAGE.stats.wall + 1
            RAGE.stats.last = "wall:" .. tostring(sendPart.Name)
        elseif wallPartSwitched then
            RAGE.stats.alt = RAGE.stats.alt + 1
            RAGE.stats.last = "alt:" .. tostring(sendPart.Name)
        elseif bypass then
            RAGE.stats.veh = RAGE.stats.veh + 1
            RAGE.stats.last = (carData and "car:" or "veh:") .. tostring(sendPart.Name)
        else
            RAGE.stats.last = "ok"
        end
        -- Server cadence: the client's Config rpm/cd can be scaled by Rapid Fire /
        -- Instant Hit, and packets sent faster than the server's per-gun cooldown
        -- are silently dropped (no shot echo, no ammo). Measured live on jp7_m3
        -- (stock 0.0706): 8 shots at 0.03s -> 5 accepted, 0.06s -> 7, 0.065s -> 8.
        -- Pace the legacy packet from the stock GUN_CD table with a small guard.
        local stockCd = GUN_CD[wid] or tonumber(cfg.rr.cd) or (60 / math.max(tonumber(cfg.rpm) or 60, 1))
        local gap = stockCd + 0.004
        if CFG.RapidFireEnabled or CFG.InstantHit then
            -- Rapid Fire: pace at a fraction of the stock cd. 0.92 was measured on jp7_m3
            -- only (0.065 vs stock 0.0706 -> 8/8 accepted); other guns are unverified.
            -- Same cadence as the backup build: the config cd already carries Rapid Fire x / Instant Hit
            -- (AIMBOT.rateApply), so shots follow the Rapid Fire x slider.
            gap = tonumber(cfg.rr.cd) or stockCd
        end
        gap = math.max(gap, 0.025)
        -- Schedule from the time this shot was due, not from the frame it happened to run on:
        -- counting from `now` loses up to one frame per shot (about 15% of a 0.1 s gun at 60 fps,
        -- more when fps drops). A stale due time (idle, new target) falls back to `now`.
        local due = RAGE.shotDue
        local base = (due and now >= due and now - due < gap) and due or now
        RAGE.nextShot = base + gap
    else
        RAGE.stats.err = RAGE.stats.err + 1
        RAGE.stats.last = "packet"
        RAGE.nextShot = now + 0.05
    end
end

-- The game's own reload (CombatClient) returns while RRSprint is true or within 0.2 s of it
-- ending, so a reload packet sent during a sprint never happens for a normal client.
function RAGE.sprintLocked()
    local c = LocalPlayer.Character
    local now = os.clock()
    if c and c:GetAttribute("RRSprint") == true then RAGE.sprintAt = now end
    return RAGE.sprintAt ~= nil and now - RAGE.sprintAt < 0.3
end

-- Auto Reload: empty magazine of the equipped gun -> reload, with or without a target.
function RAGE.autoReload()
    RAGE.reloadWait = false
    local c = LocalPlayer.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not c or not h or h.Health <= 0 or not RAGE.combat then return end
    if c:GetAttribute("RRReloading") == true then
        -- Reload in flight: keep the synthetic shot input off so the game finishes it.
        RAGE.releaseShotInput()
        return
    end
    if LocalPlayer:GetAttribute("RRGearBusy") then return end
    local wid = c:GetAttribute("Weapon")
    local wc = wid and WeaponConfig and WeaponConfig[wid]
    if not wc or wc.kind ~= "gun" then return end
    local slot = LocalPlayer:GetAttribute("RRWeaponSlot") or 0
    local mag = tonumber(LocalPlayer:GetAttribute("RRMag_" .. slot))
    local now = os.clock()
    if mag and mag <= 0 and now >= RAGE.nextReload then
        if RAGE.sprintLocked() then
            -- ask the game's Animate to drop the sprint, reload once it has
            RAGE.reloadWait = true
            if c:GetAttribute("RRShotInput") ~= true then
                c:SetAttribute("RRShotInput", true)
                RAGE.shotInputSet = true
            end
            return
        end
        RAGE.releaseShotInput()
        RAGE.nextReload = now + 2.5
        pcall(function() RAGE.combat:FireServer("reload") end)
    end
end

function RAGE.releaseShotInput()
    if not RAGE.shotInputSet then return end
    RAGE.shotInputSet = false
    local c = LocalPlayer.Character
    if c and c:GetAttribute("RRShotInput") == true then pcall(function() c:SetAttribute("RRShotInput", nil) end) end
end

function RAGE.step()
    if RAGE.shotInputSet and not (CFG.RageEnabled and CFG.RageAuto and CFG.RageAutoNoSprint ~= false) then
        RAGE.releaseShotInput()
    end
    if CFG.RageAuto and GENV.__ZEX_AUTO_DEBUG == true and os.clock() - (RAGE.dbgAt or 0) > 1.5 then
        RAGE.dbgAt = os.clock()
        pcall(function()
            local c = LocalPlayer.Character
            local st, w = RAGE.stats or {}, RAGE.autoWhy or {}
            print(("[ZEX-AUTO] rage=%s weapon=%s sprint=%s menu=%s last=%s sent=%s noTarget=%s miss=%s err=%s blocked=%s rehit=%s rejected=%s | seen=%s party=%s role=%s dist=%s fov=%s vis=%s wall=%s"):format(
                tostring(CFG.RageEnabled), tostring(c and c:GetAttribute("Weapon")), tostring(c and c:GetAttribute("RRSprint")),
                tostring(TARGET.menuOpen()), tostring(st.last), tostring(st.sent), tostring(st.noTarget), tostring(st.miss), tostring(st.err),
                tostring(st.blocked), tostring(st.rehit), tostring(st.rejected),
                tostring(w.seen), tostring(w.party), tostring(w.role), tostring(w.dist), tostring(w.fov), tostring(w.vis), tostring(w.wall)) .. " slowFireMs=" .. tostring(math.floor((st.slowFire or 0) * 1000)) .. " skip=" .. tostring(w.skip) .. " lastSkip=" .. tostring(st.skipInfo) .. " skips=" .. tostring(st.skips))
            st.slowFire = 0
        end)
    end
    if not CFG.RageEnabled then
        RAGE.setAimState(false)
        RAGE.faceRelease()
        return
    end
    if UserInputService:GetFocusedTextBox() then
        RAGE.setAimState(false)
        RAGE.faceRelease()
        return
    end
    if TARGET.menuOpen() then
        RAGE.setAimState(false)
        RAGE.faceRelease()
        return
    end
    local forced
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        -- Keep the scan and the kinematics window warm while RMB is down. No
        -- rotation here: with the player seated the root is welded to the vehicle.
        RAGE.releaseShotInput()
        RAGE.pick(false)
        RAGE.setAimState(true)
    elseif CFG.RageAuto then
        -- Auto shoot: no RMB and no aiming, the target comes from pickAuto.
        if CFG.RageAutoReload ~= false then RAGE.autoReload() end
        forced = RAGE.pickAuto()
        RAGE.setAimState(forced ~= nil)
        if not forced then
            if not RAGE.reloadWait then RAGE.releaseShotInput() end
            RAGE.faceRelease()
            return
        end
        -- Not-sprinting while shooting: RRShotInput is the flag the game's own
        -- Animate reads to cancel sprint (it restarts the sprint cooldown), so
        -- the character really drops to walk speed. Fire only once RRSprint is
        -- off, plus a short margin for the cooldown frame.
        if CFG.RageAutoNoSprint ~= false then
            local sc = LocalPlayer.Character
            if sc then
                -- Only drop the sprint when a shot is actually going out: a target in plain view, one hit a
                -- moment ago, or a through-wall plan with no failed attempts. A walled-off target that keeps
                -- failing used to hold the shot input and kill the sprint without ever firing.
                local fm = forced.model
                local vis = RAGE.visCache[fm]
                local fe = RAGE.feasibleCache[fm]
                local ready = (vis ~= nil and vis.visible == true)
                    or (os.clock() - (RAGE.sentAt[fm] or -9) < 1.0)
                    or (fe ~= nil and fe.ok == true and (RAGE.failN[fm] or 0) == 0)
                if not ready then RAGE.releaseShotInput() end
                local slotA = LocalPlayer:GetAttribute("RRWeaponSlot") or 0
                local magA = tonumber(LocalPlayer:GetAttribute("RRMag_" .. slotA))
                local busyA = LocalPlayer:GetAttribute("RRGearBusy")
                if sc:GetAttribute("RRReloading") == true or busyA then
                    -- Reload in progress or gear swap: release the synthetic shot
                    -- input so the game finishes the action.
                    RAGE.releaseShotInput()
                elseif magA and magA <= 0 then
                    -- Empty mag. autoReload may be holding RRShotInput on purpose
                    -- to cancel a sprint before the reload packet (reloadWait), so
                    -- only release here when that cancel is not in flight.
                    if not (RAGE.reloadWait and CFG.RageAutoReload ~= false) then
                        RAGE.releaseShotInput()
                    end
                elseif ready and sc:GetAttribute("RRShotInput") ~= true then
                    sc:SetAttribute("RRShotInput", true)
                    RAGE.shotInputSet = true
                end
                if ready and sc:GetAttribute("RRSprint") == true then
                    RAGE.sprintAt = os.clock()
                end
                if ready and RAGE.sprintAt and os.clock() - RAGE.sprintAt < 0.06 then
                    RAGE.stats.last = "sprint"
                    RAGE.faceRelease()
                    return
                end
            end
        end
        RAGE.cache, RAGE.cacheAt = forced, os.clock()
    else
        RAGE.setAimState(false)
        RAGE.faceRelease()
        return
    end
    local now = os.clock()
    if now < RAGE.nextShot then return end
    RAGE.shotDue = RAGE.nextShot
    RAGE.nextShot = now + 0.02
    local t0 = os.clock()
    local ok, err = pcall(RAGE.fire, forced)
    local spent = os.clock() - t0
    if spent > (RAGE.stats.slowFire or 0) then RAGE.stats.slowFire = spent end
    if not ok then
        RAGE.stats.err = RAGE.stats.err + 1
        RAGE.stats.last = tostring(err)
    end
end
GENV.__ZEX_RAGE = RAGE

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

do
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
do
local function tracerGui()
    if TRACER_GUI and TRACER_GUI.Parent then return TRACER_GUI end
    local parent = uiParent()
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
end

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
do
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
        local parent = uiParent()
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
                        text = text ~= "" and (text .. " | " .. d) or d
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

            -- Speed Boost launch assist: the boosted a0 does not help from a standstill, so extra forward
            -- force is added while the car is slow and fades out by 55% of the boosted top speed.
            if CFG.VehSpeedBoost and input then
                pcall(function()
                    local throttle = tonumber(input.throttle) or 0
                    if throttle <= 0.05 then return end
                    local model = vehLocalModel()
                    if not model or self.model ~= model then return end
                    local chassis, vforce = self.chassis, self.vforce
                    if not chassis or not vforce then return end
                    local launch = math.clamp(tonumber(CFG.VehLaunch) or 1, 0, 3)
                    if launch <= 0 then return end
                    local look = chassis.CFrame.LookVector
                    local flat = Vector3.new(look.X, 0, look.Z)
                    if flat.Magnitude < 0.2 then return end
                    flat = flat.Unit
                    local fwd = chassis.AssemblyLinearVelocity:Dot(flat)
                    local vTop = tonumber(self.p and self.p.vTop) or 0
                    local zone = math.max(vTop * 0.55, 1)
                    if fwd >= zone then return end
                    local fade = 1 - math.max(fwd, 0) / zone
                    local accel = (tonumber(CarPhysicsMod.G_CAR) or 60) * launch * fade * math.min(throttle, 1)
                    vforce.Force = vforce.Force + flat * (chassis.AssemblyMass * accel)
                end)
            end

            return result
        end
    end
    vehInstall()

    -- Car Fly v2. The car is simulated by this client, so what the chassis does here is what the server sees
    -- replicated. The old version overwrote the vertical velocity every frame and snapped the speed, which
    -- is what got the position check ("your position could not be checked") to fire. This one flies like a
    -- heavy vehicle instead: gravity is cancelled with a real VectorForce (no velocity overwrite), speed
    -- and climb ramp up and down smoothly, vertical speed and height are capped, and the optional No-Clip
    -- turns the car's collisions off while airborne (restored, once nothing overlaps, when it lands).
    -- Space lifts off. W/S fly where the camera looks, A/D strafe, Space/Ctrl rise/sink, no key hovers.
    VEH.fly = { on = false, params = nil, parts = nil, force = nil, att = nil, v = Vector3.zero, since = 0 }
    VEH.flyAvailable = true

    function VEH.flyRestore(chassis)
        local fl = VEH.fly
        if fl.force then pcall(function() fl.force:Destroy() end) fl.force = nil end
        if fl.att then pcall(function() fl.att:Destroy() end) fl.att = nil end
        local list = fl.parts
        if not list then return true end
        -- stay clipped until the car is out of the geometry, otherwise it would be ejected or stuck
        if chassis and chassis.Parent then
            local op = OverlapParams.new()
            op.FilterType = Enum.RaycastFilterType.Exclude
            op.FilterDescendantsInstances = { chassis.Parent, LocalPlayer.Character }
            op.RespectCanCollide = true
            local okq, hits = pcall(Workspace.GetPartsInPart, Workspace, chassis, op)
            if okq and hits and #hits > 0 then return false end
        end
        for part, was in pairs(list) do
            if part.Parent then pcall(function() part.CanCollide = was end) end
        end
        fl.parts = nil
        return true
    end

    -- Real ground only: terrain, or a big flat slab (road / map floor). House floors, roofs and props are not
    -- ground, so the car no longer rides up over buildings. Player characters never count either, which is
    -- what stopped the car from reaching someone lying on the floor.
    -- Roads, bridges and map floors: anchored thin slabs (a big flat area, or a long strip such as a bridge deck),
    -- or anything named like one. House floors and roofs are small / not named like this, so they stay clipped.
    function VEH.flyIsRoad(inst)
        if not (inst:IsA("BasePart") and inst.Anchored) then return false end
        local ln = string.lower(inst.Name)
        if string.find(ln, "road", 1, true) or string.find(ln, "bridge", 1, true) or string.find(ln, "street", 1, true)
            or string.find(ln, "highway", 1, true) or string.find(ln, "asphalt", 1, true) or string.find(ln, "ground", 1, true)
            or string.find(ln, "overpass", 1, true) or string.find(ln, "ramp", 1, true) then
            return true
        end
        local z = inst.Size
        local dims = { z.X, z.Y, z.Z }
        table.sort(dims)
        return dims[1] <= 14 and dims[2] >= 10 and dims[3] >= 40
    end

    function VEH.flyGround(chassis, params, reach)
        local from = chassis.Position
        local filter = { chassis.Parent, LocalPlayer.Character }
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then filter[#filter + 1] = plr.Character end
        end
        params.FilterDescendantsInstances = filter
        for _ = 1, 6 do
            local hit = Workspace:Raycast(from, Vector3.new(0, -reach, 0), params)
            if not hit then return nil end
            local inst = hit.Instance
            local ok = hit.Normal.Y > 0.3 and (inst:IsA("Terrain") or VEH.flyIsRoad(inst))
            if ok then return hit end
            filter[#filter + 1] = inst
            params.FilterDescendantsInstances = filter
            from = hit.Position - Vector3.new(0, 0.05, 0)
            reach = reach - (chassis.Position.Y - from.Y)
            if reach <= 0 then return nil end
        end
        return nil
    end

    function VEH.flyStep(dt, seat, chassis)
        local fl = VEH.fly
        local active = VEH.flyAvailable and CFG.VehFly and seat and chassis and chassis.Parent
        if not active or UserInputService:GetFocusedTextBox() then
            if fl.on or fl.parts or fl.force then
                if fl.on then fl.dropUntil = os.clock() + 8 end
                fl.on = false
                fl.releaseAt = fl.releaseAt or os.clock()
                -- collisions come back as soon as nothing overlaps; after 3 s they come back regardless
                if os.clock() - fl.releaseAt > 3 then
                    if fl.parts then for part, was in pairs(fl.parts) do if part.Parent then pcall(function() part.CanCollide = was end) end end end
                    fl.parts = nil
                    if fl.force then pcall(function() fl.force:Destroy() end) fl.force = nil end
                    if fl.att then pcall(function() fl.att:Destroy() end) fl.att = nil end
                elseif VEH.flyRestore(chassis) then
                    fl.releaseAt = nil
                end
            else
                fl.releaseAt = nil
            end
            -- the car must end up on the ground (so it can be entered again): fall until it touches down
            local car = fl.chassis
            if fl.dropUntil and car and car.Parent and not seat then
                if os.clock() > fl.dropUntil then
                    fl.dropUntil = nil
                else
                    local gp = fl.params
                    if gp then
                        local g = VEH.flyGround(car, gp, 400)
                        local gap = g and (car.Position.Y - g.Position.Y) or 99
                        if gap > car.Size.Y * 0.5 + 1.2 then
                            local v = car.AssemblyLinearVelocity
                            car.AssemblyLinearVelocity = Vector3.new(v.X * 0.9, -70, v.Z * 0.9)
                        else
                            fl.dropUntil = nil
                        end
                    end
                end
            elseif seat then
                fl.dropUntil = nil
            end
            return
        end
        fl.chassis = chassis
        local function key(k) return UserInputService:IsKeyDown(k) end
        local params = fl.params
        if not params then
            params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.RespectCanCollide = true
            fl.params = params
        end
        params.FilterDescendantsInstances = { chassis.Parent, LocalPlayer.Character }
        local cam = currentCamera()
        if not cam then return end
        local fwd = (key(Enum.KeyCode.W) and 1 or 0) - (key(Enum.KeyCode.S) and 1 or 0)
        local strafe = (key(Enum.KeyCode.D) and 1 or 0) - (key(Enum.KeyCode.A) and 1 or 0)
        local noclip = CFG.VehFlyNoclip ~= false

        if not fl.on then
            fl.on = true
            fl.since = os.clock()
        end

        if noclip and not fl.parts then
            fl.parts = {}
            for _, d in ipairs(chassis.Parent:GetDescendants()) do
                if d:IsA("BasePart") and d.CanCollide then
                    fl.parts[d] = true
                    d.CanCollide = false
                end
            end
        elseif not noclip and fl.parts then
            VEH.flyRestore(chassis)
            fl.force = nil
        end

        local speed = math.clamp(tonumber(CFG.VehFlySpeed) or 120, 10, 400)
        local ramp = math.clamp(tonumber(CFG.VehFlyAccel) or 3, 0.5, 12)
        local ccf = cam.CFrame
        -- the car goes where the camera looks (pitch included); no key = hover in place
        local move = ccf.LookVector * fwd + ccf.RightVector * strafe
        if move.Magnitude > 1 then move = move.Unit end
        local target = move * speed
        local cur = chassis.AssemblyLinearVelocity
        local k = math.min(1, ramp * dt)
        -- Horizontal eases toward the camera direction; the vertical part follows the camera pitch outright, so the
        -- car's own suspension / gravity forces never accumulate into a drift (the earlier version added a lift
        -- force on top of the suspension and the car climbed on its own).
        -- Floor guard: walls and props are clipped, the ground is not. Looking down from the car, any
        -- upward-facing surface closer than the clearance pushes the car back up, so it can never sink
        -- into the terrain (that would kill the player).
        local vyT = target.Y
        local clear = chassis.Size.Y * 0.5 + 0.3
        local g = VEH.flyGround(chassis, params, clear + 40 + math.max(0, -vyT) * 0.3)
        if g then
            local gap = chassis.Position.Y - g.Position.Y
            if vyT < 0 then
                -- never travel further down in one frame than the room left above the ground, however hard
                -- the camera points down or however high the speed is
                local room = math.max(gap - clear, 0)
                vyT = math.max(vyT, -(room / math.max(dt, 1 / 120)) * 0.6)
            end
            if gap < clear then
                -- already too low (a hit from the car's own physics): lift it back out directly
                chassis.CFrame = chassis.CFrame + Vector3.new(0, clear - gap, 0)
                vyT = math.max(vyT, 0)
            end
        end
        local newV = Vector3.new(
            cur.X + (target.X - cur.X) * k,
            vyT,
            cur.Z + (target.Z - cur.Z) * k)
        chassis.AssemblyLinearVelocity = newV
        fl.v = newV

        -- face the camera heading while moving, stay level
        local cf = chassis.CFrame
        local yawRate = 0
        if fwd ~= 0 or strafe ~= 0 then
            local a = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
            local b = Vector3.new(ccf.LookVector.X, 0, ccf.LookVector.Z)
            if a.Magnitude > 0.05 and b.Magnitude > 0.05 then
                a, b = a.Unit, b.Unit
                local ang = math.atan2(a.Z * b.X - a.X * b.Z, a:Dot(b))
                yawRate = math.clamp(ang * 5, -2.5, 2.5)
            end
        end
        local tilt = cf.UpVector:Cross(Vector3.yAxis)
        chassis.AssemblyAngularVelocity = Vector3.new(0, yawRate, 0) + tilt * 5
    end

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

        if VEH.flyAvailable and (CFG.VehFly or VEH.fly.on or VEH.fly.parts or VEH.fly.dropUntil) then pcall(VEH.flyStep, dt, seat, chassis) end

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
            if CFG.VehSpeedBoost and (tonumber(CFG.VehLaunch) or 1) > 0 then active[#active + 1] = "launch " .. tostring(CFG.VehLaunch) end
            if (tonumber(CFG.VehSpeedMult) or 1) > 1 then active[#active + 1] = "x" .. tostring(CFG.VehSpeedMult) end
            if (tonumber(CFG.VehExtraSpeed) or 0) > 0 then active[#active + 1] = "+" .. tostring(CFG.VehExtraSpeed) end
            if CFG.VehHandling then active[#active + 1] = "handling" end
            if (tonumber(CFG.VehGrip) or 1) > 1 then active[#active + 1] = "grip x" .. tostring(CFG.VehGrip) end
            if CFG.VehFastReverse then active[#active + 1] = "reverse" end

            -- two lines so the mod list never pushes the name off the panel
            text = string.format("Car: %s\n%d km/h", vehTrimName(car and car.Name), speed)
            if #active > 0 then text = text .. " | " .. table.concat(active, " + ") end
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
-- CAMERA / SCREEN FIELD OF VIEW (POST-CAMERA OVERRIDE, 60..120)
-- ============================================================
ESP_Z.gameFov = 70
ESP_Z.camFovWriting = false
ESP_Z.camFovCam = nil
ESP_Z.camFovPropConn = nil
ESP_Z.camFovWasOn = false

function ESP_Z.computeDesiredCamFov()
    local userFov = math.clamp(tonumber(CFG.CamFovValue) or 105, 60, 120)
    if CFG.CamFovKeepADS then
        local base = tonumber(ESP_Z.gameFov) or 70
        if base > 10 and base < 68.5 then
            return math.clamp(userFov * (base / 70), 18, 120)
        end
    end
    return userFov
end

function ESP_Z.applyCamFov(cam)
    if not cam or not CFG.CamFovEnabled then return end
    local want = ESP_Z.computeDesiredCamFov()
    if math.abs(cam.FieldOfView - want) > 0.05 then
        ESP_Z.camFovWriting = true
        cam.FieldOfView = want
        ESP_Z.camFovWriting = false
    end
end

function ESP_Z.restoreCamFov()
    if ESP_Z.camFovPropConn then
        pcall(function() ESP_Z.camFovPropConn:Disconnect() end)
        ESP_Z.camFovPropConn = nil
    end
    ESP_Z.camFovCam = nil
    local cam = Workspace.CurrentCamera
    if cam and ESP_Z.camFovWasOn then
        ESP_Z.camFovWriting = true
        pcall(function() cam.FieldOfView = math.clamp(tonumber(ESP_Z.gameFov) or 70, 30, 120) end)
        ESP_Z.camFovWriting = false
    end
    ESP_Z.camFovWasOn = false
end

function ESP_Z.camFovStep()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if not CFG.CamFovEnabled then
        if ESP_Z.camFovWasOn then
            ESP_Z.restoreCamFov()
        else
            ESP_Z.gameFov = cam.FieldOfView
        end
        return
    end
    if not ESP_Z.camFovWasOn then
        ESP_Z.gameFov = cam.FieldOfView
        ESP_Z.camFovWasOn = true
    end
    if ESP_Z.camFovCam ~= cam then
        if ESP_Z.camFovPropConn then
            pcall(function() ESP_Z.camFovPropConn:Disconnect() end)
            ESP_Z.camFovPropConn = nil
        end
        ESP_Z.camFovCam = cam
        ESP_Z.camFovPropConn = cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
            if ESP_Z.camFovWriting then return end
            ESP_Z.gameFov = cam.FieldOfView
            if CFG.CamFovEnabled then
                ESP_Z.applyCamFov(cam)
            end
        end)
    end
    ESP_Z.applyCamFov(cam)
end

pcall(function()
    RunService:UnbindFromRenderStep("ZEX_CAM_FOV")
    RunService:BindToRenderStep("ZEX_CAM_FOV", Enum.RenderPriority.Camera.Value + 8, ESP_Z.camFovStep)
end)

-- ============================================================
-- OVERHEAD VIEW (custom camera height)
-- ============================================================
-- The default Roblox camera rebuilds its look vector from the previous frame's
-- camera CFrame, so a tilted camera must be put back to the game's own CFrame
-- before the camera update (Camera - 1) and re-applied after it (Camera + 1).
-- Measured live on this game (CameraType Custom): 175 frames, base pitch
-- unchanged, no drift. RenderStepped consumers (ESP, RAGE) see the raised view.
-- ESP_Z.camBaseCF is the game's own camera CFrame for the current frame.
ESP_Z.camBaseCF = nil
ESP_Z.camSetCF = nil
function ESP_Z.camHeightPre()
    local cam = Workspace.CurrentCamera
    local base, set = ESP_Z.camBaseCF, ESP_Z.camSetCF
    ESP_Z.camBaseCF, ESP_Z.camSetCF = nil, nil
    -- Put the game's CFrame back only while nobody else replaced ours.
    if cam and base and set and cam.CFrame == set then cam.CFrame = base end
end
function ESP_Z.camHeightPost()
    if not CFG.CamHeightEnabled then return end
    local cam = Workspace.CurrentCamera
    if not cam or cam.CameraType ~= Enum.CameraType.Custom then return end
    local ch = LocalPlayer.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    local h = math.clamp(tonumber(CFG.CamHeight) or 14, 0, 40)
    if h < 0.5 then return end
    local cf = cam.CFrame
    -- Do not climb through a ceiling or roof: stop 0.6 studs under the first solid above the camera.
    local params = ESP_Z.camRay
    if not params then
        params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.IgnoreWater = true
        ESP_Z.camRay = params
    end
    local filter = { ch }
    local car = TARGET.seatCar(ch)
    if car then filter[2] = car end
    params.FilterDescendantsInstances = filter
    local hit = Workspace:Raycast(cf.Position, Vector3.new(0, h + 0.6, 0), params)
    if hit then h = math.max(0, hit.Distance - 0.6) end
    if h < 0.5 then return end
    local pos = cf.Position + Vector3.new(0, h, 0)
    -- Raise only: the pitch and yaw stay exactly what the player aims, so the camera moves freely.
    local newCF = cf + Vector3.new(0, h, 0)
    ESP_Z.camBaseCF, ESP_Z.camSetCF = cf, newCF
    cam.CFrame = newCF
end
pcall(function()
    RunService:UnbindFromRenderStep("ZEX_CAM_H_PRE")
    RunService:UnbindFromRenderStep("ZEX_CAM_H_POST")
    RunService:BindToRenderStep("ZEX_CAM_H_PRE", Enum.RenderPriority.Camera.Value - 1, ESP_Z.camHeightPre)
    RunService:BindToRenderStep("ZEX_CAM_H_POST", Enum.RenderPriority.Camera.Value + 1, ESP_Z.camHeightPost)
end)

-- ============================================================
-- MAIN RENDER LOOP (OPTIMIZED - SINGLE RUN.Stepped)
-- ============================================================
do
local ESP_WAS_ON = false
local ESP_SCRUB_AT = 0
local ESP_RENDER_CONN = RunService.RenderStepped:Connect(function(dt)
    -- An orphaned loop from a failed/hot-reloaded execution exits here instead
    -- of touching a destroyed overlay every frame.
    if GENV.__ZEX_RENDER_GEN ~= MY_RENDER_GEN then return end
    if setthreadidentity then pcall(setthreadidentity, 8) end
    CAM_FRAME = Workspace.CurrentCamera
    VIS.budget = VIS.perFrame
    if ESP_GUI then setEnabled(ESP_GUI, CFG.EspEnabled) end
    if os.clock() - ESP_SCRUB_AT > 1 then
        -- foreign ZEX_ESP guis come from a previous execution; keep them dark
        ESP_SCRUB_AT = os.clock()
        local parent = uiParent()
        for _, sg in ipairs(parent:GetChildren()) do
            pcall(function()
                if sg:IsA("ScreenGui") and (sg.Name == "ZEX_ESP" or sg.Name == "ZEX_OVERLAY") and sg ~= ESP_GUI and sg ~= OVERLAY_GUI and sg.Enabled then
                    sg.Enabled = false
                end
            end)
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
    TARGET.RAGE.step()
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
    if GENV.__ZEX_NOCLIP and type(GENV.__ZEX_NOCLIP.restore) == "function" then pcall(GENV.__ZEX_NOCLIP.restore) end
    if GENV.__ZEX_NOCLIP_CONN then pcall(function() GENV.__ZEX_NOCLIP_CONN:Disconnect() end); GENV.__ZEX_NOCLIP_CONN = nil end
    pcall(aimbotStopFire)
    if AIMBOT and AIMBOT.autoRelease then AIMBOT.autoRelease() end
    if AIMBOT and AIMBOT.auto then AIMBOT.auto.armed = false end
    pcall(function() RunService:UnbindFromRenderStep("ZEX_SPRINT_FIX") end)
    pcall(function() RunService:UnbindFromRenderStep("ZEX_AIMBOT_STEP") end)
    pcall(function() RunService:UnbindFromRenderStep("ZEX_CAM_FOV") end)
    pcall(function() RunService:UnbindFromRenderStep("ZEX_CAM_H_POST") end)
    pcall(ESP_Z.camHeightPre)
    pcall(function() RunService:UnbindFromRenderStep("ZEX_CAM_H_PRE") end)
    if ESP_Z and ESP_Z.restoreCamFov then pcall(ESP_Z.restoreCamFov) end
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
    if TARGET_MARK.root and liveInstance(TARGET_MARK.root) then
        pcall(function() TARGET_MARK.root:Destroy() end)
    end
    TARGET_MARK.root = nil
    -- The ScreenGui is shared across executions on purpose. Do not destroy it
    -- here: a late unload must not pull the overlay out from under the loop
    -- that just adopted it. The next load's scrub owns the cleanup.
    OVERLAY_GUI = nil
    if ESP_RENDER_CONN then pcall(function() ESP_RENDER_CONN:Disconnect() end); ESP_RENDER_CONN = nil end
    if GENV.__ZEX_LOOT and GENV.__ZEX_LOOT.destroy then pcall(GENV.__ZEX_LOOT.destroy) end
    if GENV.__ZEX_CARSPY and GENV.__ZEX_CARSPY.destroy then pcall(GENV.__ZEX_CARSPY.destroy); GENV.__ZEX_CARSPY = nil end
    if GENV.__ZEX_LOOT_CONN then pcall(function() GENV.__ZEX_LOOT_CONN:Disconnect() end); GENV.__ZEX_LOOT_CONN = nil end
    if GENV.__ZEX_STEAL_CONN then pcall(function() GENV.__ZEX_STEAL_CONN:Disconnect() end); GENV.__ZEX_STEAL_CONN = nil end
    if GENV.__ZEX_STEAL_ADD then pcall(function() GENV.__ZEX_STEAL_ADD:Disconnect() end); GENV.__ZEX_STEAL_ADD = nil end
    if GENV.__ZEX_HIT_CONN then pcall(function() GENV.__ZEX_HIT_CONN:Disconnect() end); GENV.__ZEX_HIT_CONN = nil end
    for _, sg in ipairs(uiParent():GetChildren()) do
        if (sg:IsA("ScreenGui") or sg:IsA("Folder")) and sg.Name == "ZEX_LOOT_ESP" then pcall(function() sg:Destroy() end) end
    end
    if GENV.__ZEX_LOOT and GENV.__ZEX_LOOT.state then GENV.__ZEX_LOOT.state.enabled = false end
    if RAGE and RAGE.releaseShotInput then pcall(RAGE.releaseShotInput) end
    if FOV_CIRCLE then pcall(function() FOV_CIRCLE:Destroy() end); FOV_CIRCLE = nil end
    if AIM_CIRCLE then pcall(function() AIM_CIRCLE:Destroy() end); AIM_CIRCLE = nil end
    do local rf = FOV_STYLE.ragefov; if rf and rf.root then pcall(function() rf.root:Destroy() end) end; FOV_STYLE.ragefov = nil end
    if RADAR then RADAR.destroy() end
    if VEH then VEH.destroy() end
    if AIMBOT and AIMBOT.rapidRestore then AIMBOT.rapidRestore() end
    if TARGET.RAGE then
        TARGET.RAGE.cache = nil
        TARGET.RAGE.nextShot = 0
        if TARGET.RAGE.glassTries then table.clear(TARGET.RAGE.glassTries) end
    end
    if POTATO.on then potatoRestore() end
    print("[Zex Hub] Unloaded cleanly")
end)
end

-- ============================================================
-- UI TABS
-- ============================================================
local Tabs = {
    Rage = Window:AddTab("RAGE", "flame"),
    Aim = Window:AddTab("Aim", "target"),
    Visuals = Window:AddTab("Visuals", "eye"),
    Player = Window:AddTab("Player", "user"),
    Vehicles = Window:AddTab("Vehicles", "car"),
    World = Window:AddTab("World", "globe"),
    Extra = Window:AddTab("Extra", "zap"),
    AutoExec = Window:AddTab("Auto Execute", "zap"),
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
SilentSec:AddDropdown("SilentPart", { Text = "Aim Part", Values = { "Smart", "Head", "Chest" }, Default = CFG.SilentPart, Callback = function(v) CFG.SilentPart = v; cfgSave() end })
SilentSec:AddSlider("SilentFOV", { Text = "FOV", Default = CFG.SilentFOV, Min = 30, Max = 600, Rounding = 0, Callback = function(v) CFG.SilentFOV = v; cfgSave() end })
SilentSec:AddSlider("SilentPredict", { Text = "Prediction (0 = Auto Ping)", Default = CFG.SilentPredict, Min = 0, Max = 0.45, Rounding = 3, Callback = function(v) CFG.SilentPredict = v; cfgSave() end })
SilentSec:AddToggle("SilentCircle", { Text = "Show FOV Circle", Default = CFG.SilentCircle, Callback = function(v) CFG.SilentCircle = v; cfgSave() end })
SilentSec:AddToggle("TargetHL", { Text = "Target Highlight", Default = CFG.TargetHL, Callback = function(v) CFG.TargetHL = v; cfgSave() end })
SilentSec:AddToggle("PredDotEnabled", { Text = "Draw Prediction Dot", Default = CFG.PredDotEnabled, Callback = function(v) CFG.PredDotEnabled = v; cfgSave() end })
SilentSec:AddToggle("PredHitboxBox", { Text = "Show Active Hitbox", Default = CFG.PredHitboxBox, Callback = function(v) CFG.PredHitboxBox = v; cfgSave() end })
SilentSec:AddToggle("PredLeadLine", { Text = "Prediction Lead Line", Default = CFG.PredLeadLine, Callback = function(v) CFG.PredLeadLine = v; cfgSave() end })
SilentSec:AddSlider("PredDotSize", { Text = "Prediction Dot Size", Default = CFG.PredDotSize, Min = 4, Max = 18, Rounding = 0, Callback = function(v) CFG.PredDotSize = v; cfgSave() end })
SilentSec:AddLabel("Prediction Dot Color"):AddColorPicker("PredDotColor", { Default = CFG.PredDotColor, Title = "Prediction Dot Color", Callback = function(v) CFG.PredDotColor = v; cfgSave() end })
SilentSec:AddLabel("Hitbox Box Color"):AddColorPicker("PredHitboxColor", { Default = CFG.PredHitboxColor, Title = "Hitbox Box Color", Callback = function(v) CFG.PredHitboxColor = v; cfgSave() end })
SilentSec:AddToggle("SilentVisible", { Text = "Visible Only", Default = CFG.SilentVisible, Callback = function(v) CFG.SilentVisible = v; cfgSave() end })
SilentSec:AddToggle("SilentPreferUp", { Text = "Standing Targets First", Default = CFG.SilentPreferUp, Callback = function(v) CFG.SilentPreferUp = v; cfgSave() end })
SilentSec:AddToggle("SilentSAPlayers", { Text = "Players", Default = CFG.SilentSAPlayers, Callback = function(v) CFG.SilentSAPlayers = v; cfgSave() end })
SilentSec:AddToggle("SilentSANpcs", { Text = "NPCs", Default = CFG.SilentSANpcs, Callback = function(v) CFG.SilentSANpcs = v; cfgSave() end })
SilentSec:AddToggle("SilentSACivilians", { Text = "Civilians", Default = CFG.SilentSACivilians, Callback = function(v) CFG.SilentSACivilians = v; cfgSave() end })

-- Auto Shoot (Terdsak)
local AutoAimSec = Tabs.Aim:AddLeftGroupbox("Auto Shoot")
AutoAimSec:AddToggle("AutoShootEnabled", { Text = "Auto Shoot (enemies by role)", Default = CFG.AutoShootEnabled, Callback = function(v) CFG.AutoShootEnabled = v; cfgSave() end })
AutoAimSec:AddDropdown("AutoShootRoles", { Text = "Auto Shoot Roles (none = auto by my role)", Values = { "Criminal", "Police", "Civilian" }, Multi = true, Default = CFG.AutoShootRoles, Callback = roleListCallback("AutoShootRoles") })
AutoAimSec:AddSlider("AutoShootMaxDist", { Text = "Auto Shoot Max Distance", Default = CFG.AutoShootMaxDist, Min = 5, Max = 1000, Rounding = 0, Callback = function(v) CFG.AutoShootMaxDist = v; cfgSave() end })
AutoAimSec:AddToggle("AutoShootUseFOV", { Text = "Use FOV", Default = CFG.AutoShootUseFOV, Callback = function(v) CFG.AutoShootUseFOV = v; cfgSave() end })
AutoAimSec:AddLabel("Keybind"):AddKeyPicker("AutoShootKey", {
    Default = (keyName(CFG.AutoShootKey) ~= "" and keyName(CFG.AutoShootKey)) or "None",
    Text = "Auto Shoot Key",
    ChangedCallback = function(v) local n = keyName(v); CFG.AutoShootKey = (n ~= "" and n) or "None"; cfgSave() end,
})
AutoAimSec:AddLabel("Enemies by role, standing only, within max distance (360 deg unless Use FOV is on).")

-- Kill Aim Section
local AimSec = Tabs.Aim:AddRightGroupbox("Kill Aim")
AimSec:AddToggle("AimBotEnabled", { Text = "Enabled", Default = CFG.AimBotEnabled, Callback = function(v) CFG.AimBotEnabled = v; if v then CFG.SilentEnabled = false; Toggles.SilentEnabled:SetValue(false) end; cfgSave() end })
AimSec:AddDropdown("AimBotMethod", {
    Text = "Method",
    Values = { "Auto", "Mouse", "Camera" },
    Default = CFG.AimBotMethod or "Auto",
    Callback = function(v) if type(v) == "string" and v ~= "" then CFG.AimBotMethod = v; AIMBOT.mouseDead = nil; AIMBOT.mouseVerified = nil; cfgSave() end end,
})
AimSec:AddToggle("AimBotCircle", { Text = "FOV Circle", Default = CFG.AimBotCircle, Callback = function(v) CFG.AimBotCircle = v; cfgSave() end })
AimSec:AddToggle("AimBotVisible", { Text = "Visible Only", Default = CFG.AimBotVisible, Callback = function(v) CFG.AimBotVisible = v; cfgSave() end })
AimSec:AddToggle("AimBotTeam", { Text = "Team Check", Default = CFG.AimBotTeam, Callback = function(v) CFG.AimBotTeam = v; cfgSave() end })
AimSec:AddToggle("AimBotMenuPause", { Text = "Pause in Menu", Default = CFG.AimBotMenuPause, Callback = function(v) CFG.AimBotMenuPause = v; cfgSave() end })
AimSec:AddToggle("AimBotSticky", { Text = "Sticky Target", Default = CFG.AimBotSticky, Callback = function(v) CFG.AimBotSticky = v; cfgSave() end })
AimSec:AddToggle("AimBotCars", { Text = "Car Occupants", Default = CFG.AimBotCars, Callback = function(v) CFG.AimBotCars = v; cfgSave() end })
AimSec:AddToggle("AimBotNpcs", { Text = "NPCs", Default = CFG.AimBotNpcs, Callback = function(v) CFG.AimBotNpcs = v; cfgSave() end })
AimSec:AddToggle("AimBotAutoFire", { Text = "Auto Fire (aim only)", Default = CFG.AimBotAutoFire, Callback = function(v) CFG.AimBotAutoFire = v; cfgSave() end })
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
    Callback = roleListCallback("TargetRoles"),
})
AimSec:AddToggle("IgnoreDowned", {
    Text = "Ignore Downed",
    Default = CFG.IgnoreDowned,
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
GunSec:AddSlider("RapidMult", { Text = "Rapid Fire x", Default = math.clamp(tonumber(CFG.RapidMult) or 2, 1, 4), Min = 1, Max = 4, Rounding = 0, Callback = function(v) CFG.RapidMult = math.clamp(v, 1, 4); AIMBOT.rateApply(); cfgSave() end })
GunSec:AddToggle("FullAutoGuns", { Text = "Full Auto All Guns", Default = CFG.FullAutoGuns, Callback = function(v) CFG.FullAutoGuns = v; AIMBOT.rateApply(); cfgSave() end })
GunSec:AddToggle("InstantReload", { Text = "Instant Reload", Default = CFG.InstantReload, Callback = function(v) CFG.InstantReload = v; AIMBOT.rateApply(); cfgSave() end })
GunSec:AddToggle("InstantHit", { Text = "Instant Hit", Default = CFG.InstantHit, Callback = function(v) CFG.InstantHit = v; AIMBOT.rateApply(); cfgSave() end })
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
EspSec:AddSlider("EspOOFRadius", { Text = "Arrow Radius (px)", Default = CFG.EspOOFRadius, Min = 80, Max = 650, Rounding = 0, Callback = function(v) CFG.EspOOFRadius = v end })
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
    White   = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(235, 235, 235) },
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
FovColorsSec:AddDropdown("FovPreset", { Text = "Preset", Values = { "White", "Cyan", "Emerald", "Crimson", "Violet", "Mono", "Amber" }, Default = 1, Callback = function(v) applyFovPreset(v) end })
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

-- Car Spy
do
    -- ---------- CAR SPY ----------
    -- Read-only overlay for every car in workspace.Cars: owner, who is sitting in it, speed and distance.
    -- It only reads what the car model already exposes (RROwnerId / RRBorrow attributes, seat occupants,
    -- chassis velocity) and sends nothing to the server.
    GENV.__ZEX_CARSPY = (function()
        if GENV.__ZEX_CARSPY and GENV.__ZEX_CARSPY.destroy then pcall(GENV.__ZEX_CARSPY.destroy) end
        if GENV.__ZEX_CARSPY_CONN then pcall(function() GENV.__ZEX_CARSPY_CONN:Disconnect() end); GENV.__ZEX_CARSPY_CONN = nil end
        CFG.CarSpy = CFG.CarSpy == true
        CFG.CarSpyDist = tonumber(CFG.CarSpyDist) or 1500
        if CFG.CarSpyEmpty == nil then CFG.CarSpyEmpty = true end
        if CFG.CarSpyOccupied == nil then CFG.CarSpyOccupied = true end
        if CFG.CarSpyHL == nil then CFG.CarSpyHL = true end
        if CFG.CarSpyLabels == nil then CFG.CarSpyLabels = true end

        local guiParent = uiParent()
        for _, old in ipairs(guiParent:GetChildren()) do
            if old.Name == "ZEX_CARSPY" then pcall(function() old:Destroy() end) end
        end
        local gui = Instance.new("ScreenGui")
        gui.Name = "ZEX_CARSPY"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 998
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.Enabled = false
        gui.Parent = guiParent

        local COL_FREE = Color3.fromRGB(0, 245, 255)
        local COL_BUSY = Color3.fromRGB(255, 170, 60)
        local COL_MINE = Color3.fromRGB(90, 255, 130)
        local names = {}                                  -- [userId] = name, false while the lookup runs
        local seatCache = setmetatable({}, { __mode = "k" })
        local cars, carsAt = {}, 0
        local pool = {}
        local hlMap, hlUsed = {}, {}                      -- [model] = Highlight; one persistent Highlight per car

        local function nameOf(uid)
            uid = tonumber(uid)
            if not uid or uid <= 0 then return nil end
            local pl = Players:GetPlayerByUserId(uid)
            if pl then names[uid] = pl.Name; return pl.Name end
            local cached = names[uid]
            if cached then return cached end
            if cached == nil then
                names[uid] = false
                task.spawn(function()
                    local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(uid) end)
                    names[uid] = (ok and type(n) == "string" and n) or ("id " .. uid)
                end)
            end
            return "..."
        end

        local function seatsOf(model, now)
            local rec = seatCache[model]
            if rec and now - rec.at < 3 then return rec.list end
            local list = {}
            for _, d in ipairs(model:GetDescendants()) do
                if d:IsA("Seat") or d:IsA("VehicleSeat") then list[#list + 1] = d end
            end
            seatCache[model] = { at = now, list = list }
            return list
        end

        local function occupantName(seat)
            local hum = seat.Occupant
            if not hum then return nil end
            local char = hum.Parent
            local pl = char and Players:GetPlayerFromCharacter(char)
            return (pl and pl.Name) or (char and char.Name) or "?"
        end

        local function refreshCars(now)
            if now - carsAt < 0.25 then return end
            carsAt = now
            table.clear(cars)
            local folder = Workspace:FindFirstChild("Cars")
            if not folder then return end
            for _, m in ipairs(folder:GetChildren()) do
                if m:IsA("Model") then
                    local part = m.PrimaryPart or m:FindFirstChild("Chassis")
                    if part and part:IsA("BasePart") then cars[#cars + 1] = { model = m, part = part } end
                end
            end
        end

        local function collect(camPos, now)
            refreshCars(now)
            local out = {}
            local maxD = tonumber(CFG.CarSpyDist) or 0
            local myId = LocalPlayer.UserId
            for _, c in ipairs(cars) do
                local m, part = c.model, c.part
                if m.Parent and part.Parent then
                    local pos = part.Position
                    local dist = (pos - camPos).Magnitude
                    if maxD <= 0 or dist <= maxD then
                        local driver, riders = nil, 0
                        for _, seat in ipairs(seatsOf(m, now)) do
                            local who = occupantName(seat)
                            if who then
                                if seat.Name == "DriverSeat" then driver = who else riders = riders + 1 end
                            end
                        end
                        local busy = driver ~= nil or riders > 0
                        if (busy and CFG.CarSpyOccupied) or ((not busy) and CFG.CarSpyEmpty) then
                            local ownerId = tonumber(m:GetAttribute("RROwnerId"))
                            local borrowId = tonumber(m:GetAttribute("RRBorrow"))
                            local mine = ownerId ~= nil and ownerId == myId
                            local speed = part.AssemblyLinearVelocity.Magnitude
                            local l1 = string.format("%s  %dm", tostring(m:GetAttribute("CarKey") or m.Name), math.floor(dist))
                            if speed >= 3 then l1 = l1 .. string.format("  %d st/s", math.floor(speed + 0.5)) end
                            local l2 = "Owner: " .. (mine and "you" or (nameOf(ownerId) or "?"))
                            if borrowId then
                                l2 = l2 .. "  |  Borrow: " .. (borrowId == myId and "you" or (nameOf(borrowId) or "?"))
                            end
                            local l3
                            if driver then
                                l3 = "Driver: " .. driver .. (riders > 0 and ("  +" .. riders) or "")
                            elseif riders > 0 then
                                l3 = "No driver  +" .. riders
                            else
                                l3 = "Empty"
                            end
                            out[#out + 1] = {
                                model = m, pos = pos, dist = dist,
                                text = l1 .. "\n" .. l2 .. "\n" .. l3,
                                color = mine and COL_MINE or (busy and COL_BUSY or COL_FREE),
                            }
                        end
                    end
                end
            end
            return out
        end

        local function getSlot(idx)
            local slot = pool[idx]
            if slot then return slot end
            local holder = Instance.new("Frame")
            holder.Name = "CarSlot_" .. idx
            holder.AnchorPoint = Vector2.new(0.5, 0.5)
            holder.BackgroundTransparency = 1
            holder.Size = UDim2.fromOffset(10, 10)
            holder.Visible = false
            holder.Parent = gui
            local pip = Instance.new("Frame")
            pip.AnchorPoint = Vector2.new(0.5, 0.5)
            pip.Position = UDim2.fromScale(0.5, 0.5)
            pip.Size = UDim2.fromOffset(6, 6)
            pip.BorderSizePixel = 0
            pip.Parent = holder
            local pc = Instance.new("UICorner")
            pc.CornerRadius = UDim.new(1, 0)
            pc.Parent = pip
            local tl = Instance.new("TextLabel")
            tl.AnchorPoint = Vector2.new(0.5, 1)
            tl.Position = UDim2.new(0.5, 0, 0.5, -6)
            tl.Size = UDim2.fromOffset(240, 44)
            tl.BackgroundTransparency = 1
            tl.Font = Enum.Font.GothamBold
            tl.TextSize = 11
            tl.TextStrokeTransparency = 0.25
            tl.TextStrokeColor3 = Color3.fromRGB(8, 10, 14)
            tl.Parent = holder
            slot = { holder = holder, pip = pip, tl = tl }
            pool[idx] = slot
            return slot
        end

        local function hideFrom(first)
            for i = first, #pool do
                local s = pool[i]
                if s.holder.Visible then s.holder.Visible = false end
            end
        end

        -- One Highlight per car, created once and only toggled afterwards (creating or re-adorning one costs
        -- a frame spike). At most one is created per frame so switching Car Spy on never stalls.
        local function applyHighlights(list)
            table.clear(hlUsed)
            local created = false
            if CFG.CarSpyHL then
                for i = 1, #list do
                    local c = list[i]
                    local hl = hlMap[c.model]
                    if not (hl and hl.Parent) then
                        hl = nil
                        if not created then
                            created = true
                            hl = Instance.new("Highlight")
                            hl.Name = "ZEX_CarHL"
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.FillTransparency = 0.6
                            hl.OutlineTransparency = 0
                            hl.FillColor = c.color
                            hl.OutlineColor = c.color
                            hl.Adornee = c.model
                            hl.Parent = Workspace
                            hlMap[c.model] = hl
                        end
                    end
                    if hl then
                        hlUsed[hl] = true
                        if hl.FillColor ~= c.color then hl.FillColor = c.color; hl.OutlineColor = c.color end
                        if not hl.Enabled then hl.Enabled = true end
                    end
                end
            end
            for model, hl in pairs(hlMap) do
                if not (hl.Parent and model.Parent) then
                    pcall(function() hl:Destroy() end)
                    hlMap[model] = nil
                elseif not hlUsed[hl] and hl.Enabled then
                    hl.Enabled = false
                end
            end
        end

        local function step()
            if not CFG.CarSpy then
                if gui.Enabled then hideFrom(1); gui.Enabled = false end
                if next(hlMap) then applyHighlights({}) end
                return
            end
            local cam = currentCamera()
            if not cam then hideFrom(1); return end
            local list = collect(cam.CFrame.Position, os.clock())
            applyHighlights(list)
            if not CFG.CarSpyLabels then
                if gui.Enabled then hideFrom(1); gui.Enabled = false end
                return
            end
            if not gui.Enabled then gui.Enabled = true end
            local shown = 0
            for i = 1, #list do
                local c = list[i]
                local sp, on = cam:WorldToViewportPoint(c.pos + Vector3.new(0, 4, 0))
                if on and sp.Z > 0.2 then
                    shown = shown + 1
                    local slot = getSlot(shown)
                    slot.holder.Position = UDim2.fromOffset(math.floor(sp.X + 0.5), math.floor(sp.Y + 0.5))
                    if slot.tl.Text ~= c.text then slot.tl.Text = c.text end
                    if slot.tl.TextColor3 ~= c.color then slot.tl.TextColor3 = c.color end
                    if slot.pip.BackgroundColor3 ~= c.color then slot.pip.BackgroundColor3 = c.color end
                    if not slot.holder.Visible then slot.holder.Visible = true end
                end
            end
            hideFrom(shown + 1)
        end

        GENV.__ZEX_CARSPY_CONN = RunService.RenderStepped:Connect(step)

        local function destroy()
            if GENV.__ZEX_CARSPY_CONN then pcall(function() GENV.__ZEX_CARSPY_CONN:Disconnect() end); GENV.__ZEX_CARSPY_CONN = nil end
            pcall(function() gui:Destroy() end)
            for model, hl in pairs(hlMap) do pcall(function() hl:Destroy() end); hlMap[model] = nil end
        end

        return {
            destroy = destroy,
            step = step,
            dump = function() return collect(currentCamera().CFrame.Position, os.clock()) end,
            slots = function() return pool end,
            highlights = function() return hlMap end,
        }
    end)()
    -- ---------- END CAR SPY ----------

    local CarSpySec = Tabs.Visuals:AddLeftGroupbox("Car Spy")
    CarSpySec:AddToggle("CarSpy", { Text = "Car Spy", Default = CFG.CarSpy, Callback = function(v) CFG.CarSpy = v; cfgSave() end })
    CarSpySec:AddToggle("CarSpyHL", { Text = "Car Highlight", Default = CFG.CarSpyHL, Callback = function(v) CFG.CarSpyHL = v; cfgSave() end })
    CarSpySec:AddToggle("CarSpyLabels", { Text = "Car Labels", Default = CFG.CarSpyLabels, Callback = function(v) CFG.CarSpyLabels = v; cfgSave() end })
    CarSpySec:AddToggle("CarSpyEmpty", { Text = "Show Empty Cars", Default = CFG.CarSpyEmpty, Callback = function(v) CFG.CarSpyEmpty = v; cfgSave() end })
    CarSpySec:AddToggle("CarSpyOccupied", { Text = "Show Occupied Cars", Default = CFG.CarSpyOccupied, Callback = function(v) CFG.CarSpyOccupied = v; cfgSave() end })
    CarSpySec:AddSlider("CarSpyDist", { Text = "Max Distance (0 = inf)", Default = CFG.CarSpyDist, Min = 0, Max = 3000, Rounding = 0, Callback = function(v) CFG.CarSpyDist = v; cfgSave() end })
end

-- ============================================================
-- PLAYER TAB
-- ============================================================
local MoveSec = Tabs.Player:AddLeftGroupbox("Movement")
MoveSec:AddToggle("WalkSpeedEnabled", { Text = "WalkSpeed", Default = CFG.WalkSpeedEnabled, Callback = function(v) CFG.WalkSpeedEnabled = v; cfgSave() end })
MoveSec:AddSlider("WalkSpeed", { Text = "Extra Speed", Default = CFG.WalkSpeed, Min = 0, Max = 6, Rounding = 1, Callback = function(v) CFG.WalkSpeed = v; cfgSave() end })
MoveSec:AddToggle("AntiRagdoll", { Text = "Anti Ragdoll", Default = CFG.AntiRagdoll, Callback = function(v) CFG.AntiRagdoll = v; cfgSave() end })
do
    -- No Clip state is kept on GENV so a re-execution can put collision back
    -- before the new script takes over. Only parts that were colliding are
    -- touched, and their original CanCollide is stored for restore.
    local prev = GENV.__ZEX_NOCLIP
    if prev then
        if prev.conn then pcall(function() prev.conn:Disconnect() end) end
        if type(prev.restore) == "function" then pcall(prev.restore) end
    end
    if GENV.__ZEX_NOCLIP_CONN then pcall(function() GENV.__ZEX_NOCLIP_CONN:Disconnect() end) end

    local NOCLIP = { conn = nil, touched = setmetatable({}, { __mode = "k" }) }

    -- The game itself leaves limbs and Head non-colliding on every character;
    -- only the trunk parts carry collision. Restoring those also repairs a
    -- character left in the old no-clip state where every part stayed false.
    local function noclipRestore()
        for part, old in pairs(NOCLIP.touched) do
            if part and part.Parent then
                pcall(function() part.CanCollide = old end)
            end
        end
        table.clear(NOCLIP.touched)
        local char = LocalPlayer.Character
        if char then
            for _, name in ipairs({ "UpperTorso", "LowerTorso", "HumanoidRootPart", "Torso" }) do
                local part = char:FindFirstChild(name)
                if part and part:IsA("BasePart") and not part.CanCollide then
                    pcall(function() part.CanCollide = true end)
                end
            end
        end
    end

    local function noclipApply()
        local char = LocalPlayer.Character
        if not char then return end
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then
                NOCLIP.touched[p] = true
                p.CanCollide = false
            end
        end
    end

    local function noclipSet(on)
        CFG.NoClipPlayer = on == true
        if CFG.NoClipPlayer then
            noclipApply()
        else
            noclipRestore()
        end
    end
    NOCLIP.set = noclipSet
    NOCLIP.restore = noclipRestore

    local NoClipSec = Tabs.Player:AddRightGroupbox("No Clip")
    NoClipSec:AddToggle("NoClipPlayer", {
        Text = "No Clip (RISKY)",
        Default = CFG.NoClipPlayer,
        Callback = function(v)
            noclipSet(v)
            cfgSave()
        end,
    })

    NOCLIP.conn = RunService.Stepped:Connect(function()
        if CFG.NoClipPlayer then
            noclipApply()
        elseif next(NOCLIP.touched) ~= nil then
            noclipRestore()
        end
    end)
    GENV.__ZEX_NOCLIP = NOCLIP
    GENV.__ZEX_NOCLIP_CONN = NOCLIP.conn
    if CFG.NoClipPlayer then noclipApply() else noclipRestore() end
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
VehSec:AddSlider("VehLaunch", { Text = "Boost Launch (g)", Default = CFG.VehLaunch, Min = 0, Max = 3, Rounding = 1, Callback = function(v) CFG.VehLaunch = v end })
VehSec:AddSlider("VehExtraSpeed", { Text = "Extra Speed", Default = CFG.VehExtraSpeed, Min = 0, Max = 60, Rounding = 0, Callback = function(v) CFG.VehExtraSpeed = v end })
VehSec:AddToggle("VehHandling", { Text = "Better Car Handling", Default = CFG.VehHandling, Callback = function(v) CFG.VehHandling = v end })
VehSec:AddSlider("VehSpeedMult", { Text = "Car Speed x ", Default = CFG.VehSpeedMult, Min = 1, Max = 10, Rounding = 1, Callback = function(v) CFG.VehSpeedMult = v end })
VehSec:AddSlider("VehGrip", { Text = "Car Grip x", Default = CFG.VehGrip, Min = 1, Max = 8, Rounding = 1, Callback = function(v) CFG.VehGrip = v end })
VehSec:AddToggle("VehFastReverse", { Text = "Fast Reverse", Default = CFG.VehFastReverse, Callback = function(v) CFG.VehFastReverse = v end })
VehSec:AddToggle("VehSafeExit", { Text = "Safe Car Exit", Default = CFG.VehSafeExit, Callback = function(v) CFG.VehSafeExit = v end })
if VEH.flyAvailable then
    local VehFlySec = Tabs.Vehicles:AddRightGroupbox("Car Fly")
    VehFlySec:AddToggle("VehFly", { Text = "Car Fly", Default = CFG.VehFly, Callback = function(v) CFG.VehFly = v; cfgSave(); if v then pcall(function() Library:Notify({ Title = "Car Fly", Description = "In a car: the car flies where the camera looks. W/S/A/D move, no key hovers.", Time = 4 }) end) end end })
    VehFlySec:AddToggle("VehFlyNoclip", { Text = "No-Clip (through walls)", Default = CFG.VehFlyNoclip, Callback = function(v) CFG.VehFlyNoclip = v; cfgSave() end })
    VehFlySec:AddSlider("VehFlySpeed", { Text = "Air Speed", Default = CFG.VehFlySpeed, Min = 10, Max = 400, Rounding = 0, Callback = function(v) CFG.VehFlySpeed = v; cfgSave() end })
    VehFlySec:AddSlider("VehFlyAccel", { Text = "Acceleration", Default = CFG.VehFlyAccel, Min = 0.5, Max = 12, Rounding = 1, Callback = function(v) CFG.VehFlyAccel = v; cfgSave() end })
end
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
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LootMod
do
    local ok, mod = pcall(function()
        return require(RS:WaitForChild("RobRushCharacter", 8):WaitForChild("Loot", 8))
    end)
    if ok and type(mod) == "table" then LootMod = mod end
end

local RARITY_COLORS = (LootMod and LootMod.RARITY_COLORS) or {
    [1] = Color3.fromRGB(210, 216, 226), -- Common
    [2] = Color3.fromRGB(95, 235, 140),  -- Uncommon
    [3] = Color3.fromRGB(70, 175, 255),  -- Rare
    [4] = Color3.fromRGB(195, 110, 255), -- Epic
    [5] = Color3.fromRGB(255, 200, 50),  -- Legendary
    [6] = Color3.fromRGB(245, 70, 75),   -- Mythic
}

local HIDE_KINDS = {
    door = true, hide = true, bollard = true, keypad = true, alarm = true,
    bell = true, parking = true, ladder = true, seat = true, light = true,
}

local BLOCK_OBJECT = {
    ["door"] = true, ["gate"] = true, ["land plot"] = true, ["black market"] = true,
    ["gold shop"] = true, ["your vehicle"] = true, ["passenger"] = true,
    ["longhorn van"] = true, ["spark"] = true, ["wardrobe"] = true, ["garage"] = true,
}

local BLOCK_ACTION = {
    ["get in"] = true, ["get out"] = true, ["close"] = true, ["open door"] = true,
    ["repair"] = true, ["modification"] = true, ["place cargo"] = true,
    ["confiscate contents"] = true, ["stash cash"] = true, ["sit"] = true,
    ["lock"] = true, ["unlock"] = true, ["arrest"] = true, ["revive"] = true,
    ["carry"] = true, ["buy"] = true, ["sell"] = true, ["equip"] = true,
}

local KIND_FALLBACK = {
    container = "furniture",
    safe = "safe",
    bankcell = "bank_cell",
    atm = "atm",
    bank = "bank_cash",
    vault = "bank_cash",
    breakable = "vase",
}

local function resolveNode(kit)
    if not (LootMod and LootMod.NODES) or type(kit) ~= "string" or kit == "" then return nil end
    local s = kit:lower():gsub("[^%w]", "")
    s = s:gsub("^lootnode", ""):gsub("^lootobject", ""):gsub("^lootobj", "")
         :gsub("^container", ""):gsub("^editor", ""):gsub("^loot", "")
    local best, bestScore = nil, 0
    for key in pairs(LootMod.NODES) do
        local kn = key:lower():gsub("[^%w]", "")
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

local EST_CACHE = {}
local function estimateNode(kit, kind)
    if not (LootMod and LootMod.NODES) then return nil end
    local cacheKey = tostring(kit or "") .. "|" .. tostring(kind or "")
    local cached = EST_CACHE[cacheKey]
    if cached ~= nil then return cached or nil end

    local key = resolveNode(kit)
    if not (key and LootMod.NODES[key]) then
        key = KIND_FALLBACK[tostring(kind or ""):lower()]
    end
    local node = key and LootMod.NODES[key]
    if not (node and (node.items or node.cash)) then
        EST_CACHE[cacheKey] = false
        return nil
    end

    local rolls = node.rolls and ((node.rolls[1] + node.rolls[2]) * 0.5) or 1
    local total, ev, maxRarity = 0, 0, 1
    if node.items and LootMod.ITEMS then
        for _, w in pairs(node.items) do total = total + w end
        if total > 0 then
            for id, w in pairs(node.items) do
                local def = LootMod.ITEMS[id]
                if def then
                    local p = w / total
                    ev = ev + p * (tonumber(def.value) or 0)
                    local r = tonumber(def.rarity) or 1
                    if r > maxRarity then maxRarity = r end
                end
            end
        end
    end
    ev = ev * rolls
    if node.cash then
        ev = ev + ((node.cash[1] + node.cash[2]) * 0.5) * rolls
    end

    local tier = maxRarity
    if not node.items then
        if ev >= 5000 then tier = 5
        elseif ev >= 1500 then tier = 4
        elseif ev >= 500 then tier = 3
        elseif ev >= 200 then tier = 2
        else tier = 1 end
    end

    local est = { name = node.name or key, ev = ev, rarity = math.clamp(tier, 1, 6) }
    EST_CACHE[cacheKey] = est
    return est
end

local function decodeItem(inst)
    local itemId = inst:GetAttribute("Item")
    if type(itemId) ~= "string" or itemId == "" then return nil end
    local count = tonumber(inst:GetAttribute("Count")) or 1
    local def = LootMod and LootMod.ITEMS and LootMod.ITEMS[itemId]
    local price = 0
    if LootMod and type(LootMod.sellPrice) == "function" then
        local ok, p = pcall(LootMod.sellPrice, itemId)
        if ok and type(p) == "number" then price = p end
    elseif def and type(def.value) == "number" then
        price = def.value
    end
    local name = (def and (def.name or def.displayName)) or itemId
    local rarity = (def and tonumber(def.rarity)) or 1
    return tostring(name), price * count, count, math.clamp(rarity, 1, 6)
end

local function formatMoney(n)
    if not n or n <= 0 then return "" end
    if n >= 1e6 then return string.format("$%.1fM", n / 1e6) end
    if n >= 1e3 then return string.format("$%.1fk", n / 1e3) end
    return string.format("$%d", math.floor(n + 0.5))
end

local function isComputerText(s)
    if type(s) ~= "string" or s == "" then return false end
    local l = s:lower()
    if l:find("computer", 1, true)
        or l:find("laptop", 1, true)
        or l:find("terminal", 1, true)
        or l:find("mainframe", 1, true)
        or l:find("workstation", 1, true)
        or l:find("server", 1, true)
        or l:find("console", 1, true)
        or l:find("cyber", 1, true)
        or l:find("hack", 1, true)
        or l:find("decrypt", 1, true)
        or l:find("breach", 1, true)
        or l:find("%f[%w]pc%f[%W]") ~= nil then
        return true
    end
    return false
end

local function isHackAction(act)
    if type(act) ~= "string" or act == "" then return false end
    local l = act:lower()
    return l:find("hack", 1, true) ~= nil
        or l:find("decrypt", 1, true) ~= nil
        or l:find("override", 1, true) ~= nil
        or l:find("breach", 1, true) ~= nil
        or l:find("login", 1, true) ~= nil
        or l:find("download", 1, true) ~= nil
        or l:find("upload", 1, true) ~= nil
        or l:find("terminal", 1, true) ~= nil
        or l:find("access", 1, true) ~= nil
end

local function findAnchorPart(inst)
    if not inst then return nil end
    if inst:IsA("Attachment") then
        local p = inst.Parent
        return (p and p:IsA("BasePart")) and p or nil
    end
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") then
        local hb = inst:FindFirstChild("Hitbox", true)
        if hb and hb:IsA("BasePart") then return hb end
        if inst.PrimaryPart then return inst.PrimaryPart end
        return inst:FindFirstChildWhichIsA("BasePart", true)
    end
    local p = inst.Parent
    if p and p:IsA("Attachment") and p.Parent and p.Parent:IsA("BasePart") then
        return p.Parent
    end
    if p and p:IsA("BasePart") then return p end
    if p and p:IsA("Model") then return findAnchorPart(p) end
    return inst:FindFirstAncestorWhichIsA("BasePart")
end

local function attrUp(inst, attrName)
    local cur = inst
    for _ = 1, 5 do
        if not cur or cur == WS then break end
        local v = cur:GetAttribute(attrName)
        if v ~= nil then return v end
        cur = cur.Parent
    end
    return nil
end

-- Live container contents cache (populated whenever Inventory pushes container contents)
local SEEN_CONTAINERS = setmetatable({}, { __mode = "k" })
local function decodeContainerPayload(str)
    if not (LootMod and type(LootMod.decode) == "function" and type(str) == "string") then return nil end
    local ok, cells, n, counts = pcall(LootMod.decode, str)
    if not ok or type(cells) ~= "table" then return nil end
    local val, best = 0, 1
    for i = 1, (tonumber(n) or #cells) do
        local id = cells[i]
        if type(id) == "string" and id ~= "" then
            local cnt = (type(counts) == "table" and tonumber(counts[i])) or 1
            local def = LootMod.ITEMS and LootMod.ITEMS[id]
            if def then
                val = val + (tonumber(def.value) or 0) * cnt
                local r = tonumber(def.rarity) or 1
                if r > best then best = r end
            end
        end
    end
    return { value = val, rarity = math.clamp(best, 1, 6) }
end

function LootESP.attach(ctx)
    if GENV.__ZEX_LOOT and GENV.__ZEX_LOOT.destroy then
        pcall(GENV.__ZEX_LOOT.destroy)
    end

    local Tabs = ctx.Tabs
    local CFG = ctx.CFG
    local Library = ctx.Library
    local LocalPlayer = ctx.LocalPlayer or Players.LocalPlayer

    CFG.LootEspEnabled = CFG.LootEspEnabled == true
    CFG.LootEspDist = tonumber(CFG.LootEspDist) or 600
    CFG.LootMinPrice = tonumber(CFG.LootMinPrice) or 0
    CFG.LootMaxLabels = tonumber(CFG.LootMaxLabels) or 45
    if CFG.LootShowComputers == nil then CFG.LootShowComputers = true end
    if CFG.LootShowContainers == nil then CFG.LootShowContainers = true end
    if CFG.LootShowItems == nil then CFG.LootShowItems = true end
    if CFG.LootShowEmpty == nil then CFG.LootShowEmpty = false end
    if typeof(CFG.LootComputerColor) ~= "Color3" then
        CFG.LootComputerColor = Color3.fromRGB(0, 245, 255)
    end

    local guiParent = uiParent()
    for _, old in ipairs(guiParent:GetChildren()) do
        if (old:IsA("ScreenGui") or old:IsA("Folder")) and old.Name == "ZEX_LOOT_ESP" then
            pcall(function() old:Destroy() end)
        end
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "ZEX_LOOT_ESP"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Enabled = false
    gui.Parent = guiParent

    local itemsMap = {}   -- [Instance] = BasePart anchor
    local promptsMap = {} -- [ProximityPrompt] = BasePart anchor
    local compNodes = {}  -- [Instance] = BasePart anchor (ClickDetector or Kind/RRHack computer nodes without prompt)
    local conns = {}
    local labelPool = {}
    local activeCount = 0
    local sortedCache = {}
    local lastSortAt = 0

    local function isPlayerOrVehicle(inst)
        local model = inst:FindFirstAncestorOfClass("Model")
        if not model then return false end
        if Players:GetPlayerFromCharacter(model) then return true end
        local npcFolder = WS:FindFirstChild("RRNpcs")
        if npcFolder and model:IsDescendantOf(npcFolder) then return true end
        if model:FindFirstChild("DriveSeat", true) or model:FindFirstChild("RRGetOut", true) or model:FindFirstChildWhichIsA("VehicleSeat", true) then
            -- Allow trunk/cargo loot prompts only if explicitly tagged RRLoot
            return true
        end
        return false
    end

    local function registerInst(inst)
        if not inst then return end
        if inst:IsA("ProximityPrompt") then
            if inst.Name == "RRGetOut" then return end
            local anchor = findAnchorPart(inst)
            if anchor then
                promptsMap[inst] = anchor
            end
            return
        end
        if inst:IsA("ClickDetector") then
            local p = inst.Parent
            local m = inst:FindFirstAncestorOfClass("Model")
            if (p and isComputerText(p.Name)) or (m and isComputerText(m.Name)) or isComputerText(tostring(attrUp(inst, "Kind") or "")) then
                local anchor = findAnchorPart(inst)
                if anchor then compNodes[inst] = anchor end
            end
            return
        end
        local n = inst.Name
        if n == "RRPlacedItem" or n == "RRDroppedItem" or (inst:IsA("BasePart") and type(inst:GetAttribute("Item")) == "string") then
            local anchor = findAnchorPart(inst)
            if anchor then
                itemsMap[inst] = anchor
            end
            return
        end
        if inst:IsA("Model") or inst:IsA("BasePart") then
            local kind = inst:GetAttribute("Kind")
            local kit = inst:GetAttribute("Kit")
            if inst:GetAttribute("RRHack") ~= nil or inst:GetAttribute("Hackable") == true
                or (kind ~= nil and isComputerText(tostring(kind)))
                or (kit ~= nil and isComputerText(tostring(kit))) then
                local anchor = findAnchorPart(inst)
                if anchor then compNodes[inst] = anchor end
            end
        end
    end

    local function unregisterInst(inst)
        itemsMap[inst] = nil
        promptsMap[inst] = nil
        compNodes[inst] = nil
    end

    local function rescanAll()
        table.clear(itemsMap)
        table.clear(promptsMap)
        table.clear(compNodes)
        for _, inst in ipairs(WS:GetDescendants()) do
            registerInst(inst)
        end
        lastSortAt = 0
    end

    rescanAll()
    conns[#conns + 1] = WS.DescendantAdded:Connect(registerInst)
    conns[#conns + 1] = WS.DescendantRemoving:Connect(unregisterInst)

    -- Hook live container content updates
    pcall(function()
        local folder = RS:FindFirstChild("RobRushCharacter")
        local inv = folder and folder:FindFirstChild("Inventory")
        if inv and inv:IsA("RemoteEvent") then
            conns[#conns + 1] = inv.OnClientEvent:Connect(function(action, node, _meta, payload)
                if action == "container" and typeof(node) == "Instance" and type(payload) == "string" then
                    local info = decodeContainerPayload(payload)
                    if info then
                        SEEN_CONTAINERS[node] = info
                        local m = node:FindFirstAncestorOfClass("Model")
                        if m then SEEN_CONTAINERS[m] = info end
                    end
                end
            end)
        end
    end)

    local function getSlot(idx)
        local slot = labelPool[idx]
        if slot then return slot end

        local holder = Instance.new("Frame")
        holder.Name = "LootSlot_" .. idx
        holder.AnchorPoint = Vector2.new(0.5, 0.5)
        holder.BackgroundTransparency = 1
        holder.Size = UDim2.fromOffset(10, 10)
        holder.Visible = false
        holder.Parent = gui

        local pip = Instance.new("Frame")
        pip.Name = "Pip"
        pip.AnchorPoint = Vector2.new(0.5, 0.5)
        pip.Position = UDim2.fromScale(0.5, 0.5)
        pip.Size = UDim2.fromOffset(6, 6)
        pip.BorderSizePixel = 0
        pip.BackgroundColor3 = Color3.fromRGB(0, 245, 255)
        pip.Parent = holder
        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(1, 0)
        pc.Parent = pip
        local ps = Instance.new("UIStroke")
        ps.Thickness = 1.2
        ps.Color = Color3.fromRGB(8, 10, 14)
        ps.Transparency = 0.15
        ps.Parent = pip

        local tl = Instance.new("TextLabel")
        tl.Name = "Label"
        tl.AnchorPoint = Vector2.new(0.5, 1)
        tl.Position = UDim2.new(0.5, 0, 0.5, -6)
        tl.Size = UDim2.fromOffset(220, 28)
        tl.BackgroundTransparency = 1
        tl.Font = Enum.Font.GothamBold
        tl.TextSize = 11
        tl.TextStrokeTransparency = 0.25
        tl.TextStrokeColor3 = Color3.fromRGB(8, 10, 14)
        tl.TextColor3 = Color3.new(1, 1, 1)
        tl.Parent = holder

        slot = { holder = holder, pip = pip, tl = tl }
        labelPool[idx] = slot
        return slot
    end

    local function hideAllSlots()
        for i = 1, math.max(activeCount, #labelPool) do
            local s = labelPool[i]
            if s and s.holder.Visible then s.holder.Visible = false end
        end
        activeCount = 0
    end

    local function buildCandidates(camPos, nowSrv)
        local list = {}
        local usedAnchors = {}
        local maxDist = tonumber(CFG.LootEspDist) or 600
        local minPrice = tonumber(CFG.LootMinPrice) or 0
        local wantComp = CFG.LootShowComputers ~= false
        local wantCont = CFG.LootShowContainers ~= false
        local wantItems = CFG.LootShowItems ~= false
        local wantEmpty = CFG.LootShowEmpty == true

        -- 1. Interactive Prompts (Hackable Computers, Terminals, Safes, ATMs, Vaults, Containers, Dropped Prompts)
        for prompt, anchor in pairs(promptsMap) do
            if not (prompt.Parent and anchor and anchor.Parent) then
                promptsMap[prompt] = nil
            else
                local pos = (prompt.Parent:IsA("Attachment") and prompt.Parent.WorldPosition) or anchor.Position
                local dist = (pos - camPos).Magnitude
                if maxDist <= 0 or dist <= maxDist then
                    local actRaw = tostring(prompt.ActionText or "")
                    local objRaw = tostring(prompt.ObjectText or "")
                    local actLow = actRaw:lower()
                    local objLow = objRaw:lower()

                    if not BLOCK_OBJECT[objLow] and not BLOCK_ACTION[actLow] then
                        local model = anchor:FindFirstAncestorOfClass("Model")
                        local isPlrChar = model and (Players:GetPlayerFromCharacter(model) ~= nil)
                        if not isPlrChar then
                        local kind = tostring(attrUp(prompt, "Kind") or "")
                        local kit = tostring(attrUp(prompt, "Kit") or "")
                        local kindLow = kind:lower()
                        local modelName = model and model.Name or anchor.Name

                        local isComp = isHackAction(actRaw)
                            or isComputerText(objRaw)
                            or isComputerText(kind)
                            or isComputerText(kit)
                            or (not HIDE_KINDS[kindLow] and isComputerText(modelName) and (prompt.Name == "RRLootPrompt" or actRaw ~= ""))

                        local isDropped = (anchor.Name == "RRDroppedItem" or anchor.Name == "RRPlacedItem")
                        local isLootPrompt = (prompt.Name == "RRLootPrompt")
                            or (prompt:GetAttribute("RRLoot") == true)
                            or (kind ~= "" and not HIDE_KINDS[kindLow])

                        if isDropped and isLootPrompt then
                            -- Handled cleanly by itemsMap if it carries an Item attribute; fallback here if prompt-only drop
                            if type(anchor:GetAttribute("Item")) ~= "string" and wantItems and prompt.Enabled then
                                usedAnchors[anchor] = true
                                local dName = (objRaw ~= "" and objRaw) or "Dropped Item"
                                list[#list + 1] = {
                                    pos = pos,
                                    dist = dist,
                                    sortKey = dist,
                                    cat = "item",
                                    ready = true,
                                    title = "[DROP] " .. dName,
                                    sub = string.format("%s | %dm", (actRaw ~= "" and actRaw or "Take"), math.floor(dist)),
                                    color = RARITY_COLORS[3] or Color3.fromRGB(70, 175, 255),
                                    pipSz = 5,
                                }
                            end
                        elseif isComp or (isLootPrompt and not isPlayerOrVehicle(anchor)) then
                            local emptyUntil = tonumber(attrUp(prompt, "RREmptyUntil"))
                            local cooling = (emptyUntil ~= nil and emptyUntil > nowSrv)
                            local hackedFlag = (attrUp(prompt, "RRHacked") == true) or (attrUp(prompt, "RRUsed") == true)
                            local ready = prompt.Enabled and (not cooling) and (not hackedFlag) and (actLow ~= "empty")

                            if ready or wantEmpty then
                                if isComp and wantComp then
                                    usedAnchors[anchor] = true
                                    if model then usedAnchors[model] = true end
                                    local dispName = (objRaw ~= "" and objRaw)
                                        or (kit ~= "" and kit)
                                        or (model and model.Name ~= "" and model.Name)
                                        or "Computer"
                                    local status = ready and (actRaw ~= "" and actRaw:upper() or "HACK") or "COOLDOWN"
                                    local hold = tonumber(prompt.HoldDuration) or 0
                                    local holdTxt = (ready and hold > 0) and string.format(" (%.1fs)", hold) or ""
                                    local col = ready and (CFG.LootComputerColor or Color3.fromRGB(0, 245, 255)) or Color3.fromRGB(130, 138, 148)
                                    list[#list + 1] = {
                                        pos = pos,
                                        dist = dist,
                                        sortKey = dist * 0.45, -- Priority boost so hackable computers always stay visible
                                        cat = "computer",
                                        ready = ready,
                                        title = string.format("[PC] %s", dispName),
                                        sub = string.format("%s%s | %dm", status, holdTxt, math.floor(dist)),
                                        color = col,
                                        pipSz = ready and 8 or 5,
                                    }
                                elseif (not isComp) and wantCont then
                                    local seenInfo = SEEN_CONTAINERS[anchor] or (model and SEEN_CONTAINERS[model])
                                    local est = estimateNode(kit, kind)
                                    local val = (seenInfo and seenInfo.value) or (est and est.ev) or 0
                                    local rar = (seenInfo and seenInfo.rarity) or (est and est.rarity) or 2
                                    if val >= minPrice or minPrice <= 0 then
                                        usedAnchors[anchor] = true
                                        if model then usedAnchors[model] = true end
                                        local dispName = (objRaw ~= "" and objRaw)
                                            or (est and est.name)
                                            or (kit ~= "" and kit)
                                            or (kind ~= "" and kind)
                                            or "Loot"
                                        local valTxt = formatMoney(val)
                                        local actTxt = ready and (actRaw ~= "" and actRaw:upper() or "ROB") or "EMPTY"
                                        local subParts = {}
                                        if valTxt ~= "" then subParts[#subParts + 1] = valTxt end
                                        subParts[#subParts + 1] = actTxt
                                        subParts[#subParts + 1] = string.format("%dm", math.floor(dist))
                                        local col = ready and (RARITY_COLORS[rar] or Color3.fromRGB(95, 235, 140)) or Color3.fromRGB(130, 135, 145)
                                        list[#list + 1] = {
                                            pos = pos,
                                            dist = dist,
                                            sortKey = dist,
                                            cat = "container",
                                            ready = ready,
                                            title = dispName,
                                            sub = table.concat(subParts, " | "),
                                            color = col,
                                            pipSz = 5,
                                        }
                                    end
                                end
                            end
                        end
                        end
                    end
                end
            end
        end

        -- 1b. Attribute / ClickDetector Hackable Computers (when prompt attaches dynamically or uses ClickDetector)
        if wantComp then
            for node, anchor in pairs(compNodes) do
                if not (node.Parent and anchor and anchor.Parent) then
                    compNodes[node] = nil
                elseif not usedAnchors[anchor] then
                    local model = anchor:FindFirstAncestorOfClass("Model")
                    if not (model and (usedAnchors[model] or Players:GetPlayerFromCharacter(model))) then
                        local pos = anchor.Position
                        local dist = (pos - camPos).Magnitude
                        if maxDist <= 0 or dist <= maxDist then
                            local emptyUntil = tonumber(attrUp(node, "RREmptyUntil"))
                            local cooling = (emptyUntil ~= nil and emptyUntil > nowSrv)
                            local hackedFlag = (attrUp(node, "RRHacked") == true) or (attrUp(node, "RRUsed") == true)
                            local ready = (not cooling) and (not hackedFlag)
                            if ready or wantEmpty then
                                usedAnchors[anchor] = true
                                if model then usedAnchors[model] = true end
                                local kit = tostring(attrUp(node, "Kit") or "")
                                local dispName = (kit ~= "" and kit) or (model and model.Name) or anchor.Name or "Terminal"
                                local col = ready and (CFG.LootComputerColor or Color3.fromRGB(0, 245, 255)) or Color3.fromRGB(130, 138, 148)
                                list[#list + 1] = {
                                    pos = pos,
                                    dist = dist,
                                    sortKey = dist * 0.45,
                                    cat = "computer",
                                    ready = ready,
                                    title = string.format("[PC] %s", dispName),
                                    sub = string.format("%s | %dm", ready and "HACK" or "COOLDOWN", math.floor(dist)),
                                    color = col,
                                    pipSz = ready and 8 or 5,
                                }
                            end
                        end
                    end
                end
            end
        end

        -- 2. Placed & Dropped World Items anywhere in Workspace hierarchy (RRPlacedItem / RRDroppedItem)
        if wantItems then
            for inst, anchor in pairs(itemsMap) do
                if not (inst.Parent and anchor and anchor.Parent) then
                    itemsMap[inst] = nil
                elseif not usedAnchors[anchor] then
                    local pos = anchor.Position
                    local dist = (pos - camPos).Magnitude
                    if maxDist <= 0 or dist <= maxDist then
                        local name, total, count, rarity = decodeItem(inst)
                        if not name and inst ~= anchor then
                            name, total, count, rarity = decodeItem(anchor)
                        end
                        if name and total >= minPrice then
                            local qty = (count and count > 1) and (" x" .. tostring(count)) or ""
                            local prefix = (inst.Name == "RRDroppedItem") and "[DROP] " or ""
                            local valTxt = formatMoney(total)
                            local sub = (valTxt ~= "") and string.format("%s | %dm", valTxt, math.floor(dist)) or string.format("%dm", math.floor(dist))
                            list[#list + 1] = {
                                pos = pos,
                                dist = dist,
                                sortKey = dist,
                                cat = "item",
                                ready = true,
                                title = prefix .. name .. qty,
                                sub = sub,
                                color = RARITY_COLORS[rarity] or RARITY_COLORS[1],
                                pipSz = 5,
                            }
                        end
                    end
                end
            end
        end

        table.sort(list, function(a, b)
            return a.sortKey < b.sortKey
        end)
        return list
    end

    local function renderStep()
        if not CFG.LootEspEnabled then
            if gui.Enabled then
                hideAllSlots()
                gui.Enabled = false
            end
            return
        end
        local cam = WS.CurrentCamera
        if not cam then
            hideAllSlots()
            return
        end
        if not gui.Enabled then gui.Enabled = true end

        local now = os.clock()
        if now - lastSortAt >= 0.22 then
            lastSortAt = now
            local char = LocalPlayer and LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local refPos = (hrp and hrp.Position) or cam.CFrame.Position
            sortedCache = buildCandidates(refPos, WS:GetServerTimeNow())
        end

        local cap = math.clamp(tonumber(CFG.LootMaxLabels) or 45, 10, 120)
        local shown = 0
        for i = 1, #sortedCache do
            if shown >= cap then break end
            local c = sortedCache[i]
            local sp, onScreen = cam:WorldToViewportPoint(c.pos + Vector3.new(0, 0.85, 0))
            if onScreen and sp.Z > 0.2 then
                shown = shown + 1
                local slot = getSlot(shown)
                slot.holder.Position = UDim2.fromOffset(math.floor(sp.X + 0.5), math.floor(sp.Y + 0.5))
                local txt = c.title .. "\n" .. c.sub
                if slot.tl.Text ~= txt then slot.tl.Text = txt end
                if slot.tl.TextColor3 ~= c.color then slot.tl.TextColor3 = c.color end
                if slot.pip.BackgroundColor3 ~= c.color then slot.pip.BackgroundColor3 = c.color end
                slot.pip.Size = UDim2.fromOffset(c.pipSz, c.pipSz)
                if not slot.holder.Visible then slot.holder.Visible = true end
            end
        end

        for i = shown + 1, activeCount do
            local s = labelPool[i]
            if s and s.holder.Visible then s.holder.Visible = false end
        end
        activeCount = shown
    end

    if GENV.__ZEX_LOOT_CONN then pcall(function() GENV.__ZEX_LOOT_CONN:Disconnect() end) end
    GENV.__ZEX_LOOT_CONN = RunService.RenderStepped:Connect(renderStep)

    local Group = Tabs.Extra:AddLeftGroupbox("Loot & Computers ESP")
    Group:AddToggle("LootEspEnabled", {
        Text = "Loot & Terminal ESP",
        Default = CFG.LootEspEnabled,
        Callback = function(v)
            CFG.LootEspEnabled = v
            lastSortAt = 0
            if not v then hideAllSlots(); gui.Enabled = false end
            cfgSave()
        end,
    })
    Group:AddToggle("LootShowComputers", {
        Text = "Hackable Computers / Terminals",
        Default = CFG.LootShowComputers,
        Callback = function(v) CFG.LootShowComputers = v; lastSortAt = 0; cfgSave() end,
    })
    Group:AddLabel("Computer Highlight Color"):AddColorPicker("LootComputerColor", {
        Default = CFG.LootComputerColor,
        Title = "Computer Color",
        Callback = function(v) CFG.LootComputerColor = v; lastSortAt = 0; cfgSave() end,
    })
    Group:AddToggle("LootShowContainers", {
        Text = "Safes / ATMs / Vaults / Containers",
        Default = CFG.LootShowContainers,
        Callback = function(v) CFG.LootShowContainers = v; lastSortAt = 0; cfgSave() end,
    })
    Group:AddToggle("LootShowItems", {
        Text = "Placed & Dropped Items",
        Default = CFG.LootShowItems,
        Callback = function(v) CFG.LootShowItems = v; lastSortAt = 0; cfgSave() end,
    })
    Group:AddToggle("LootShowEmpty", {
        Text = "Show Cooldown / Empty",
        Default = CFG.LootShowEmpty,
        Callback = function(v) CFG.LootShowEmpty = v; lastSortAt = 0; cfgSave() end,
    })
    Group:AddSlider("LootEspDist", {
        Text = "Max Distance (0 = inf)",
        Default = CFG.LootEspDist,
        Min = 0,
        Max = 2500,
        Rounding = 0,
        Callback = function(v) CFG.LootEspDist = v; lastSortAt = 0; cfgSave() end,
    })
    Group:AddSlider("LootMinPrice", {
        Text = "Min Item Price ($)",
        Default = CFG.LootMinPrice,
        Min = 0,
        Max = 5000,
        Rounding = 0,
        Callback = function(v) CFG.LootMinPrice = v; lastSortAt = 0; cfgSave() end,
    })
    Group:AddSlider("LootMaxLabels", {
        Text = "Max On-Screen Labels",
        Default = CFG.LootMaxLabels,
        Min = 15,
        Max = 100,
        Rounding = 0,
        Callback = function(v) CFG.LootMaxLabels = v; cfgSave() end,
    })
    Group:AddButton("Rescan Map Objects", function()
        pcall(rescanAll)
        if Library and Library.Notify then
            local pCount, iCount = 0, 0
            for _ in pairs(promptsMap) do pCount = pCount + 1 end
            for _ in pairs(itemsMap) do iCount = iCount + 1 end
            pcall(function()
                Library:Notify(string.format("Loot ESP indexed %d prompts & %d items", pCount, iCount), 2)
            end)
        end
    end)

    local function destroy()
        if GENV.__ZEX_LOOT_CONN then
            pcall(function() GENV.__ZEX_LOOT_CONN:Disconnect() end)
            GENV.__ZEX_LOOT_CONN = nil
        end
        for i = 1, #conns do
            pcall(function() conns[i]:Disconnect() end)
        end
        table.clear(conns)
        hideAllSlots()
        pcall(function() gui:Destroy() end)
    end

    return {
        destroy = destroy,
        rescan = rescanAll,
        state = { enabled = CFG.LootEspEnabled },
    }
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
    ["Fat Santa Claus"] = {
        Head = 117031584118091,
        Torso = 116662135652604,
        LeftArm = 96204435054087,
        RightArm = 82100840558853,
        LeftLeg = 89650761620863,
        RightLeg = 134951818865059,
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
local ORDER = { "Tung Tung Tung Sahur", "Peely", "Fat Santa Claus" }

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
    local scale = (1 + (charScale - 1) * fit)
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
local BASE_SCALE = nil
local SEATED = false
local function setBodyScale(char, want)
    local cur = 1
    pcall(function() cur = char:GetScale() end)
    if want then
        if not BASE_SCALE then BASE_SCALE = cur end
        if math.abs(cur - want) > 0.001 then pcall(function() char:ScaleTo(want) end); task.wait(0.2) end
    elseif BASE_SCALE then
        if math.abs(cur - BASE_SCALE) > 0.001 then pcall(function() char:ScaleTo(BASE_SCALE) end) end
        BASE_SCALE = nil
    end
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
        local size = math.clamp(tonumber(CFG.AvatarSize) or 1, 0.25, 20)
        if SEATED then size = 1 end
        setBodyScale(char, math.abs(size - 1) > 0.01 and size or nil)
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
        setBodyScale(char, nil)
        ON = false
    end
end

task.spawn(function()
    while task.wait(0.2) do
        if GENV.__ZEX_SKIN ~= nil and GENV.__ZEX_SKIN.apply ~= apply then break end
        if ON and math.abs((tonumber(CFG.AvatarSize) or 1) - 1) > 0.01 then
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local seated = hum ~= nil and hum.SeatPart ~= nil
            if seated ~= SEATED then
                SEATED = seated
                apply(true, CURRENT)
            end
        end
    end
end)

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
AvatarSec:AddSlider("AvatarSize", {
    Text = "Skin size",
    Default = math.floor((tonumber(CFG.AvatarSize) or 1) * 10),
    Min = 3,
    Max = 200,
    Rounding = 0,
    Callback = function(v)
        CFG.AvatarSize = v / 10
        if fitRebuild then pcall(task.cancel, fitRebuild) end
        fitRebuild = task.delay(0.35, function()
            fitRebuild = nil
            if API.isOn() then API.apply(true, selected) end
        end)
    end,
})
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
        Callback = function(v) CFG.BagHoverRadius = v; cfgSave() end,
    })
    BagSec:AddToggle("BagHoldLast", {
        Text = "Keep Last Target",
        Default = CFG.BagHoldLast,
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

    local parent = uiParent()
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
    Callback = function(v) CFG.WhitelistOn = v; cfgSave() end,
})
WhitelistSec:AddToggle("SkipParty", {
    Text = "Skip party members",
    Default = CFG.SkipParty,
    Callback = function(v) CFG.SkipParty = v; cfgSave() end,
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
-- RAGE TAB
-- ============================================================
local RageMain = Tabs.Rage:AddLeftGroupbox("Silent Aimbot (RMB)")
RageMain:AddToggle("RageEnabled", { Text = "Enabled", Default = CFG.RageEnabled, Callback = function(v) CFG.RageEnabled = v; cfgSave() end })
RageMain:AddSlider("RageFOV", { Text = "FOV (pixels)", Default = CFG.RageFOV, Min = 30, Max = 600, Rounding = 0, Callback = function(v) CFG.RageFOV = v; cfgSave() end })
RageMain:AddToggle("RageCircle", { Text = "FOV Circle", Default = CFG.RageCircle, Callback = function(v) CFG.RageCircle = v; cfgSave() end })
RageMain:AddSlider("RageMaxDist", { Text = "Max Distance", Default = CFG.RageMaxDist, Min = 10, Max = 1000, Rounding = 0, Callback = function(v) CFG.RageMaxDist = v; cfgSave() end })
RageMain:AddToggle("RageTargetHL", { Text = "Target Highlight", Default = CFG.TargetHL, Callback = function(v) CFG.TargetHL = v; cfgSave() end })

local RageTargeting = Tabs.Rage:AddLeftGroupbox("Targeting")
RageTargeting:AddToggle("RageVisible", { Text = "Visible Only", Default = CFG.RageVisible, Callback = function(v) CFG.RageVisible = v; cfgSave() end })
RageTargeting:AddToggle("RageThroughWalls", {
    Text = "Shoot Through Walls",
    Default = CFG.RageThroughWalls,
    Callback = function(v) CFG.RageThroughWalls = v; cfgSave() end,
})
RageTargeting:AddToggle("RageResolver", { Text = "Hidden Head Resolver", Default = CFG.RageResolver, Callback = function(v) CFG.RageResolver = v; cfgSave() end })
RageTargeting:AddToggle("RagePreferUp", { Text = "Standing Targets First", Default = CFG.RagePreferUp, Callback = function(v) CFG.RagePreferUp = v; cfgSave() end })
RageTargeting:AddToggle("RagePredict", { Text = "Movement Prediction", Default = CFG.RagePredict, Callback = function(v) CFG.RagePredict = v; cfgSave() end })

local RageVehSec = Tabs.Rage:AddLeftGroupbox("Vehicles")
RageVehSec:AddSlider("RageLead", { Text = "Lead Multiplier", Default = CFG.RageLead, Min = 0.5, Max = 2.5, Rounding = 2, Callback = function(v) CFG.RageLead = v; cfgSave() end })
RageVehSec:AddToggle("RageVehicleBypass", {
    Text = "Vehicle Hit Flag",
    Default = CFG.RageVehicleBypass,
    Callback = function(v) CFG.RageVehicleBypass = v; cfgSave() end,
})
RageVehSec:AddSlider("RageVehicleLift", {
    Text = "Vehicle Lift",
    Default = CFG.RageVehicleLift,
    Min = 0, Max = 3, Rounding = 2,
    Callback = function(v) CFG.RageVehicleLift = v; cfgSave() end,
})

local RageAutoSec = Tabs.Rage:AddRightGroupbox("Auto Shoot")
RageAutoSec:AddToggle("RageAuto", { Text = "Auto Shoot", Default = CFG.RageAuto, Callback = function(v) CFG.RageAuto = v; cfgSave() end })
RageAutoSec:AddDropdown("RageAutoRoles", { Text = "Auto Shoot Targets", Values = { "Criminal", "Police", "Civilian" }, Multi = true, Default = CFG.RageAutoRoles, Callback = roleListCallback("RageAutoRoles") })
RageAutoSec:AddToggle("RageAutoFov", { Text = "Use FOV", Default = CFG.RageAutoFov, Callback = function(v) CFG.RageAutoFov = v; cfgSave() end })
RageAutoSec:AddSlider("RageAutoDist", { Text = "Auto Shoot Distance", Default = CFG.RageAutoDist, Min = 10, Max = 1000, Rounding = 0, Callback = function(v) CFG.RageAutoDist = v; cfgSave() end })
RageAutoSec:AddToggle("RageAutoDowned", { Text = "Shoot Downed Players", Default = CFG.RageAutoDowned, Callback = function(v) CFG.RageAutoDowned = v; cfgSave() end })
RageAutoSec:AddToggle("RageAutoNoSprint", { Text = "Stop Sprint", Default = CFG.RageAutoNoSprint, Callback = function(v) CFG.RageAutoNoSprint = v; cfgSave() end })
RageAutoSec:AddToggle("RageAutoStrict", { Text = "Only Shoot When Clear", Default = CFG.RageAutoStrict, Callback = function(v) CFG.RageAutoStrict = v; cfgSave() end })
RageAutoSec:AddToggle("RageAutoReload", { Text = "Auto Reload", Default = CFG.RageAutoReload, Callback = function(v) CFG.RageAutoReload = v; cfgSave() end })

-- Camera / Screen Field of View: lives in Rage because a wider camera shows
-- targets behind cover and around corners before Shoot Through Walls shifts
-- the shot to a clear vantage.
local CamFovSec = Tabs.Rage:AddRightGroupbox("Camera / Screen FOV")
CamFovSec:AddToggle("CamFovEnabled", {
    Text = "Custom Screen FOV",
    Default = CFG.CamFovEnabled,
    Callback = function(v)
        CFG.CamFovEnabled = v
        if not v and ESP_Z.restoreCamFov then pcall(ESP_Z.restoreCamFov) end
        cfgSave()
    end,
})
CamFovSec:AddSlider("CamFovValue", {
    Text = "Screen FOV",
    Default = CFG.CamFovValue,
    Min = 60,
    Max = 120,
    Rounding = 0,
    Callback = function(v)
        CFG.CamFovValue = v
        if CFG.CamFovEnabled then pcall(ESP_Z.camFovStep) end
        cfgSave()
    end,
})
CamFovSec:AddToggle("CamHeightEnabled", {
    Text = "Overhead View",
    Default = CFG.CamHeightEnabled,
    Callback = function(v) CFG.CamHeightEnabled = v; cfgSave() end,
})
CamFovSec:AddSlider("CamHeight", {
    Text = "View Height (studs)",
    Default = CFG.CamHeight,
    Min = 0, Max = 40, Rounding = 0,
    Callback = function(v) CFG.CamHeight = v; cfgSave() end,
})
CamFovSec:AddToggle("CamFovKeepADS", {
    Text = "Scale Zoom on ADS",
    Default = CFG.CamFovKeepADS,
    Callback = function(v) CFG.CamFovKeepADS = v; cfgSave() end,
})

-- ============================================================
-- TOGGLE KEYBINDS
-- ============================================================
-- One key flips the feature on and off. The key is stored in CFG.Keybinds so it survives a reload.
CFG.Keybinds = type(CFG.Keybinds) == "table" and CFG.Keybinds or {}
local function bindToggleKey(toggleId, pickerId, label)
    pcall(function()
        local tg = Toggles[toggleId]
        if not tg or type(tg.AddKeyPicker) ~= "function" then return end
        local saved = CFG.Keybinds[pickerId]
        tg:AddKeyPicker(pickerId, {
            Default = (type(saved) == "string" and saved ~= "") and saved or "None",
            Mode = "Toggle",
            SyncToggleState = true,
            Text = label,
            ChangedCallback = function(v)
                local n = keyName(v)
                CFG.Keybinds[pickerId] = (n ~= "" and n) or "None"
                cfgSave()
            end,
        })
    end)
end
bindToggleKey("NoClipPlayer", "NoClipToggleKey", "No Clip")
bindToggleKey("FlyEnabled", "FlyToggleKey", "Fly")
bindToggleKey("AimBotEnabled", "AimBotToggleKey", "Kill Aim")
bindToggleKey("RageEnabled", "RageToggleKey", "RAGE")
bindToggleKey("RageAuto", "RageAutoToggleKey", "RAGE Auto Shoot")
bindToggleKey("SilentEnabled", "SilentToggleKey", "Silent Aim")
bindToggleKey("EspEnabled", "EspToggleKey", "ESP")
if VEH.flyAvailable then bindToggleKey("VehFly", "VehFlyToggleKey", "Car Fly") end
bindToggleKey("CarSpy", "CarSpyToggleKey", "Car Spy")

-- ============================================================
-- AUTO EXECUTE TAB: re-run the script after a teleport (new place / new server)
-- ============================================================
do
    local AUTO_EXEC_SRC = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/zazahq/LUNAR/main/RRP.lua"))()'
    local queueFn = (type(queue_on_teleport) == "function" and queue_on_teleport)
        or (type(queueonteleport) == "function" and queueonteleport)
        or (type(syn) == "table" and type(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
        or nil
    -- queue_on_teleport only lives for the next teleport of this session, and the re-run script queues itself
    -- again from the saved setting, so it keeps following the player across places. One queue per execution.
    local function queueNow()
        if not queueFn then return false end
        if GENV.__ZEX_AUTOEXEC_QUEUED then return true end
        local ok = pcall(queueFn, AUTO_EXEC_SRC)
        if ok then GENV.__ZEX_AUTOEXEC_QUEUED = true end
        return ok
    end
    local AutoSec = Tabs.AutoExec:AddLeftGroupbox("Auto Execute")
    AutoSec:AddToggle("AutoExecute", { Text = "Auto Execute", Default = CFG.AutoExecute ~= false, Callback = function(v)
        CFG.AutoExecute = v
        cfgSave()
        if v then
            local ok = queueNow()
            pcall(function()
                Library:Notify({ Title = "Auto Execute", Description = ok and "The script will run again when you change place." or "Your executor has no queue_on_teleport.", Time = 4 })
            end)
        else
            GENV.__ZEX_AUTOEXEC_QUEUED = nil
        end
    end })
    AutoSec:AddLabel({ Text = queueFn and "Runs the script again after every place change while this is on." or "Not supported: this executor has no queue_on_teleport.", DoesWrap = true })
    if CFG.AutoExecute ~= false then queueNow() end
    -- note: an already queued run cannot be cancelled by turning the toggle off; it only stops following
    -- the player from the next session on.
end

-- ============================================================
-- SETTINGS TAB
-- ============================================================
local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu")
MenuGroup:AddToggle("KeybindMenuOpen", { Default = Library.KeybindFrame.Visible, Text = "Open Keybind Menu", Callback = function(value) Library.KeybindFrame.Visible = value end })
MenuGroup:AddToggle("ShowCustomCursor", { Text = "Custom Cursor", Default = Library.ShowCustomCursor, Callback = function(Value) Library.ShowCustomCursor = Value end })
MenuGroup:AddToggle("AlwaysOnTop", { Text = "Always On Top", Default = Window.AlwaysOnTop, Callback = function(Value) Window:SetAlwaysOnTop(Value) end })
MenuGroup:AddToggle("SnowEffect", { Text = "Snow Background", Default = true, Callback = function(Value) if Window.SetSnowEnabled then Window:SetSnowEnabled(Value) end end })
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

-- SaveManager restores the old autoload checkbox state after cfgLoad(), so the
-- one-time overrides run here, after LoadAutoloadConfig().
do
    local mig = GENV.__ZEX_CFG_MIG
    local migVer = mig and tonumber(mig.ver) or nil
    -- Auto Execute ships ON: a config saved while it still defaulted to off is switched on once, then the
    -- player's own choice is kept.
    if CFG.AutoExecuteInit ~= true then
        CFG.AutoExecuteInit = true
        CFG.AutoExecute = true
        local ae = Toggles.AutoExecute
        if ae and ae.Value ~= true then ae:SetValue(true) end
        cfgSave()
    end
    if migVer and migVer < 19 then
        local rv = Toggles.RageVisible
        if rv and rv.Value ~= true then rv:SetValue(true) end
        local st = Toggles.RageAutoStrict
        if st and st.Value ~= true then st:SetValue(true) end
    end
    if migVer and migVer < 20 then
        local tw = Toggles.RageThroughWalls
        if tw and tw.Value ~= true then tw:SetValue(true) end
        CFG.RageThroughWalls = true
        CFG.RageWallManip = false
        cfgSave()
    end
    if migVer and migVer < 21 then
        local pr = Toggles.RagePredict
        if pr and pr.Value ~= true then pr:SetValue(true) end
        local dn = Toggles.RageAutoDowned
        if dn and dn.Value ~= true then dn:SetValue(true) end
        CFG.RagePredict = true
        CFG.RageAutoDowned = true
        cfgSave()
    end
end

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

