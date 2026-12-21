-- Blizzard's countdown can display secret cooldowns in combat. Keep the original
-- styles off the buttons to avoid taint. Changing the CVar runs Blizzard's callbacks
-- from our code, so only set it out of combat and when the value differs.
local _, ns = ...

local CVAR = "countdownForCooldowns"
local MIN_SIZE, MAX_SIZE, SCALE = 10, 22, 0.45
local GCD_MS, TENTHS_BELOW = 2000, 3

local styled = setmetatable({}, { __mode = "k" })
local pending = false
local fonts = {}

local function FontFor(size)
    local name = "MeioTimersCooldownFont" .. size
    if not fonts[size] then
        local f = _G[name] or CreateFont(name)
        f:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
        f:SetTextColor(1, 1, 1)
        fonts[size] = f
    end
    return name
end

local function Buttons()
    local list = {}
    local events = ActionBarButtonEventsFrame
    if events and events.frames then
        for _, b in pairs(events.frames) do list[#list + 1] = b end
    end
    for _, prefix in ipairs({ "PetActionButton", "StanceButton" }) do
        for i = 1, 10 do
            local b = _G[prefix .. i]
            if b then list[#list + 1] = b end
        end
    end
    return list
end

local function OriginalStyle(cd)
    local text = cd.GetCountdownFontString and cd:GetCountdownFontString()
    local font = text and text.GetFontObject and text:GetFontObject()
    return {
        font = font and font.GetName and font:GetName(),
        minimum = cd.GetMinimumCountdownDuration and cd:GetMinimumCountdownDuration(),
        threshold = cd.GetCountdownMillisecondsThreshold
            and cd:GetCountdownMillisecondsThreshold(),
    }
end

local function RestoreStyles()
    for cd, old in pairs(styled) do
        if old.font and cd.SetCountdownFont then cd:SetCountdownFont(old.font) end
        if old.minimum ~= nil and cd.SetMinimumCountdownDuration then
            cd:SetMinimumCountdownDuration(old.minimum)
        end
        if old.threshold ~= nil and cd.SetCountdownMillisecondsThreshold then
            cd:SetCountdownMillisecondsThreshold(old.threshold)
        end
        styled[cd] = nil
    end
end

local function Style(button)
    local cd = button.cooldown
    if not cd or not cd.SetCountdownFont then return end
    local w = button:GetWidth()
    if not ns.Readable(w) or not w or w <= 0 then w = 36 end
    local size = math.max(MIN_SIZE, math.min(MAX_SIZE, math.floor(w * SCALE + 0.5)))
    local old = styled[cd]
    if old and old.size == size then return end
    if not old then
        old = OriginalStyle(cd)
        styled[cd] = old
    end
    cd:SetCountdownFont(FontFor(size))
    if cd.SetMinimumCountdownDuration then cd:SetMinimumCountdownDuration(GCD_MS) end
    if cd.SetCountdownMillisecondsThreshold then
        cd:SetCountdownMillisecondsThreshold(TENTHS_BELOW)
    end
    old.size = size
end

function ns.StyledCount()
    local n = 0
    for _ in pairs(styled) do n = n + 1 end
    return n
end

local function SetCVarIfDifferent(value)
    if GetCVar(CVAR) ~= value then SetCVar(CVAR, value) end
end

function ns.CooldownsApply()
    if InCombatLockdown() then
        pending = true
        return
    end
    pending = false
    local db = ns.db
    if db.numbers then
        if db.cvarBefore == nil then db.cvarBefore = GetCVar(CVAR) or "0" end
        SetCVarIfDifferent("1")
        for _, b in ipairs(Buttons()) do Style(b) end
    else
        RestoreStyles()
        if db.cvarBefore ~= nil then
            SetCVarIfDifferent(db.cvarBefore)
            db.cvarBefore = nil
        end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" and not pending then return end
    if event == "EDIT_MODE_LAYOUTS_UPDATED" and not ns.db.numbers then return end
    ns.CooldownsApply()
end)
