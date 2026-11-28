-- Checks the event definitions: a typo in events.lua should fail here, not in the game.

local EVENTS = require("bosschecklist/events")
local Kind = require("bosschecklist/kind")
local Registry = require("bosschecklist/registry")

local function by_id(id)
    for _, event in ipairs(EVENTS) do
        if event.id == id then
            return event
        end
    end
    error("no event with id " .. id)
end

-- A stage that has just performed `script`, as components/stageactingprop.lua leaves it.
local function stage(script)
    return { components = { stageactingprop = { script = script } } }
end

-- A player who has just finished a JIMBO game with this score.
local function balatro_player(score)
    return { sg = { statemem = { target = { _currentgame = { score = score } } } } }
end

return function(T)
    T.suite("events")

    T.test("every event has the fields the book and the detection need", function()
        for _, event in ipairs(EVENTS) do
            local where = "event " .. tostring(event.id)
            T.truthy(type(event.id) == "string" and event.id:match("^[%w_]+$"), where .. ": id must be letters, digits, _")
            T.equal(Kind.of(event), Kind.EVENT, where .. ": kind")
            T.truthy(event.title ~= nil or event.title_prefab ~= nil, where .. ": needs title or title_prefab")
            T.truthy(type(event.scrapbook) == "string", where .. ": needs scrapbook")
            for _, field in ipairs({ "category", "location", "when", "summon", "tips" }) do
                T.truthy(type(event[field]) == "string" and event[field] ~= "", where .. ": needs " .. field)
            end
        end
    end)

    T.test("every detect names one thing to watch and is well formed", function()
        for _, event in ipairs(EVENTS) do
            local where = "event " .. event.id
            local detect = event.detect
            T.truthy(type(detect) == "table", where .. ": needs detect")
            T.truthy((type(detect.prefab) == "string") ~= (detect.player == true), where .. ": needs exactly one of prefab, player")
            T.truthy(detect.event == nil or type(detect.event) == "string", where .. ": event must be a string")
            T.truthy(not detect.player or detect.event ~= nil, where .. ": a player detect needs an event")
            T.truthy(detect.check == nil or type(detect.check) == "function", where .. ": check must be a function")
        end
    end)

    T.test("checks say no instead of failing when game data is missing", function()
        for _, event in ipairs(EVENTS) do
            local check = event.detect.check
            if check ~= nil then
                local ok, result = pcall(check, {}, nil)
                T.truthy(ok, "event " .. event.id .. ": check failed: " .. tostring(result))
                T.equal(result == true, false, "event " .. event.id .. ": check passed on empty data")
            end
        end
    end)

    T.test("the registry lists the bosses first, then every event, and finds events by id", function()
        -- The book opens on the last boss once every boss is defeated: Registry.bosses must be
        -- exactly the start of Registry.list, and the events follow it.
        for i, boss in ipairs(Registry.bosses) do
            T.equal(Registry.list[i], boss)
        end
        for i, event in ipairs(EVENTS) do
            T.equal(Registry.list[#Registry.bosses + i], event)
            -- Sync and manual marking accept only ids in by_id.
            T.equal(Registry.by_id[event.id], event)
        end
        T.equal(#Registry.list, #Registry.bosses + #EVENTS)
    end)

    T.test("the Moon Stone counts only when the charge ends with a Moon Caller's Staff", function()
        local check = by_id("moonbase").detect.check
        local stone = { components = { pickable = { product = "opalstaff" } } }
        T.equal(check(stone, { name = "mooncharge" }), true)
        T.equal(check(stone, { name = "mooncharge2" }), false)
        stone.components.pickable.product = "yellowstaff"
        T.equal(check(stone, { name = "mooncharge" }), false)
    end)

    T.test("JIMBO counts a finished game but not running away", function()
        local check = by_id("balatro").detect.check
        T.equal(check(balatro_player(1)), true)
        T.equal(check(balatro_player(8)), true)
        T.equal(check(balatro_player(9)), false, "rank 9 is the ran-away prize")
        T.equal(check(balatro_player(nil)), false, "closed before playing")
    end)

    T.test("a play counts only for its last scene, without errors", function()
        local doll = by_id("play_the_doll").detect.check
        T.equal(doll(stage("ACT3_SCENE9"), {}), true)
        T.equal(doll(stage("ACT1_SCENE1"), {}), false)
        T.equal(doll(stage("BLACKSMITH_SOLILOQUY"), {}), false, "a monologue is not the play")
        T.equal(doll(stage("ACT3_SCENE9"), { error = "BAD_COSTUMES" }), false)
        T.equal(by_id("play_the_veil").detect.check(stage("THEVEIL"), {}), true)
        T.equal(by_id("play_the_vault").detect.check(stage("THEVAULT"), {}), true)
    end)

    T.test("each rift event counts only its own kind of rift", function()
        local lunar = by_id("lunar_rift").detect.check
        local shadow = by_id("shadow_rift").detect.check
        local lunar_data = { rift = { prefab = "lunarrift_portal" } }
        T.equal(lunar(nil, lunar_data), true)
        T.equal(shadow(nil, lunar_data), false)
        T.equal(shadow(nil, { rift = { prefab = "shadowrift_portal" } }), true)
    end)
end
