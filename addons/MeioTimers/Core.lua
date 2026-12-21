-- Forever can hide other units' auras in combat. Blizzard's CustomAuraContainer
-- filters and draws them in secure code. The warnings use our own casts and the
-- game's optional aura sound.
local ADDON, ns = ...
local L = ns.L

local DEFAULTS = {
    bars = true, focus = true, debuffs = false, alerts = false, sound = false,
    soon = true, numbers = false, barW = 200, barH = 18, growUp = false,
    pos = {}, learned = {},
}
ns.DEFAULTS = DEFAULTS

local db

local function Say(msg) print("|cffb090ffMeioTimers:|r " .. msg) end
ns.Say = Say

local function OnOff(v) return v and "|cff80ff80" .. L["on"] .. "|r"
    or "|cffff8080" .. L["off"] .. "|r" end
ns.OnOff = OnOff

local canaccess = canaccessvalue or function() return true end
function ns.Readable(v)
    if issecretvalue and issecretvalue(v) then return false end
    if v == nil then return true end
    return canaccess(v) and true or false
end

------------------------------------------------------------------------- anchors

-- Containers anchor to our movable frames because anchoring to a container is forbidden.
local anchors = {}
ns.anchors = anchors
local unlocked = false

local function SavePos(f)
    local point, _, rel, x, y = f:GetPoint(1)
    db.pos[f.key] = { point, rel, math.floor(x + 0.5), math.floor(y + 0.5) }
end

local function PlaceAnchor(f)
    f:ClearAllPoints()
    local p = db.pos[f.key] or f.default
    f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

function ns.Anchor(key, label, w, h, default)
    local f = CreateFrame("Frame", "MeioTimersAnchor_" .. key, UIParent)
    f.key, f.default = key, default
    f:SetSize(w, h)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) if unlocked then s:StartMoving() end end)
    f:SetScript("OnDragStop", function(s)
        s:StopMovingOrSizing()
        SavePos(s)
    end)
    local edge = f:CreateTexture(nil, "BACKGROUND")
    edge:SetPoint("TOPLEFT", -3, 3)
    edge:SetPoint("BOTTOMRIGHT", 3, -3)
    edge:SetColorTexture(0.69, 0.56, 1, 0.25)
    local text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 4)
    text:SetText(label .. " |cff999999- " .. L["drag to move"] .. "|r")
    f.edge, f.label = edge, text
    edge:Hide()
    text:Hide()
    f:EnableMouse(false)
    PlaceAnchor(f)
    anchors[key] = f
    return f
end

function ns.PlaceLabel(f, below)
    f.label:ClearAllPoints()
    if below then f.label:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -4)
    else f.label:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 4) end
end

local function ShowHandles(on)
    for _, f in pairs(anchors) do
        f.edge:SetShown(on)
        f.label:SetShown(on)
        f:EnableMouse(on)
    end
end

-- samples: each module shows made-up timers on plain frames built like the real ones
local function Samples(on)
    if ns.BarsSamples then ns.BarsSamples(on) end
    if ns.DebuffsSamples then ns.DebuffsSamples(on) end
end

function ns.Unlock()
    unlocked = true
    ShowHandles(true)
    Samples(true)
end

function ns.Lock()
    unlocked = false
    ShowHandles(false)
    Samples(false)
end

function ns.Unlocked() return unlocked end

local testSerial = 0
function ns.Test()
    testSerial = testSerial + 1
    local serial = testSerial
    Samples(true)
    if ns.AlertsTest then ns.AlertsTest() end
    C_Timer.After(10, function()
        if serial == testSerial and not unlocked then Samples(false) end
    end)
end

function ns.ResetPositions()
    wipe(db.pos)
    for _, f in pairs(anchors) do PlaceAnchor(f) end
end

------------------------------------------------------------------------- apply

function ns.Changed()
    if ns.BarsApply then ns.BarsApply() end
    if ns.DebuffsApply then ns.DebuffsApply() end
    if ns.AlertsApply then ns.AlertsApply() end
    if ns.CooldownsApply then ns.CooldownsApply() end
end

------------------------------------------------------------------------- slash

local TOGGLES = {
    bars = { "bars", L["target timer bars"] },
    focus = { "focus", L["focus timer bars"] },
    debuffs = { "debuffs", L["big debuffs on you"] },
    alerts = { "alerts", L["crowd control alerts"] },
    sound = { "sound", L["alert sounds"] },
    soon = { "soon", L["\"ends in 3\" warning"] },
    numbers = { "numbers", L["cooldown numbers"] },
}

