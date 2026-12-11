local HubName = "Lunar"
local DiscordLink = "https://discord.gg/ypkrVJE6c9"

local Games = {

    [10769552054] = {
        name = "Urban Reload",
        url = "https://raw.githubusercontent.com/zazahq/Games/refs/heads/main/Urban%20Reload.lua"
    },

    [7430288939] = {
        name = "Chipeo",
        url = "https://raw.githubusercontent.com/zazahq/Games/refs/heads/main/Chipeo"
    },

    [9774981774] = {
        name = "Anime Ranger",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/anrx"
    },

    [9753814298] = {
        name = "Swing Obby for Brainrots!",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Swing%20Obby%20for%20Brainrots!"
    },

    [9787206684] = {
        name = "BE a Lucky Block",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/be%20a%20lucky%20block"
    },

    [9272693470] = {
        name = "Spin a Soccer",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/spin%20a%20soccer"
    },

    [9834941565] = {
        name = "Shrink For Brainrots",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Shrink%20For%20Brainrots"
    },

    [9452898647] = {
        name = "Pull a Lucky Block",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Pull%20Lucky%20Blocks"
    },

    [9674224595] = {
        name = "Aura Ascension",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/%F0%9F%91%91%20Aura%20Ascension"
    },

    [9362896961] = {
        name = "Anime Card Collection",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Anime%20Card%20Collection"
    },

    [4777817887] = {
        name = "Blade Ball",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Balls"
    },

    [7856269159] = {
        name = "Anime Overload!",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Anime%20Overload!"
    },

    [3734304510] = {
        name = "wa",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/wa"
    },

    [10035204815] = {
        name = "Ride",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Ride"
    },

    [9387269684] = {
        name = "El Paso Texas",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/EL%20TEXAS"
    },

    [9867926370] = {
        name = "Sheep",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Sheep"
    },

    [9641502068] = {
        name = "Knife Duels",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Knife%20Duels"
    },

    [10563114921] = {
        name = "Steal An Egg",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Steal%20An%20Egg"
    },

    [9271746647] = {
        name = "Anime Legacy",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/ANML"
    },

    [9855761734] = {
        name = "San Diego RP",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/San%20diego%20rp"
    },

    [10778033190] = {
        name = "Anime Champion X",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Anime%20Champion%20X"
    },

    [10766972131] = {
        name = "Throw Food For Animals",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Throw%20Food%20For%20Animals"
    },

    [10768628464] = {
        name = "Throw Food For Animals",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Anime%20Brawlers"
    },
    [9715877836] = {
        name = "Anime Warlords Simulator",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Anime%20Warlords%20Simulator"
    },

    [767752328] = {
        name = "Super Power Training Simulator",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Super%20Power%20Training%20Simulator"
    },

    [10232049171] = {
        name = "Anime Card X",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Anime%20Card%20X"
    },

    [10773907070] = {
        name = "RoChess",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/RoChess"
    },

    [1769712451] = {
        name = "[REVAMP!] Southwest Florida",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/revamp"
    },

    [10778875696] = {
        name = "Rob Rush",
        url = "https://raw.githubusercontent.com/SETHHHX/zex/refs/heads/main/Robrush"
    },
}

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local LocalPlayer = Players.LocalPlayer

-- Use GameId for the whole experience, fall back to PlaceId if GameId is 0
local CurrentId = game.GameId
if not CurrentId or CurrentId == 0 then
    CurrentId = game.PlaceId
end

local function Notify(title, text, duration)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title or HubName,
            Text = text,
            Duration = duration or 5,
        })
    end)
end

local function LoadScript(url)

    local success, scriptContent = pcall(function()
        return game:HttpGet(url)
    end)

    if not success or not scriptContent then
        return warn("[Loader] HTTP Error: " .. tostring(scriptContent))
    end


    local loadSuccess, loadError = pcall(function()
        local func, compileError = loadstring(scriptContent)
        if not func then
            error("Compile Error: " .. tostring(compileError))
        end
        func()
    end)

    if loadSuccess then

    else
    end
end

local gameData = Games[CurrentId]

if gameData then
    Notify(HubName, "Loading script for: " .. gameData.name .. "...", 3)
    task.wait(0.5)
    LoadScript(gameData.url)
else
    local msg = string.format("Game not supported. Game ID: %d", CurrentId)
    warn("[Loader] " .. msg .. " | Discord: " .. DiscordLink)
    Notify(HubName, "Game not supported!\nGame ID: " .. tostring(CurrentId) .. "\nJoin Discord for support.", 10)
end
