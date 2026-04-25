local _, ns = ...

local Detection = {}
ns.Detection = Detection

local CACHE_TTL = 30
local recentTargets = {}
local playerGUID

local function pruneCache(now)
    for guid, ts in pairs(recentTargets) do
        if now - ts > CACHE_TTL then recentTargets[guid] = nil end
    end
end

local function handleEvent()
    local timestamp, subevent, _, sourceGUID, _, _, _,
          destGUID, destName, destFlags, _,
          _, _, _, auraType = CombatLogGetCurrentEventInfo()

    if not playerGUID then playerGUID = UnitGUID("player") end
    if sourceGUID ~= playerGUID then return end

    local now = GetTime()

    if subevent == "SWING_DAMAGE"
        or subevent == "SPELL_DAMAGE"
        or subevent == "RANGE_DAMAGE" then
        if not destGUID or destGUID == "" or destGUID == playerGUID then return end
        pruneCache(now)
        if recentTargets[destGUID] then
            recentTargets[destGUID] = now
            return
        end
        recentTargets[destGUID] = now
        ns.Core:TryPhrase("attack", destName)
        return
    end

    if subevent == "SPELL_HEAL" then
        if destGUID == playerGUID then
            ns.Core:TryPhrase("healSelf", destName)
        else
            ns.Core:TryPhrase("healOther", destName)
        end
        return
    end

    if subevent == "SPELL_RESURRECT" then
        ns.Core:TryPhrase("resurrect", destName)
        return
    end

    if subevent == "SPELL_AURA_APPLIED" and auraType == "BUFF" then
        ns.Core:TryPhrase("buff", destName)
        return
    end
end

function Detection:Init()
    local f = CreateFrame("Frame")
    f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(_, event)
        if event == "COMBAT_LOG_EVENT_UNFILTERED" then
            handleEvent()
        elseif event == "PLAYER_REGEN_ENABLED" then
            wipe(recentTargets)
        elseif event == "PLAYER_LOGIN" then
            playerGUID = UnitGUID("player")
        end
    end)
end
