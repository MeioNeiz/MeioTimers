-- Each CustomAuraContainer is made out of combat. Its buttons deny tainted access
-- while auras are secret, so we only touch them in initializeFrame.
local _, ns = ...
local L = ns.L

local GAP = 2
local GROUPS = {
    { key = "cc", filter = "HARMFUL|PLAYER|CROWD_CONTROL", max = 3,
        colour = { 1, 0.76, 0.2 } },
    { key = "dots", filter = "HARMFUL|PLAYER|!CROWD_CONTROL", max = 8,
        colour = { 0.62, 0.4, 1 } },
}
local UNITS = {
    { unit = "target", label = L["Target timers"],
        default = { "CENTER", "CENTER", 260, -40 } },
    { unit = "focus", label = L["Focus timers"],
        default = { "CENTER", "CENTER", 260, 120 } },
}
ns.BAR_LIMITS = { barW = { 120, 320, 10 }, barH = { 12, 32, 1 } }
-- Blizzard sizes buttons only once. Wait for the slider to settle before rebuilding.
local REBUILD_WAIT = 0.4

local function Dims()
    local db = ns.db
    return db.barW, db.barH, db.growUp
end

local function LayoutKey()
    local w, h, up = Dims()
    return w .. "x" .. h .. (up and "u" or "d")
end

local containers = {}
ns.barContainers = containers
local builtKey = {}
ns.initErrors = {}
local pending = false
local rebuildSerial = 0
ns.retired = 0

local function Size(f, el, w, h)
    f:SetSize(w, h)
    el.icon:SetSize(h, h)
    local font = h >= 22 and "GameFontHighlight" or "GameFontHighlightSmall"
    el.name:SetFontObject(font)
    el.time:SetFontObject(font)
    el.name:SetPoint("RIGHT", -(h >= 22 and 48 or 40), 0)
end

-- the parts of one bar on any frame (a container button or a sample)
local function Build(f, colour, w, h)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.6)
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("LEFT")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetPoint("TOPLEFT", icon, "TOPRIGHT", 1, 0)
    bar:SetPoint("BOTTOMRIGHT")
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(colour[1], colour[2], colour[3])
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(1)
    local glow = bar:CreateTexture(nil, "OVERLAY")
    glow:SetAllPoints()
    glow:SetColorTexture(1, 1, 1, 0.22)
    glow:SetBlendMode("ADD")
    glow:Hide()
    local name = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("LEFT", 4, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    local time = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    time:SetPoint("RIGHT", -4, 0)
    time:SetJustifyH("RIGHT")
    local count = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 2, -1)
    local el = { icon = icon, bar = bar, glow = glow, name = name, time = time,
        count = count }
    Size(f, el, w, h)
    return el
end
ns.BuildBar = Build

-- Keep failures for /timers probe so other setters can still run.
function ns.Try(button, method, ...)
    local fn = button[method]
    if type(fn) ~= "function" then
        ns.initErrors[method] = "missing"
        return
    end
    local ok, err = pcall(fn, button, ...)
    if not ok then ns.initErrors[method] = tostring(err) end
end
local Try = ns.Try

local function Initializer(colour, w, h)
    return function(button)
        local el = Build(button, colour, w, h)
        Try(button, "SetIcon", el.icon)
        Try(button, "SetSpellName", el.name)
        Try(button, "SetDurationBar", el.bar, {
            direction = Enum.StatusBarTimerDirection and
                Enum.StatusBarTimerDirection.RemainingTime or 1,
            interpolation = Enum.StatusBarInterpolation and
                Enum.StatusBarInterpolation.Immediate or 0,
        })
        Try(button, "SetDurationText", el.time)
        Try(button, "SetApplicationCount", el.count)
        Try(button, "AddPandemicRegion", el.glow)
        Try(button, "SetMouseClickEnabled", false)
        Try(button, "SetMouseMotionEnabled", true)
    end
end

-- AuraContainerSortMethod.ExpirationOnly: Expiration ranks some first
local SORT_EXPIRATION = 5

-- a client without the template would hand back a plain frame
function ns.NewContainer()
    local info = C_XMLUtil and C_XMLUtil.GetTemplateInfo
        and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate")
    if not info then
        ns.containerError = "no CustomAuraContainerTemplate" -- l10n: skip
        return nil
    end
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, UIParent,
        "CustomAuraContainerTemplate")
    if not ok or not c or not c.AddAuraGroup then
        ns.containerError = ok and "container without AddAuraGroup"
            or tostring(c) -- l10n: skip
        return nil
    end
    return c
end

local function MakeContainer(anchor)
    local c = ns.NewContainer()
    if not c then return nil end
    local w, h, up = Dims()
    local corner = up and "BOTTOMLEFT" or "TOPLEFT"
    c:SetPoint(corner, anchor, corner)
    if c.SetFlowLayoutAxis and AnchorUtil.FlowLayoutAxis then
        c:SetFlowLayoutAxis(AnchorUtil.FlowLayoutAxis.Vertical)
    end
    c:SetFlowLayoutAnchorPoint(corner)
    local dir = AnchorUtil.FlowDirection
    c:SetFlowLayoutGrowthDirection(dir.Right, up and dir.Up or dir.Down)
    for i, g in ipairs(GROUPS) do
        local added, err = pcall(c.AddAuraGroup, c, g.key, g.filter, {
            maxFrameCount = g.max,
            initializeFrame = Initializer(g.colour, w, h),
            sortMethod = SORT_EXPIRATION,
            layout = { elementWidth = w, elementHeight = h, elementSpacing = GAP,
                groupSpacing = GAP * 2, layoutIndex = i },
        })
        if not added then ns.containerError = tostring(err) end
    end
    return c
