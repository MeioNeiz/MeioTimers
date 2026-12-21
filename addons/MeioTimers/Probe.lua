-- /timers probe keeps client diagnostics for bug reports.
-- l10n: English only (we read these reports)
-- Read MeioTimersDB.probe from SavedVariables after /reload.
local _, ns = ...

local function YesNo(v, good)
    if v then return "|cff80ff80" .. (good or "yes") .. "|r" end
    return "|cffff8080no|r"
end

local function Containers()
    local made = 0
    for _, c in pairs(ns.barContainers) do
        if c then made = made + 1 end
    end
    if ns.DebuffsContainer() then made = made + 1 end
    return made
end

function ns.Probe()
    local db = ns.db
    local p = {}
    db.probe = p
    p.at = time()
    p.build = (GetBuildInfo and select(2, GetBuildInfo())) or "?"
    p.template = (C_XMLUtil and C_XMLUtil.GetTemplateInfo
        and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate")) and true or false
    p.containers = Containers()
    p.containerError = ns.containerError
    p.initErrors = CopyTable(ns.initErrors)
    p.engine = ns.EngineCount()
    p.engineError = ns.engineError
    p.classCC = #ns.ClassCC()
    p.cvar = GetCVar("countdownForCooldowns")
    p.styled = ns.StyledCount()
    p.scan = ns.lastScan and CopyTable(ns.lastScan) or {}
    p.nowTarget = ns.ScanCC("target") ~= nil
    p.combat = InCombatLockdown() and true or false
    p.alerts = CopyTable(ns.alertLog)
    p.learned = CopyTable(db.learned)
    p.retired = ns.retired

    local say = ns.Say
    say("probe (saved to MeioTimersDB.probe on /reload)")
    local errs = {}
    for k, v in pairs(p.initErrors) do errs[#errs + 1] = k .. ": " .. v end
    print("  aura containers: " .. p.containers .. " made" .. (p.template and "" or
        " |cffff8080(no CustomAuraContainerTemplate)|r") .. (p.containerError and
        (" |cffff8080" .. p.containerError .. "|r") or "") .. (#errs > 0 and
        (" |cffff8080" .. table.concat(errs, "; ") .. "|r") or ""))
    print("  game sound when your CC leaves: " .. (p.engine > 0 and
        ("|cff80ff80" .. p.engine .. " registered|r for " .. p.classCC .. " spells")
        or ("|cffff8080none|r "
        .. (p.engineError or "(alerts or sound off?)"))))
    local t = p.scan.target
    print("  your CC on target readable now: " .. YesNo(p.nowTarget) .. ", last scan: "
        .. (t and ((t.readable and "readable" or "hidden") .. (t.combat and " in combat"
        or " out of combat")) or "none yet"))
    local learned = {}
    for id, d in pairs(p.learned) do
        learned[#learned + 1] = (ns.CC[id] and ns.SpellName(id) or id) .. " " .. d .. "s"
    end
    table.sort(learned)
    print("  CC lengths read off mobs: " .. (#learned > 0 and table.concat(learned, ", ")
        or "none yet (base lengths used)"))
    print("  cooldown numbers: CVar " .. tostring(p.cvar) .. ", " .. p.styled
        .. " buttons styled")
end
