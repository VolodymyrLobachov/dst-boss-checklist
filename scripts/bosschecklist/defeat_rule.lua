-- Boss Checklist - when a boss made of several prefabs counts as defeated. Pure logic, no game calls.
--
--   no rule:     any one of its prefabs defeated is enough (most bosses have a single prefab)
--   require_all: every prefab in `prefabs` must be defeated (the Twins of Terror)
--   any_of:      a list of prefab groups; every prefab of any one group must be defeated
--                (Ink Blight comes either as a trio of different creatures or as another kind)

local DefeatRule = {}

local function all_defeated(prefabs, has_kill)
    for _, prefab in ipairs(prefabs) do
        if not has_kill(prefab) then
            return false
        end
    end
    return true
end

-- has_kill: fn(prefab) -> true once that prefab has been defeated in this world.
-- Called right after one of the boss's prefabs was defeated, so with no rule it is complete.
function DefeatRule.is_complete(boss, has_kill)
    if boss.any_of ~= nil then
        for _, group in ipairs(boss.any_of) do
            if all_defeated(group, has_kill) then
                return true
            end
        end
        return false
    end
    if boss.require_all then
        return all_defeated(boss.prefabs, has_kill)
    end
    return true
end

return DefeatRule
