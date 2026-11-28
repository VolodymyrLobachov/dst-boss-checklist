-- Checks the holiday definitions and how their titles are chosen.

local GameData = require("bosschecklist/gamedata")
local HOLIDAYS = require("bosschecklist/holidays")
local Kind = require("bosschecklist/kind")
local Registry = require("bosschecklist/registry")

-- The SPECIAL_EVENTS values of the game's holidays (constants.lua), without "none".
local GAME_HOLIDAYS =
{
    "hallowed_nights", "winters_feast", "crow_carnival",
    "year_of_the_gobbler", "year_of_the_varg", "year_of_the_pig", "year_of_the_carrat",
    "year_of_the_beefalo", "year_of_the_catcoon", "year_of_the_bunnyman", "year_of_the_dragonfly",
    "year_of_the_snake", "year_of_the_knight",
}

return function(T)
    T.suite("holidays")

    T.test("every holiday has the fields the book needs", function()
        for _, holiday in ipairs(HOLIDAYS) do
            local where = "holiday " .. tostring(holiday.id)
            T.truthy(type(holiday.id) == "string" and holiday.id:match("^[%w_]+$"), where .. ": id must be letters, digits, _")
            T.equal(Kind.of(holiday), Kind.HOLIDAY, where .. ": kind")
            for _, field in ipairs({ "special_event", "title", "icon", "summary" }) do
                T.truthy(type(holiday[field]) == "string" and holiday[field] ~= "", where .. ": needs " .. field)
            end
            T.truthy(type(holiday.todo) == "table" and #holiday.todo > 0, where .. ": needs todo lines")
            for _, line in ipairs(holiday.todo) do
                T.truthy(type(line) == "string" and line ~= "", where .. ": todo lines must be text")
            end
        end
    end)

    T.test("every game holiday is listed exactly once", function()
        local listed = {}
        for _, holiday in ipairs(HOLIDAYS) do
            T.truthy(listed[holiday.special_event] == nil, "listed twice: " .. holiday.special_event)
            listed[holiday.special_event] = true
        end
        local events = {}
        for special_event in pairs(listed) do
            events[#events + 1] = special_event
        end
        table.sort(events)
        local expected = {}
        for i, special_event in ipairs(GAME_HOLIDAYS) do
            expected[i] = special_event
        end
        table.sort(expected)
        T.equal(events, expected)
    end)

    T.test("a holiday takes the game's translated name, or its own title when the game has none", function()
        local winter = Registry.holiday_by_id.winters_feast
        local strings_ui = STRINGS.UI
        STRINGS.UI = { SPECIAL_EVENT_NAMES = { WINTERS_FEAST = "Fête d'hiver" } }
        T.equal(GameData.get_title(winter), "Fête d'hiver")
        STRINGS.UI = { SPECIAL_EVENT_NAMES = {} }
        T.equal(GameData.get_title(winter), "Winter's Feast")
        STRINGS.UI = strings_ui
        T.equal(GameData.get_title(winter), "Winter's Feast", "no STRINGS.UI at all")
    end)
end
