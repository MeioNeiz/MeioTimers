-- Big debuffs on you: 40 px icons with the time left in the middle and a border in the
-- dispel type's colour, from a CustomAuraContainer on "player". Permanent and very long
-- debuffs (Resurrection Sickness, Deserter) stay out.
local _, ns = ...

local SIZE, GAP, MAX, MAX_DURATION = 40, 4, 6, 120
local DEFAULT = { "CENTER", "CENTER", -((SIZE + GAP) * MAX - GAP) / 2, -140 }

-- AuraContainerSortMethod.UnitFrameDebuff
local SORT_UNIT_FRAME_DEBUFF = 2

local container -- nil: not made yet, false: this client can't
local pending = false
ns.DEBUFF_SIZE = SIZE

local function Build(f)
    f:SetSize(SIZE, SIZE)
    local border = f:CreateTexture(nil, "BACKGROUND")
    border:SetPoint("TOPLEFT", -2, 2)
    border:SetPoint("BOTTOMRIGHT", 2, -2)
    border:SetColorTexture(0, 0, 0, 1)
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local dispel = f:CreateTexture(nil, "OVERLAY")
    dispel:SetPoint("TOPLEFT", -2, 2)
    dispel:SetPoint("BOTTOMRIGHT", 2, -2)
    dispel:Hide()
    local cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    cd:SetAllPoints()
    cd:SetReverse(true)
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
    local over = CreateFrame("Frame", nil, f)
    over:SetAllPoints()
    over:SetFrameLevel(cd:GetFrameLevel() + 1)
    local time = over:CreateFontString(nil, "OVERLAY")
    time:SetFont(STANDARD_TEXT_FONT, 16, "OUTLINE")
    time:SetPoint("CENTER", 0, 0)
    local count = over:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    count:SetPoint("BOTTOMRIGHT", 2, -1)
    return { icon = icon, dispel = dispel, cd = cd, time = time, count = count,
        border = border }
end

local function Initialize(button)
    local el = Build(button)
    local Try = ns.Try
    Try(button, "SetIcon", el.icon)
    Try(button, "SetDurationCooldown", el.cd)
    Try(button, "SetDurationText", el.time)
    Try(button, "SetApplicationCount", el.count)
    Try(button, "AddDispelTypeTexture", el.dispel, { style =
        Enum.CustomAuraButtonDispelTypeTextureStyle and
        Enum.CustomAuraButtonDispelTypeTextureStyle.Border or 0 })
    Try(button, "SetMouseClickEnabled", false)
    Try(button, "SetMouseMotionEnabled", true)
end

local function Make(anchor)
    local c = ns.NewContainer()
    if not c then return false end
    c:SetPoint("TOPLEFT", anchor, "TOPLEFT")
    c:SetFlowLayoutAnchorPoint("TOPLEFT")
    c:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right,
        AnchorUtil.FlowDirection.Down)
    local added, err = pcall(c.AddAuraGroup, c, "mine", "HARMFUL", {
        maxFrameCount = MAX,
        initializeFrame = Initialize,
        sortMethod = SORT_UNIT_FRAME_DEBUFF,
        candidateFilters = { maxDuration = MAX_DURATION },
        layout = { elementWidth = SIZE, elementHeight = SIZE, elementSpacing = GAP },
    })
    if not added then ns.containerError = tostring(err) end
    return c
end

function ns.DebuffsApply()
    if container == nil and ns.db.debuffs then
        if InCombatLockdown() then
            pending = true
            return
        end
        pending = false
        container = Make(ns.anchors.debuffs)
    end
    if container then
        container:SetUnit("player")
        container:SetEnabled(ns.db.debuffs and true or false)
    end
end

function ns.DebuffsContainer() return container end

------------------------------------------------------------------------- samples

-- Curse of Tongues (Curse), Frost Nova (Magic), a poison (Poison)
local SAMPLES = {
    { icon = 136140, time = "8 s", count = "", r = 0.6, g = 0, b = 1 },
    { icon = 135848, time = "4 s", count = "", r = 0.2, g = 0.6, b = 1 },
    { icon = 132273, time = "11 s", count = "3", r = 0, g = 0.6, b = 0 },
}
local samples

function ns.DebuffsSamples(on)
    if not samples then
        samples = {}
        for i, s in ipairs(SAMPLES) do
            local f = CreateFrame("Frame", nil, ns.anchors.debuffs)
            local el = Build(f)
            f:SetPoint("TOPLEFT", (i - 1) * (SIZE + GAP), 0)
            el.icon:SetTexture(s.icon)
            el.time:SetText(s.time)
            el.count:SetText(s.count)
            el.border:SetColorTexture(s.r, s.g, s.b, 1)
            f:Hide()
            samples[i] = f
        end
    end
    for _, f in ipairs(samples) do f:SetShown(on) end
    if container then container:SetShown(not on) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        ns.Anchor("debuffs", ns.L["Debuffs on you"], (SIZE + GAP) * MAX - GAP,
            SIZE, DEFAULT)
        ns.DebuffsApply()
    elseif pending then
        ns.DebuffsApply()
    end
end)
