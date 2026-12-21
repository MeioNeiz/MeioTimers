-- Crowd control spells players cast: spell ID -> { name, base duration (s), class }.
-- From SpellName/SpellMisc/SpellDuration/SpellClassOptions in workbench/cache/db.
-- Player ranks include Forever's own ranks (4xxxxx, 1324xxx). Base durations exclude
-- talents and diminishing returns. Freezing Trap uses the aura IDs of its effects.
-- l10n: English only (names are a fallback: ns.SpellName asks the client for its own)
local _, ns = ...

ns.CC = {
    -- Banish (WARLOCK)
    [710] = { "Banish", 20, "WARLOCK" },
    [18647] = { "Banish", 30, "WARLOCK" },
    [457569] = { "Banish", 20, "WARLOCK" },
    [465352] = { "Banish", 30, "WARLOCK" },
    [1324462] = { "Banish", 20, "WARLOCK" },
    [1324463] = { "Banish", 30, "WARLOCK" },
    -- Blind (ROGUE)
    [2094] = { "Blind", 10, "ROGUE" },
    [21060] = { "Blind", 10, "ROGUE" },
    [1324477] = { "Blind", 10, "ROGUE" },
    -- Entangling Roots (DRUID)
    [339] = { "Entangling Roots", 12, "DRUID" },
    [1062] = { "Entangling Roots", 15, "DRUID" },
    [5195] = { "Entangling Roots", 18, "DRUID" },
    [5196] = { "Entangling Roots", 21, "DRUID" },
    [9852] = { "Entangling Roots", 24, "DRUID" },
    [9853] = { "Entangling Roots", 27, "DRUID" },
    [19970] = { "Entangling Roots", 27, "DRUID" },
    [19971] = { "Entangling Roots", 24, "DRUID" },
    [19972] = { "Entangling Roots", 21, "DRUID" },
    [19973] = { "Entangling Roots", 18, "DRUID" },
    [19974] = { "Entangling Roots", 15, "DRUID" },
    [19975] = { "Entangling Roots", 12, "DRUID" },
    -- Fear (WARLOCK)
    [5782] = { "Fear", 10, "WARLOCK" },
    [6213] = { "Fear", 15, "WARLOCK" },
    [6215] = { "Fear", 20, "WARLOCK" },
    [1324448] = { "Fear", 10, "WARLOCK" },
    [1324451] = { "Fear", 15, "WARLOCK" },
    [1324453] = { "Fear", 20, "WARLOCK" },
    -- Freezing Trap (HUNTER)
    [3355] = { "Freezing Trap", 10, "HUNTER" },
    [14308] = { "Freezing Trap", 15, "HUNTER" },
    [14309] = { "Freezing Trap", 20, "HUNTER" },
    [1324500] = { "Freezing Trap", 10, "HUNTER" },
    [1324501] = { "Freezing Trap", 15, "HUNTER" },
    [1324502] = { "Freezing Trap", 20, "HUNTER" },
    -- Hibernate (DRUID)
    [2637] = { "Hibernate", 20, "DRUID" },
    [18657] = { "Hibernate", 30, "DRUID" },
    [18658] = { "Hibernate", 40, "DRUID" },
    -- Howl of Terror (WARLOCK)
    [5484] = { "Howl of Terror", 10, "WARLOCK" },
    [17928] = { "Howl of Terror", 15, "WARLOCK" },
    -- Intimidating Shout (WARRIOR)
    [5246] = { "Intimidating Shout", 8, "WARRIOR" },
    [19134] = { "Intimidating Shout", 8, "WARRIOR" },
    [20511] = { "Intimidating Shout", 8, "WARRIOR" },
    [29544] = { "Intimidating Shout", 8, "WARRIOR" },
    [1213465] = { "Intimidating Shout", 8, "WARRIOR" },
    [1270811] = { "Intimidating Shout", 5, "WARRIOR" },
    -- Polymorph (MAGE)
    [118] = { "Polymorph", 20, "MAGE" },
    [12824] = { "Polymorph", 30, "MAGE" },
    [12825] = { "Polymorph", 40, "MAGE" },
    [12826] = { "Polymorph", 50, "MAGE" },
    [28271] = { "Polymorph", 50, "MAGE" },
    [28272] = { "Polymorph", 50, "MAGE" },
    [29124] = { "Polymorph", 20, "MAGE" },
    -- Polymorph: Cow (MAGE)
    [28270] = { "Polymorph: Cow", 50, "MAGE" },
    -- Psychic Scream (PRIEST)
    [8122] = { "Psychic Scream", 8, "PRIEST" },
    [8124] = { "Psychic Scream", 8, "PRIEST" },
    [10888] = { "Psychic Scream", 8, "PRIEST" },
    [10890] = { "Psychic Scream", 8, "PRIEST" },
    [15398] = { "Psychic Scream", 8, "PRIEST" },
    [27610] = { "Psychic Scream", 8, "PRIEST" },
    -- Repentance (PALADIN)
    [20066] = { "Repentance", 6, "PALADIN" },
    [1324538] = { "Repentance", 6, "PALADIN" },
    -- Sap (ROGUE)
    [2070] = { "Sap", 35, "ROGUE" },
    [6770] = { "Sap", 25, "ROGUE" },
    [11297] = { "Sap", 45, "ROGUE" },
    [1324482] = { "Sap", 25, "ROGUE" },
    [1324483] = { "Sap", 35, "ROGUE" },
    [1324484] = { "Sap", 45, "ROGUE" },
    -- Scare Beast (HUNTER)
    [1324506] = { "Scare Beast", 10, "HUNTER" },
    [1324507] = { "Scare Beast", 15, "HUNTER" },
    [1324510] = { "Scare Beast", 20, "HUNTER" },
    -- Seduction (WARLOCK)
    [6358] = { "Seduction", 15, "WARLOCK" },
    -- Shackle Undead (PRIEST)
    [9484] = { "Shackle Undead", 30, "PRIEST" },
    [9485] = { "Shackle Undead", 40, "PRIEST" },
    [10955] = { "Shackle Undead", 50, "PRIEST" },
    [1324415] = { "Shackle Undead", 30, "PRIEST" },
    [1324420] = { "Shackle Undead", 40, "PRIEST" },
    [1324422] = { "Shackle Undead", 50, "PRIEST" },
    -- Turn Undead (PALADIN)
    [2878] = { "Turn Undead", 10, "PALADIN" },
    [5627] = { "Turn Undead", 15, "PALADIN" },
    [10326] = { "Turn Undead", 20, "PALADIN" },
    [1324543] = { "Turn Undead", 10, "PALADIN" },
    [1324545] = { "Turn Undead", 15, "PALADIN" },
    [1324546] = { "Turn Undead", 20, "PALADIN" },
    -- Wyvern Sting (HUNTER)
    [24335] = { "Wyvern Sting", 12, "HUNTER" },
    [24336] = { "Wyvern Sting", 12, "HUNTER" },
    [26180] = { "Wyvern Sting", 12, "HUNTER" },
    [1215753] = { "Wyvern Sting", 12, "HUNTER" },
}