end

-- an old container can't be freed, only switched off for good
local function Retire(c)
    c:SetEnabled(false)
    c:Hide()
    ns.retired = ns.retired + 1
end

local function Wanted(unit)
    local db = ns.db
    if unit == "focus" then return db.focus end
    return db.bars
end

local function Build_All()
    if InCombatLockdown() then
        pending = true
        return
    end
    pending = false
    local key = LayoutKey()
    for _, u in ipairs(UNITS) do
        local c = containers[u.unit]
        if c and builtKey[u.unit] ~= key then
            Retire(c)
            containers[u.unit] = nil
        end
        if containers[u.unit] == nil and Wanted(u.unit) then
            containers[u.unit] = MakeContainer(ns.anchors[u.unit]) or false
            builtKey[u.unit] = key
        end
    end
end

local function Enable()
    for _, u in ipairs(UNITS) do
        local c = containers[u.unit]
        if c then
            c:SetUnit(u.unit)
            c:SetEnabled(Wanted(u.unit) and true or false)
            if ns.SamplesShown() then c:Hide() end
        end
    end
end

local function Stale()
    local key = LayoutKey()
    for _, u in ipairs(UNITS) do
        if containers[u.unit] and builtKey[u.unit] ~= key then return true end
    end
    return false
end

local PlaceSamples

function ns.BarsApply()
    local w, h = Dims()
    local up = ns.db.growUp
    for _, u in ipairs(UNITS) do
        local a = ns.anchors[u.unit]
        if a then
            a:SetSize(w, h)
            -- the label goes on the side the bars don't grow into
            ns.PlaceLabel(a, up)
        end
    end
    PlaceSamples()
    if Stale() then
        rebuildSerial = rebuildSerial + 1
        local serial = rebuildSerial
        C_Timer.After(REBUILD_WAIT, function()
            if serial ~= rebuildSerial then return end
            Build_All()
            Enable()
        end)
        return
    end
    Build_All()
    Enable()
end

------------------------------------------------------------------------- samples

-- spell name from the client, in its language
local SAMPLES = {
    target = {
        { spell = 5782, icon = 136183, group = 1, fill = 0.55, time = "9 s" },
        { spell = 980, icon = 136139, group = 2, fill = 0.15, time = "3 s" },
        { spell = 172, icon = 136118, group = 2, fill = 0.35, time = "6 s" },
        { spell = 348, icon = 135817, group = 2, fill = 0.8, time = "12 s" },
    },
    focus = {
        { spell = 710, icon = 136135, group = 1, fill = 0.7, time = "21 s" },
    },
}
local samples = {}
local samplesOn = false

local function SampleFrames(unit)
    if samples[unit] then return samples[unit] end
    local w, h = Dims()
    local list = {}
    for i, s in ipairs(SAMPLES[unit]) do
        local f = CreateFrame("Frame", nil, ns.anchors[unit])
        local el = Build(f, GROUPS[s.group].colour, w, h)
        el.icon:SetTexture(s.icon)
        el.name:SetText(C_Spell.GetSpellName(s.spell) or "")
        el.bar:SetValue(s.fill)
        el.time:SetText(s.time)
        f.el, f.group = el, s.group
        f:Hide()
        list[i] = f
    end
    samples[unit] = list
    return list
end

-- the same order the container uses: CC nearest the anchor, then DoTs
function PlaceSamples()
    local w, h, up = Dims()
    local corner = up and "BOTTOMLEFT" or "TOPLEFT"
    local sign = up and 1 or -1
    for unit, list in pairs(samples) do
        local pos, lastGroup = 0, nil
        for _, f in ipairs(list) do
            Size(f, f.el, w, h)
            if lastGroup and lastGroup ~= f.group then pos = pos + GAP * 2 end
            lastGroup = f.group
            f:ClearAllPoints()
            f:SetPoint(corner, ns.anchors[unit], corner, 0, sign * pos)
            pos = pos + h + GAP
        end
    end
end

function ns.SamplesShown() return samplesOn end

function ns.BarsSamples(on)
    samplesOn = on
    for _, u in ipairs(UNITS) do
        for _, f in ipairs(SampleFrames(u.unit)) do f:SetShown(on) end
        if containers[u.unit] then containers[u.unit]:SetShown(not on) end
    end
    PlaceSamples()
end

------------------------------------------------------------------------- events

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("PLAYER_FOCUS_CHANGED")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        local w, h = Dims()
        for _, u in ipairs(UNITS) do ns.Anchor(u.unit, u.label, w, h, u.default) end
        ns.BarsApply()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pending then
            Build_All()
            Enable()
        end
    else
        -- the container follows the token, but a new unit behind it needs a full refresh
        local c = containers[event == "PLAYER_TARGET_CHANGED" and "target" or "focus"]
        if c and c.UpdateAllAuras then c:UpdateAllAuras() end
    end
end)