-- Commands stay in English so the examples work in every language.
local function Cmd(cmd, desc, now)
    return "  |cffffd100/timers " .. cmd .. "|r - " .. desc
        .. (now ~= nil and (" " .. L["(now %s)"]:format(now)) or "")
end

local function Help()
    Say(L["your DoT and crowd control timers, big debuffs on you and cooldown numbers"])
    local lines = {
        Cmd("test", L["show sample timers and an alert for 10 seconds"]),
        Cmd("unlock", L["show the frames to drag them"]),
        Cmd("lock", L["fix them in place"]),
        Cmd("bars on||off", L["your DoT and CC bars on target"], OnOff(db.bars)),
        Cmd("focus on||off", L["the same on focus"], OnOff(db.focus)),
        Cmd("debuffs on||off", L["big debuff icons on you"], OnOff(db.debuffs)),
        Cmd("alerts on||off", L["say when your CC ends or breaks"], OnOff(db.alerts)),
        Cmd("soon on||off", L["\"Fear ends in 3\" before it ends"], OnOff(db.soon)),
        Cmd("sound on||off", L["play a sound with alerts"], OnOff(db.sound)),
        Cmd("numbers on||off", L["cooldown numbers on action buttons"],
            OnOff(db.numbers)),
        Cmd("width <n>", L["bar width, %d to %d"]:format(120, 320), db.barW),
        Cmd("height <n>", L["bar height, %d to %d"]:format(12, 32), db.barH),
        Cmd("grow up||down", L["which way new bars go"],
            db.growUp and L["up"] or L["down"]),
        Cmd("reset", L["put the frames back"]),
        Cmd("probe", L["what this client lets it read (for bug reports)"]),
        "  " .. L["Settings: Esc > Options > AddOns > %s"]:format("MeioTimers")
            .. " (|cffffd100/timers settings|r)",
    }
    for _, l in ipairs(lines) do print(l) end
end
ns.Help = Help

local function Slash(msg)
    msg = strtrim(msg or "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    rest = (rest or ""):lower()
    if cmd == "" or cmd == "settings" or cmd == "options" then
        if not (ns.OpenSettings and ns.OpenSettings()) then Help() end
    elseif cmd == "help" or cmd == "?" then
        Help()
    elseif TOGGLES[cmd] then
        local key, words = TOGGLES[cmd][1], TOGGLES[cmd][2]
        if rest == "on" then db[key] = true
        elseif rest == "off" then db[key] = false
        elseif rest == "" then db[key] = not db[key]
        else return Help() end
        ns.Changed()
        Say(words .. " " .. OnOff(db[key]))
    elseif cmd == "width" or cmd == "height" then
        local key = cmd == "width" and "barW" or "barH"
        local lo, hi = ns.BAR_LIMITS[key][1], ns.BAR_LIMITS[key][2]
        local n = tonumber(rest)
        if not n then return Help() end
        db[key] = math.max(lo, math.min(hi, math.floor(n + 0.5)))
        ns.Changed()
        Say((cmd == "width" and L["bar width %d"] or L["bar height %d"]):format(db[key]))
    elseif cmd == "grow" then
        if rest == "up" then db.growUp = true
        elseif rest == "down" then db.growUp = false
        else return Help() end
        ns.Changed()
        Say(db.growUp and L["bars grow up"] or L["bars grow down"])
    elseif cmd == "test" then
        ns.Test()
    elseif cmd == "unlock" then
        ns.Unlock()
        Say(L["frames unlocked: drag them, then %s"]:format("|cffffd100/timers lock|r"))
    elseif cmd == "lock" then
        ns.Lock()
        Say(L["frames locked"])
    elseif cmd == "reset" then
        ns.ResetPositions()
        Say(L["frames back in their default places"])
    elseif cmd == "probe" then
        ns.Probe()
    else
        Say(L["unknown command \"%s\""]:format(cmd))
        Help()
    end
end

SLASH_MEIOTIMERS1 = "/timers"
SLASH_MEIOTIMERS2 = "/meiotimers"
SlashCmdList.MEIOTIMERS = Slash

function MeioTimers_OnAddonCompartmentClick()
    if not (ns.OpenSettings and ns.OpenSettings()) then Help() end
end

------------------------------------------------------------------------- events

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, _, arg)
    if arg ~= ADDON then return end
    ev:UnregisterAllEvents()
    MeioTimersDB = MeioTimersDB or {}
    db = MeioTimersDB
    for k, v in pairs(DEFAULTS) do
        if db[k] == nil then db[k] = type(v) == "table" and {} or v end
    end
    ns.db = db
end)
