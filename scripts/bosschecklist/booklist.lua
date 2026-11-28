-- Boss Checklist - the rows of the book's left page and the progress counter, for the selected tab.
-- Pure logic, no game calls.
--
-- A tab is BookList.ALL or one Kind.*.

local Kind = require("bosschecklist/kind")

local BookList =
{
    ALL = "all", -- the tab that lists every kind
}

-- The kinds a tab lists: { [Kind.*] = true }.
local function filters_for(tab)
    if tab ~= BookList.ALL then
        return { [tab] = true }
    end
    local filters = {}
    for _, kind in ipairs(Kind.ORDER) do
        filters[kind] = true
    end
    return filters
end

local function is_shown(entry, filters)
    return filters[Kind.of(entry)] == true
end

local function add_holidays(rows, holidays, filters, active, want_active)
    for _, holiday in ipairs(holidays or {}) do
        local is_active = active[holiday.id] == true
        if is_active == want_active and is_shown(holiday, filters) then
            rows[#rows + 1] = { entry = holiday, active = is_active }
        end
    end
end

-- entries:  tracked definitions in book order (Registry.list)
-- tab:      the selected tab
-- holidays: holiday definitions (Registry.holidays), may be nil
-- active:   { [holiday.id] = true } for the holidays running in this world, may be nil
-- Returns an array of rows, in this order: running holidays, tracked entries, other holidays.
--   tracked entry: { entry = def, index = i }, where i is its index in `entries` (and so in the
--                  progression state)
--   holiday:       { entry = def, active = bool }
function BookList.build(entries, tab, holidays, active)
    local filters = filters_for(tab)
    active = active or {}
    local rows = {}
    add_holidays(rows, holidays, filters, active, true)
    for i, entry in ipairs(entries) do
        if is_shown(entry, filters) then
            rows[#rows + 1] = { entry = entry, index = i }
        end
    end
    add_holidays(rows, holidays, filters, active, false)
    return rows
end

-- defeated: { [id] = day }. Returns done, total over the tracked entries the tab shows (holidays
-- are never counted).
function BookList.count(entries, defeated, tab)
    local filters = filters_for(tab)
    local done, total = 0, 0
    for _, entry in ipairs(entries) do
        if is_shown(entry, filters) then
            total = total + 1
            if defeated[entry.id] ~= nil then
                done = done + 1
            end
        end
    end
    return done, total
end

-- Row number of the entry with this id, or nil when it is not in `rows`.
function BookList.find_row(rows, id)
    for row_index, row in ipairs(rows) do
        if row.entry.id == id then
            return row_index
        end
    end
    return nil
end

return BookList
