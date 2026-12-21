-- Options panel: Esc > Options > AddOns > MeioTimers, or /timers settings.
local _, ns = ...
local L = ns.L

local category, layout

local LABEL = { bars = L["Target bars"], focus = L["Focus bars"],
    debuffs = L["Big debuffs on you"], alerts = L["Crowd control alerts"],
    soon = L["\"Ends in 3\" warning"], sound = L["Sound"],
    numbers = L["Cooldown numbers"],
    barW = L["Bar width"], barH = L["Bar height"], growUp = L["Bars grow upwards"] }

-- the slash command stays English after the translated tip
local function Tip(text, slash) return text .. " |cffffd100" .. slash .. "|r" end

local function Checkbox(key, tip)
    local setting = Settings.RegisterAddOnSetting(category, "MEIOTIMERS_" .. key:upper(),
        key, ns.db, Settings.VarType.Boolean, LABEL[key], ns.DEFAULTS[key])
    Settings.CreateCheckbox(category, setting, tip)
    if setting.SetValueChangedCallback then
        setting:SetValueChangedCallback(function() ns.Changed() end)
    end
end

local function Slider(key, tip)
    local lim = ns.BAR_LIMITS[key]
    local setting = Settings.RegisterAddOnSetting(category, "MEIOTIMERS_" .. key:upper(),
        key, ns.db, Settings.VarType.Number, LABEL[key], ns.DEFAULTS[key])
    local options = Settings.CreateSliderOptions(lim[1], lim[2], lim[3])
    if MinimalSliderWithSteppersMixin then
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,
            function(v) return tostring(math.floor(v + 0.5)) end)
    end
    Settings.CreateSlider(category, setting, options, tip)
    if setting.SetValueChangedCallback then
        setting:SetValueChangedCallback(function() ns.Changed() end)
    end
end

local function Header(name, tip)
    if CreateSettingsListSectionHeaderInitializer then
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(name, tip))
    end
end

local function Button(label, text, fn, tip)
    if CreateSettingsButtonInitializer then
        local button = CreateSettingsButtonInitializer(label, text, fn, tip, true)
        layout:AddInitializer(button)
    end
end

local function Register()
    if category or not (Settings and Settings.RegisterVerticalLayoutCategory) then
        return
    end
    category, layout = Settings.RegisterVerticalLayoutCategory("MeioTimers")
    Header(L["Timers"], L["Drawn by the game itself, so they keep counting in combat."])
    Checkbox("bars", Tip(L["Bars for your crowd control (gold) and DoTs (violet) "
        .. "on your target, soonest to end first."], "/timers bars on||off"))
    Checkbox("focus", Tip(L["Bars for your focus."], "/timers focus on||off"))
    Slider("barW", Tip(L["How wide the target and focus bars are."],
        "/timers width <n>"))
    Slider("barH", Tip(L["How tall the bars are; the text gets bigger from 22."],
        "/timers height <n>"))
    Checkbox("growUp", Tip(L["New bars go above the first one instead of below, "
        .. "for frames near the bottom of the screen."], "/timers grow up||down"))
    Checkbox("debuffs", Tip(L["Big icons for debuffs on you with the time left "
        .. "and a border in the dispel colour."], "/timers debuffs on||off"))
    Header(L["Alerts"], L["In combat the game hides mob auras from addons: "
        .. "the sound when your CC leaves comes from the game, \"broke early\" "
        .. "shows only where auras can be read."])
    Checkbox("alerts", Tip(L["Say when your Fear, Banish, Polymorph or other "
        .. "crowd control ends or breaks."], "/timers alerts on||off"))
    Checkbox("soon", Tip(L["\"Fear ends in 3\" in the middle of the screen, "
        .. "timed from your cast. Requires crowd control alerts to be on."],
        "/timers soon on||off"))
    Checkbox("sound", Tip(L["A chime before and a tone when your crowd control ends. "
        .. "The tone also plays for the same spell cast by another player on your "
        .. "target or focus."], "/timers sound on||off"))
    Header(L["Action buttons"])
    Checkbox("numbers", Tip(L["Big outlined cooldown numbers on your action buttons, "
        .. "tenths under 3 seconds, none for the global cooldown. Turns on Blizzard's "
        .. "Show Numbers for Cooldowns."], "/timers numbers on||off"))
    Button(L["Try it"], L["Test"], function() ns.Test() end,
        Tip(L["Show sample timers and an alert for 10 seconds."], "/timers test"))
    Button(L["Move the frames"], L["Unlock"], function()
        if ns.Unlocked() then ns.Lock() else ns.Unlock() end
    end, Tip(L["Show the bars and icons to drag them; press again to lock."],
        "/timers unlock"))
    Button(L["Reset position"], L["Reset"], function() ns.ResetPositions() end,
        Tip(L["Put the frames back in their default places."], "/timers reset"))
    Settings.RegisterAddOnCategory(category)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    local ok, err = pcall(Register)
    if not ok then geterrorhandler()(err) end
end)

function ns.OpenSettings()
    if not category then return false end
    Settings.OpenToCategory(category:GetID())
    return true
end
