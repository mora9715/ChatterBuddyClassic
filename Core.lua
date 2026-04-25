local ADDON, ns = ...

local Core = {}
ns.Core = Core

local lastSpoken = 0

local function deepMerge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            deepMerge(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function copyDefaults()
    local copy = {}
    deepMerge(copy, ns.DEFAULTS)
    return copy
end

function Core:Init()
    if type(ChatterBuddyDB) ~= "table" then
        ChatterBuddyDB = copyDefaults()
    else
        deepMerge(ChatterBuddyDB, ns.DEFAULTS)
        if type(ChatterBuddyDB.activities) ~= "table" then
            ChatterBuddyDB.activities = {}
        end
        for key, defActivity in pairs(ns.DEFAULTS.activities) do
            local a = ChatterBuddyDB.activities[key]
            if type(a) ~= "table" then
                ChatterBuddyDB.activities[key] = { enabled = true, chance = defActivity.chance, phrases = {} }
                for i, p in ipairs(defActivity.phrases) do
                    ChatterBuddyDB.activities[key].phrases[i] = p
                end
            else
                if type(a.enabled) ~= "boolean" then a.enabled = true end
                if type(a.chance) ~= "number" then a.chance = defActivity.chance end
                if type(a.phrases) ~= "table" then a.phrases = {} end
            end
        end
    end
    self.db = ChatterBuddyDB
end

function Core:GetActivity(key)
    return self.db and self.db.activities and self.db.activities[key]
end

function Core:TryPhrase(activityKey, destName)
    local db = self.db
    if not db or not db.enabled then return end

    local activity = db.activities and db.activities[activityKey]
    if not activity then return end
    if activity.enabled == false then return end

    local phrases = activity.phrases
    if not phrases or #phrases == 0 then return end

    local now = GetTime()
    local cooldown = db.cooldown or 0
    if cooldown > 0 and (now - lastSpoken) < cooldown then return end

    local chance = activity.chance or 0
    if chance <= 0 then return end
    if chance < 100 and math.random(1, 100) > chance then return end

    local phrase = phrases[math.random(1, #phrases)]
    if not phrase or phrase == "" then return end

    local text = phrase
    if destName and destName ~= "" then
        text = text:gsub("%%t", destName)
    else
        text = text:gsub("%%t", "")
    end

    lastSpoken = now
    SendChatMessage(text, "EMOTE")
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        Core:Init()
        if ns.Detection then ns.Detection:Init() end
    elseif event == "PLAYER_LOGIN" then
        if ns.UI and ns.UI.OnLogin then ns.UI:OnLogin() end
    end
end)

SLASH_CHATTERBUDDY1 = "/cb"
SLASH_CHATTERBUDDY2 = "/chatterbuddy"
SlashCmdList.CHATTERBUDDY = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "on" then
        ChatterBuddyDB.enabled = true
        print("|cff7fbfffChatterBuddy|r enabled.")
    elseif msg == "off" then
        ChatterBuddyDB.enabled = false
        print("|cff7fbfffChatterBuddy|r disabled.")
    else
        if ns.UI and ns.UI.Toggle then ns.UI:Toggle() end
    end
end
