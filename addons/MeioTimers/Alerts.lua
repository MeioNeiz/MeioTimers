-- Alerts and sound start off. Forever can hide mob auras in combat.
-- 1. The optional game sound works even then, once registration is allowed.
--    It plays when your class's CC leaves target or focus, even on death
--    or when another player cast it.
-- 2. The optional three-second warning uses player and pet casts with a learned
--    or base duration of at least eight seconds.
--    Without readable auras we can only infer death for a single-target player
--    cast made with a target and no focus, until the target changes.
-- 3. With alerts on, readable auras on target and focus refine the clock and
--    distinguish breaks from expiry. Death is silent here and one death cannot
--    cancel a warning for an area spell.
local _, ns = ...
local L = ns.L

local SOUNDS = {
    soon = "Interface\\AddOns\\MeioTimers\\Sounds\\Soon.ogg",
    ended = "Interface\\AddOns\\MeioTimers\\Sounds\\Ended.ogg",
}
ns.SOUNDS = SOUNDS
local SOON, MIN_DURATION, EARLY_SLACK = 3, 8, 0.5
local CC_FILTER = "HARMFUL|PLAYER|CROWD_CONTROL"
local WATCHED = { target = true, focus = true }
local RED, WHITE, GOLD = { 1, 0.5, 0.5 }, { 1, 1, 1 }, { 1, 0.82, 0 }

local engine = {}
local soundEnabled, retry, retryQueued
local soon = {} -- spell name -> { timer, endsAt (nil once counting), unit, area }
local tracked = {} -- unit -> { [auraInstanceID] = { name, expirationTime } }, or nil
local alertsEnabled
ns.alertLog = {}

local function Play(key)
    if ns.db.sound and PlaySoundFile then PlaySoundFile(SOUNDS[key], "Master") end
end

------------------------------------------------------------------------- centre text

local alert = CreateFrame("Frame", "MeioTimersAlert", UIParent)
alert:SetSize(400, 40)
alert:SetPoint("CENTER", 0, 180)
alert:SetFrameStrata("HIGH")
alert:Hide()
local text = alert:CreateFontString(nil, "OVERLAY")
text:SetFont(STANDARD_TEXT_FONT, 26, "OUTLINE")
text:SetPoint("CENTER")
alert.text = text

local FADE = 0.6
alert:SetScript("OnUpdate", function(self)
    local left = self.untilT - GetTime()
    if left <= 0 then
        self:Hide()
    else
        self:SetAlpha(left < FADE and left / FADE or 1)
    end
end)

