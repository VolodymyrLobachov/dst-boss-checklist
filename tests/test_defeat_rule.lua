local DefeatRule = require("bosschecklist/defeat_rule")

-- A has_kill for a world where these prefabs have been defeated.
local function killed(...)
    local set = {}
    for _, prefab in ipairs({ ... }) do
        set[prefab] = true
    end
    return function(prefab) return set[prefab] == true end
end

return function(T)
    T.suite("defeat_rule")

    T.test("a boss without a rule is defeated as soon as one of its prefabs is", function()
        T.equal(DefeatRule.is_complete({ prefabs = { "deerclops" } }, killed("deerclops")), true)
    end)

    T.test("require_all needs every prefab", function()
        local twins = { prefabs = { "twin1", "twin2" }, require_all = true }
        T.equal(DefeatRule.is_complete(twins, killed("twin1")), false)
        T.equal(DefeatRule.is_complete(twins, killed("twin1", "twin2")), true)
    end)

    T.test("any_of needs every prefab of one group, from either group", function()
        local blight = { prefabs = { "hands", "horns", "wings", "mouth" }, any_of = { { "hands", "horns", "wings" }, { "mouth" } } }
        T.equal(DefeatRule.is_complete(blight, killed("hands", "horns")), false, "two of the trio")
        T.equal(DefeatRule.is_complete(blight, killed("hands", "horns", "wings")), true, "the whole trio")
        T.equal(DefeatRule.is_complete(blight, killed("mouth")), true, "the other kind")
        T.equal(DefeatRule.is_complete(blight, killed("hands", "mouth")), true)
    end)
end
