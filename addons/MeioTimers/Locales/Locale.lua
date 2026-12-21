-- English keys double as the fallback when Locales/<code>.lua lacks a translation.
local _, ns = ...

ns.L = setmetatable({}, { __index = function(_, key) return key end })