local showing
local function Show(msg, colour, secs, entry)
    showing = entry
    text:SetText(msg)
    text:SetTextColor(colour[1], colour[2], colour[3])
    alert.untilT = GetTime() + (secs or 2)
    alert:SetAlpha(1)
    alert:Show()
    local log = ns.alertLog
    log[#log + 1] = msg
    if #log > 20 then table.remove(log, 1) end
end
ns.ShowAlert = Show

------------------------------------------------------------------------- 1. game sound

local function ClassSpells()
    local _, class = UnitClass("player")
    local list = {}
    if not ns.Readable(class) then return list end
    for id, s in pairs(ns.CC) do
        if s[3] == class then list[#list + 1] = id end
    end
    table.sort(list)
    return list
end
ns.ClassCC = ClassSpells

local function ClearEngine()
    local remove = C_UnitAuras and C_UnitAuras.RemoveAuraSound
    for _, id in ipairs(engine) do
        if remove then pcall(remove, id) end
    end
    wipe(engine)
end

local restrictions = { "Combat", "Encounter", "ChallengeMode", "PvPMatch", "Map" }

local function SoundRestriction()
    if not soundEnabled and #engine == 0 then return end
    if InCombatLockdown() then return "combat lockdown" end
    if not soundEnabled then return end
    local active = C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
    local types = Enum and Enum.AddOnRestrictionType
    if not active or not types then return end
    for _, name in ipairs(restrictions) do
        local id = types[name]
        if id and active(id) then return name end
    end
end

local function RegisterSounds()
    local blocked = SoundRestriction()
    if blocked then
        -- A restriction change during a fight must not rearm a refused call.
        if retry == "refused" then return end
        retry = "deferred"
        ns.engineError = "Aura sounds deferred (" .. blocked .. ")"
        return
    end
    retry = nil
    ClearEngine()
    ns.engineError = nil
    if not soundEnabled then return end
    local add = C_UnitAuras and C_UnitAuras.AddAuraSound
    if not add then
        ns.engineError = "C_UnitAuras.AddAuraSound missing" -- l10n: skip
        return
    end
    local triggers = Enum and Enum.UnitAuraSoundTrigger
    local trigger = triggers and triggers.Removed or 2
    local attempts = 0
    for _, id in ipairs(ClassSpells()) do
        for unit in pairs(WATCHED) do
            attempts = attempts + 1
            local ok, soundID = pcall(add, trigger, {
                unitToken = unit, spellID = id, soundFileName = SOUNDS.ended,
                outputChannel = "Master", throttleSeconds = 1,
            })
            if ok and ns.Readable(soundID) and soundID then
                engine[#engine + 1] = soundID
            elseif not ok or (attempts == 3 and #engine == 0) then
                retry = "refused"
                local reason = ok and "three empty results" or tostring(soundID)
                ns.engineError = "AddAuraSound refused (" .. reason .. ")"
                ClearEngine()
                return
            end
        end
    end
end

-- fights keep ending in the place that refused us, and each refused call shows an error
local function EndsWithFight(restriction)
    local types = Enum and Enum.AddOnRestrictionType
    return types and (restriction == types.Combat or restriction == types.Encounter)
end

local function QueueRetry(restriction)
    if retry == "refused" and EndsWithFight(restriction) then return end
    if not retry or retryQueued then return end
    -- Restriction queries always return false during the change event.
    retryQueued = true
    C_Timer.After(0, function()
        retryQueued = false
        if retry then RegisterSounds() end
    end)
end

function ns.EngineCount() return #engine end

------------------------------------------------------------------------- 2. own clock

local function CancelSoon(name)
    local entry = soon[name]
    if not entry then return end
    if entry.timer then entry.timer:Cancel() end
    if showing == entry then
        alert:Hide()
        showing = nil
    end
    soon[name] = nil
end

local function CancelIfDead(name, entry)
    if not entry.unit then return false end
    local dead = UnitIsDead(entry.unit)
    if not ns.Readable(dead) or not dead then return false end
    CancelSoon(name)
    return true
end

local function Countdown(name, entry)
    if not entry then
        CancelSoon(name)
        entry = {}
        soon[name] = entry
    end
    entry.endsAt = nil
    local n = SOON
    local function Step()
        if soon[name] ~= entry then return end
        entry.timer = nil
        if CancelIfDead(name, entry) then return end
        if n <= 0 then
            soon[name] = nil
            return
        end
        if n == SOON then Play("soon") end
        Show(L["%s ends in %d"]:format(name, n), GOLD, 1.1, entry)
        n = n - 1
        entry.timer = C_Timer.NewTimer(1, Step)
    end
    Step()
end
ns.Countdown = Countdown

local function Schedule(name, endsAt, entry)
    CancelSoon(name)
    local wait = endsAt - SOON - GetTime()
    if wait <= 0 then return end
    soon[name] = entry
    entry.endsAt = endsAt
    entry.timer = C_Timer.NewTimer(wait, function() Countdown(name, entry) end)
end

-- the client's own name, so it matches the aura's on any language client
function ns.SpellName(spellID)
    local get = C_Spell and C_Spell.GetSpellName
    local name = get and get(spellID)
    if ns.Readable(name) and name then return name end
    return ns.CC[spellID][1]
end

function ns.CCDuration(spellID)
    local s = ns.CC[spellID]
    return ns.db.learned[spellID] or (s and s[2])
end

local AREA = {
    ["Howl of Terror"] = true,
    ["Psychic Scream"] = true,
    ["Intimidating Shout"] = true,
}

local function OnCast(caster, spellID)
    if not (ns.db.alerts and ns.db.soon and ns.Readable(spellID)) then return end
    local s = ns.CC[spellID]
    if not s then return end
    local name, dur = ns.SpellName(spellID), ns.CCDuration(spellID)
    if dur < MIN_DURATION then return CancelSoon(name) end
    local entry = { area = AREA[s[1]] }
    if caster == "player" and not entry.area then
        local target, focus = UnitExists("target"), UnitExists("focus")
        if ns.Readable(target) and target and ns.Readable(focus) and not focus then
            entry.unit = "target"
        end
    end
    Schedule(name, GetTime() + dur, entry)
end

-- the aura's real end beats our guess (talents, diminishing returns, a recast)
local function Retime(rec)
    local name, exp = rec[1], rec[2]
    local entry = soon[name]
    if entry and entry.endsAt and exp > 0 and math.abs(entry.endsAt - exp) > 0.3 then
        Schedule(name, exp, entry)
    end
end

function ns.SoonEndsAt(name) return soon[name] and soon[name].endsAt end

function ns.SoonPending(name) return soon[name] ~= nil end

------------------------------------------------------------------------- 3. readable

local function AuraByID(unit, id)
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID
    if not get then return nil end
    local ok, a = pcall(get, unit, id)
    if ok and ns.Readable(a) and type(a) == "table" then return a end
end

-- Players have diminishing returns, so only learn durations from mobs.
local function Learn(unit, a)
    local id, dur = a.spellId, a.duration
    if not (ns.Readable(id) and ns.Readable(dur)) or not ns.CC[id] then return end
    local isPlayer = UnitIsPlayer(unit)
    if not ns.Readable(isPlayer) or isPlayer then return end
    if type(dur) == "number" and dur > 0 then
        ns.db.learned[id] = math.floor(dur * 10 + 0.5) / 10
    end
end

local function Scan(unit)
    if not ns.db.alerts then return end
    local ids = C_UnitAuras and C_UnitAuras.GetUnitAuraInstanceIDs
    if not ids then return end
    local exists = UnitExists(unit)
    if not ns.Readable(exists) or not exists then return end
    local ok, list = pcall(ids, unit, CC_FILTER)
    local readable = ok and ns.Readable(list) and type(list) == "table"
    ns.lastScan = ns.lastScan or {}
    ns.lastScan[unit] = { ok = ok, combat = InCombatLockdown() and true or false,
        readable = readable }
    if not readable then return end
    local set = {}
    for _, id in ipairs(list) do
        if not ns.Readable(id) then return nil end
        local a = AuraByID(unit, id)
        local name, exp = a and a.name, a and a.expirationTime
        if not (ns.Readable(name) and ns.Readable(exp)) or not name then return nil end
        set[id] = { name, exp or 0 }
        Learn(unit, a)
    end
    return set
end
ns.ScanCC = Scan

local function Ended(unit, rec)
    local dead = UnitIsDead(unit)
    if not ns.Readable(dead) then return end
    local name, exp = rec[1], rec[2]
    if dead and soon[name] and soon[name].area then return end
    CancelSoon(name)
    if dead then return end
    if exp > 0 and GetTime() < exp - EARLY_SLACK then
        Show(L["%s broke early"]:format(name), RED, 2.5)
    else
        Show(L["%s ended"]:format(name), WHITE, 2)
    end
    -- the game's sound already played for it when the list was registered
    if #engine == 0 then Play("ended") end
end

local function OnAura(unit)
    if not ns.db.alerts then return end
    local now = Scan(unit)
    local was = tracked[unit]
    if now and was then
        for id, rec in pairs(was) do
            if not now[id] then Ended(unit, rec) end
        end
    end
    if now then
        for _, rec in pairs(now) do Retime(rec) end
    end
    tracked[unit] = now
end

------------------------------------------------------------------------- apply, test

function ns.AlertsApply()
    if alertsEnabled ~= ns.db.alerts then
        alertsEnabled = ns.db.alerts
        wipe(tracked)
        if alertsEnabled then
            for unit in pairs(WATCHED) do tracked[unit] = Scan(unit) end
        end
    end
    local enabled = alertsEnabled and ns.db.sound
    if soundEnabled ~= enabled then
        soundEnabled = enabled
        RegisterSounds()
    end
    if not (ns.db.alerts and ns.db.soon) then
        for name in pairs(soon) do CancelSoon(name) end
    end
end

function ns.AlertsTest()
    Countdown(ns.SpellName(5782))
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("PLAYER_FOCUS_CHANGED")
ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "pet")
ev:RegisterUnitEvent("UNIT_AURA", "target", "focus")
ev:RegisterUnitEvent("UNIT_HEALTH", "target")
ev:SetScript("OnEvent", function(_, event, unit, isReload, spellID)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if ns.Readable(unit) then OnCast(unit, spellID) end
    elseif event == "UNIT_AURA" then
        if ns.Readable(unit) and WATCHED[unit] then OnAura(unit) end
    elseif event == "UNIT_HEALTH" then
        if ns.Readable(unit) and unit == "target" then
            for name, entry in pairs(soon) do CancelIfDead(name, entry) end
        end
    elseif event == "PLAYER_TARGET_CHANGED" then
        for _, entry in pairs(soon) do entry.unit = nil end
        if ns.db.alerts then tracked.target = Scan("target") end
    elseif event == "PLAYER_FOCUS_CHANGED" then
        if ns.db.alerts then tracked.focus = Scan("focus") end
    elseif event == "PLAYER_LOGIN" then
        ns.AlertsApply()
    elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then
        QueueRetry(unit)
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- login and /reload tried a moment ago (unit is isInitialLogin here)
        if retry == "deferred" or (retry and not (unit or isReload)) then
            RegisterSounds()
        end
    elseif retry == "deferred" then
        RegisterSounds()
    end
end)
