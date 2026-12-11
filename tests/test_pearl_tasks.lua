-- Checks Pearl's task list, how her progress is read from the game and its text format.

local PearlTasks = require("bosschecklist/pearl_tasks")
local EVENTS = require("bosschecklist/events")

-- The ids of TASKS in prefabs/hermitcrab.lua (13 is unused there).
local GAME_TASK_IDS = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16, 17, 18 }

-- A Pearl as the game has her: friendlevels with flags for every task, and the heavy fish count.
local function pearl(level, done_ids, heavyfish)
    local friendlytasks = {}
    for _, id in ipairs(GAME_TASK_IDS) do
        friendlytasks[id] = { complete = false }
    end
    for _, id in ipairs(done_ids) do
        friendlytasks[id].complete = true
    end
    return { components = { friendlevels = { level = level, friendlytasks = friendlytasks } }, heavyfish = heavyfish }
end

local function set(ids)
    local result = {}
    for _, id in ipairs(ids) do
        result[id] = true
    end
    return result
end

return function(T)
    T.suite("pearl_tasks")

    T.test("lists every task of the game once, with a title and how to do it", function()
        local seen = {}
        for _, task in ipairs(PearlTasks.list) do
            T.truthy(not seen[task.id], "task " .. tostring(task.id) .. " is listed twice")
            seen[task.id] = true
            T.truthy(type(task.title) == "string" and task.title ~= "", "task " .. task.id .. ": needs title")
            T.truthy(type(task.how) == "string" and task.how ~= "", "task " .. task.id .. ": needs how")
        end
        T.equal(seen, set(GAME_TASK_IDS), "task ids")
        T.equal(#PearlTasks.list, #GAME_TASK_IDS, "no task listed twice under another id")
    end)

    T.test("lists the house first, since the Pearl needs it", function()
        T.equal({ PearlTasks.list[1].id, PearlTasks.list[2].id, PearlTasks.list[3].id }, { 1, 2, 3 })
    end)

    T.test("reads the progress of a Pearl as the game has her", function()
        T.equal(PearlTasks.read(pearl(4, { 1, 4, 14 }, 2)), { level = 4, done = set({ 1, 4, 14 }), heavy_fish = 2 })
        T.equal(PearlTasks.read(pearl(0, {}, nil)), { level = 0, done = {}, heavy_fish = 0 })
    end)

    T.test("reads nothing instead of failing when the game data is not as expected", function()
        local broken =
        {
            "nil", {}, { components = {} }, { components = { friendlevels = {} } },
            { components = { friendlevels = { level = "3", friendlytasks = {} } } },
            { components = { friendlevels = { level = 3, friendlytasks = 7 } } },
        }
        T.equal(PearlTasks.read(nil), nil, "nil")
        for i, inst in ipairs(broken) do
            local ok, result = pcall(PearlTasks.read, inst)
            T.truthy(ok, "case " .. i .. " failed: " .. tostring(result))
            T.equal(result, nil, "case " .. i)
        end
        -- Odd task entries are only "not done".
        local odd = pearl(2, {}, "many")
        odd.components.friendlevels.friendlytasks[4] = "done"
        T.equal(PearlTasks.read(odd), { level = 2, done = {}, heavy_fish = 0 })
    end)

    T.test("encodes ids sorted, and decodes what it encodes", function()
        local state = { level = 7, done = set({ 18, 3, 1, 8 }), heavy_fish = 0 }
        T.equal(PearlTasks.encode(state), "7|1,3,8,18|0")
        T.equal(PearlTasks.decode(PearlTasks.encode(state)), state)
        T.equal(PearlTasks.decode("0||3"), { level = 0, done = {}, heavy_fish = 3 })
        T.equal(PearlTasks.encode(nil), "")
    end)

    T.test("decodes anything else to nil, drops unknown ids and keeps the level in range", function()
        for _, bad in ipairs({ "", "junk", "7|1,2", "a|1|0" }) do
            T.equal(PearlTasks.decode(bad), nil, string.format("%q", bad))
        end
        T.equal(PearlTasks.decode(nil), nil, "nil")
        T.equal(PearlTasks.decode("99|1,13,99|1"), { level = 10, done = set({ 1 }), heavy_fish = 1 })
    end)

    T.test("counts the listed tasks that are done", function()
        T.equal(PearlTasks.count_done({ level = 3, done = set({ 1, 2, 18 }), heavy_fish = 0 }), 3)
        T.equal(PearlTasks.count_done({ level = 0, done = {}, heavy_fish = 0 }), 0)
    end)

    T.test("Pearl's Pearl is the event page that shows the checklist", function()
        local with_tasks = {}
        for _, event in ipairs(EVENTS) do
            if event.pearl_tasks then
                with_tasks[#with_tasks + 1] = event.id
            end
        end
        T.equal(with_tasks, { "hermit_pearl" })
    end)
end
