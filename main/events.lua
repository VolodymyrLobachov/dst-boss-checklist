-- Boss Checklist - detects that an event was completed (imported by modmain, acts on the server only).
--
-- Each event says in its `detect` what to watch (see bosschecklist/events): a game event on a
-- prefab or on every player, or just a prefab appearing in the world. This file only wires that
-- up, so a new event needs no code here.

local G = GLOBAL
local require = G.require

local Kind = require("bosschecklist/kind")
local Registry = require("bosschecklist/registry")

local function complete(event, inst, data)
    local check = event.detect.check
    if check ~= nil and not check(inst, data) then
        return
    end
    local tracker = G.TheWorld.components.bosschecklist_tracker
    if tracker ~= nil then
        tracker:SetDefeated(event.id) -- does nothing when the event is already recorded
    end
end

-- Returns the post-init fn that starts watching one event on a new entity.
local function watch(event)
    return function(inst)
        if not G.TheWorld.ismastersim then
            return
        end
        if event.detect.event == nil then
            -- The prefab appearing is the event. Wait a frame: an entity loaded from a save
            -- appears before the world's day is known, and the record should get the right day.
            inst:DoTaskInTime(0, function() complete(event, inst) end)
        else
            inst:ListenForEvent(event.detect.event, function(_, data) complete(event, inst, data) end)
        end
    end
end

for _, event in ipairs(Registry.list) do
    if Kind.of(event) == Kind.EVENT then
        if event.detect.player then
            AddPlayerPostInit(watch(event))
        else
            AddPrefabPostInit(event.detect.prefab, watch(event))
        end
    end
end
