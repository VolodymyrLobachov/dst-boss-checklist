-- Boss Checklist - lookup tables over the definitions of everything the book tracks:
-- bosses and mini-bosses (bosschecklist/bosses), then events (bosschecklist/events).
-- Holidays (bosschecklist/holidays) are listed apart: they are shown, but never tracked or marked.

local BOSSES = require("bosschecklist/bosses")
local EVENTS = require("bosschecklist/events")
local HOLIDAYS = require("bosschecklist/holidays")

local Registry =
{
    bosses = BOSSES,    -- array: bosses and mini-bosses in progression order (the start of `list`)
    list = {},          -- array: bosses in progression order, then events in file order
    by_id = {},         -- [id] = tracked definition (what may be saved, synced and marked)
    by_prefab = {},     -- [prefab] = { boss, ... }, for kill detection (events have no prefabs)
    holidays = HOLIDAYS, -- array, in file order
    holiday_by_id = {},  -- [id] = holiday
}

for _, definitions in ipairs({ BOSSES, EVENTS }) do
    for _, definition in ipairs(definitions) do
        Registry.list[#Registry.list + 1] = definition
    end
end

for _, boss in ipairs(Registry.list) do
    assert(Registry.by_id[boss.id] == nil, "Boss Checklist: duplicate id " .. tostring(boss.id))
    Registry.by_id[boss.id] = boss
    for _, prefab in ipairs(boss.prefabs or {}) do
        local bosses = Registry.by_prefab[prefab]
        if bosses == nil then
            bosses = {}
            Registry.by_prefab[prefab] = bosses
        end
        bosses[#bosses + 1] = boss
    end
end

for _, holiday in ipairs(HOLIDAYS) do
    -- Holiday ids share the book's selection with the tracked ids, so they must not clash.
    assert(Registry.by_id[holiday.id] == nil and Registry.holiday_by_id[holiday.id] == nil,
        "Boss Checklist: holiday id clashes " .. tostring(holiday.id))
    Registry.holiday_by_id[holiday.id] = holiday
end

return Registry
