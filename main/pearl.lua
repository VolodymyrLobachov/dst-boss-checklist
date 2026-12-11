-- Boss Checklist - Pearl's task progress for the book (imported by modmain).
--   the shard with Pearl : reads her progress (bosschecklist/pearl_tasks) when it changes
--   server -> clients    : net_string on the world network entity
--   shard <-> shard      : shard RPC, so players in the caves see it too
-- Nothing is saved: the game keeps the progress, and the surface sends it again after a restart.

local G = GLOBAL
local require = G.require

local Config = require("bosschecklist/config")
local PearlTasks = require("bosschecklist/pearl_tasks")
local ShardRpc = require("bosschecklist/shard_rpc")

local pearl = nil -- the live Pearl, on the shard that has her (the surface)

local function get_netvar()
    local net = G.TheWorld ~= nil and G.TheWorld.net or nil
    return net ~= nil and net.bosschecklist_pearl or nil
end

local function set_netvar(encoded)
    local netvar = get_netvar()
    if netvar ~= nil and netvar:value() ~= encoded then
        netvar:set(encoded)
    end
end

local function get_encoded()
    return pearl ~= nil and pearl:IsValid() and PearlTasks.encode(PearlTasks.read(pearl)) or ""
end

local function publish()
    local encoded = get_encoded()
    set_netvar(encoded)
    ShardRpc.send("PearlTasks", nil, encoded, false)
end

local function add_net_var(inst)
    inst.bosschecklist_pearl = G.net_string(inst.GUID, "bosschecklist.pearl", "bosschecklist_pearl_dirty")
    if G.TheWorld ~= nil and G.TheWorld.ismastersim then
        -- Pearl may have been read before this entity existed; fill it in once it does.
        inst:DoTaskInTime(0, function()
            if pearl ~= nil then
                set_netvar(get_encoded())
            end
        end)
    end
end
AddPrefabPostInit("forest_network", add_net_var)
AddPrefabPostInit("cave_network", add_net_var)

AddPrefabPostInit("hermitcrab", function(inst)
    if not G.TheWorld.ismastersim then
        return
    end
    pearl = inst
    -- Her task flags are loaded after her level (friendlevels LoadPostPass), and the house tasks
    -- of old saves are set without an event, so the first read waits a frame.
    inst:DoTaskInTime(0, publish)
    inst:ListenForEvent("friend_level_changed", publish)
    inst:ListenForEvent("friend_task_complete", publish)
    -- She weighs every fish she is given; the heavy fish count changes then.
    inst:ListenForEvent("use_pocket_scale", publish)
    inst:ListenForEvent("onremove", function()
        if pearl == inst then
            pearl = nil
        end
    end)
end)

AddShardModRPCHandler(Config.RPC_NAMESPACE, "PearlTasks", function(shard_id, encoded, wants_reply)
    if ShardRpc.is_from_this_shard(shard_id) or type(encoded) ~= "string" then
        return
    end
    if pearl == nil and encoded ~= "" then
        set_netvar(encoded)
    end
    if wants_reply and pearl ~= nil then
        -- Reply only to the shard that asked, and without asking back, so this never loops.
        ShardRpc.send("PearlTasks", shard_id, get_encoded(), false)
    end
end)

-- Whichever shard starts later starts the exchange, so the start order does not matter.
AddPrefabPostInit("world", function(inst)
    if not inst.ismastersim then
        return
    end
    inst:DoTaskInTime(ShardRpc.STARTUP_DELAY, function()
        ShardRpc.send("PearlTasks", nil, get_encoded(), true)
    end)
end)
