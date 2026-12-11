-- Boss Checklist - Pearl's (the Crabby Hermit's) tasks: the list shown in the book, reading her
-- progress from the game, and its text format for the netvar and shard sync.
--   { level = 7, done = { [1] = true, [4] = true }, heavy_fish = 2 }  <->  "7|1,4|2"
--
-- Facts from prefabs/hermitcrab.lua (build 765779): the task ids are the game's TASKS numbers,
-- which its saves rely on, so they never change (13 is unused). Each task done for the first
-- time raises her friendship by one level, up to 10. At level 10, with the house fully fixed,
-- she gives her Pearl once.

local PearlTasks = {}

PearlTasks.MAX_LEVEL = 10        -- #friendlevelrewards
PearlTasks.HEAVY_FISH_ID = 8     -- GIVE_HEAVY_FISH, done on the 5th heavy fish
PearlTasks.HEAVY_FISH_NEEDED = 5

-- In the order the book shows them: the house first, because the Pearl needs it.
PearlTasks.list =
{
    {
        id = 1,
        title = "Fix her house (stage 1)",
        how = "Build the first stage of her house: 10 Cookie Cutter Shells, 10 Boards and 1 Fireflies.",
    },
    {
        id = 2,
        title = "Fix her house (stage 2)",
        how = "Build the second stage: 10 Marble, 5 Cut Stone and 3 Light Bulbs.",
    },
    {
        id = 3,
        title = "Fix her house (stage 3)",
        how = "Build the last stage: 10 Moon Rocks, 5 Rope and 5 Carpeted Flooring. Needed for the Pearl.",
    },
    {
        id = 4,
        title = "Plant flowers",
        how = "Plant Butterflies on her island until there are at least 10 flowers on it.",
    },
    {
        id = 5,
        title = "Clear the junk from the water",
        how = "Raise every sunken object around her island with a Pinchin' Winch.",
    },
    {
        id = 6,
        title = "Plant berry bushes",
        how = "Have at least 8 healthy berry bushes on her island, then fertilize one of them.",
    },
    {
        id = 7,
        title = "Fill her drying racks",
        how = "Hang at least 6 pieces of meat on the drying racks on her island.",
    },
    {
        id = PearlTasks.HEAVY_FISH_ID,
        title = "Bring her big fish",
        how = "Give her 5 heavy fish (the scale shows heavy). The four seasonal fish below do not count.",
    },
    {
        id = 9,
        title = "Remove the Lureplant",
        how = "Kill the Lureplant that grows on her island. Ones planted by players do not count.",
    },
    {
        id = 10,
        title = "Give her an umbrella",
        how = "Give her an umbrella while it is raining.",
    },
    {
        id = 11,
        title = "Give her warm clothes",
        how = "Give her winter clothing (e.g. a Puffy Vest) while it is snowing.",
    },
    {
        id = 12,
        title = "Give her a Flower Salad",
        how = "Cook a Flower Salad and give it to her.",
    },
    {
        id = 14,
        title = "Heavy Ice Bream",
        how = "Give her a heavy Ice Bream, caught in winter.",
    },
    {
        id = 15,
        title = "Heavy Scorching Sunfish",
        how = "Give her a heavy Scorching Sunfish, caught in summer.",
    },
    {
        id = 16,
        title = "Heavy Bloomfin Tuna",
        how = "Give her a heavy Bloomfin Tuna, caught in spring.",
    },
    {
        id = 17,
        title = "Heavy Fallounder",
        how = "Give her a heavy Fallounder, caught in autumn.",
    },
    {
        id = 18,
        title = "Give her a chair",
        how = "Build a chair on her island and let her sit in it. Stools do not count.",
    },
}

local KNOWN_IDS = {}
for _, task in ipairs(PearlTasks.list) do
    KNOWN_IDS[task.id] = true
end

local function clamp_level(level)
    return math.max(0, math.min(PearlTasks.MAX_LEVEL, math.floor(level)))
end

-- The state of the live Pearl (the "hermitcrab" entity), or nil when it cannot be read.
-- Reads game internals, so anything unexpected means "no data", never an error.
function PearlTasks.read(hermitcrab)
    local components = type(hermitcrab) == "table" and hermitcrab.components or nil
    local friendlevels = type(components) == "table" and components.friendlevels or nil
    if type(friendlevels) ~= "table" or type(friendlevels.level) ~= "number"
        or type(friendlevels.friendlytasks) ~= "table" then
        return nil
    end
    local done = {}
    for id in pairs(KNOWN_IDS) do
        local task = friendlevels.friendlytasks[id]
        if type(task) == "table" and task.complete == true then
            done[id] = true
        end
    end
    local heavy_fish = type(hermitcrab.heavyfish) == "number" and math.floor(hermitcrab.heavyfish) or 0
    return { level = clamp_level(friendlevels.level), done = done, heavy_fish = math.max(0, heavy_fish) }
end

function PearlTasks.encode(state)
    if state == nil then
        return ""
    end
    local ids = {}
    for id in pairs(state.done) do
        ids[#ids + 1] = id
    end
    table.sort(ids) -- stable output, so an unchanged state does not dirty the netvar
    return string.format("%d|%s|%d", state.level, table.concat(ids, ","), state.heavy_fish or 0)
end

-- Returns the state, or nil for anything that is not an encoded state.
function PearlTasks.decode(str)
    if type(str) ~= "string" then
        return nil
    end
    local level, ids, heavy_fish = string.match(str, "^(%d+)|([%d,]*)|(%d+)$")
    if level == nil then
        return nil
    end
    local done = {}
    for digits in string.gmatch(ids, "%d+") do
        local id = tonumber(digits)
        if KNOWN_IDS[id] then
            done[id] = true
        end
    end
    return { level = clamp_level(tonumber(level)), done = done, heavy_fish = tonumber(heavy_fish) }
end

function PearlTasks.count_done(state)
    local count = 0
    for _, task in ipairs(PearlTasks.list) do
        if state.done[task.id] then
            count = count + 1
        end
    end
    return count
end

return PearlTasks
