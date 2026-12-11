-- Boss Checklist - sending to the other shards (surface <-> caves), shared by main/sync and
-- main/pearl. The handlers themselves are added in those files with AddShardModRPCHandler.

local Config = require("bosschecklist/config")

local ShardRpc = {}

ShardRpc.STARTUP_DELAY = 5 -- seconds after the world starts; gives the other shards time to connect

-- True when a shard RPC came from this shard itself: sending to all shards includes the sender.
function ShardRpc.is_from_this_shard(shard_id)
    return TheShard ~= nil and tostring(shard_id) == tostring(TheShard:GetShardId())
end

-- Sends the shard RPC `name` to one shard, or to all other shards when shard_id is nil.
-- Protected call: in a world without caves there is nobody to send to.
function ShardRpc.send(name, shard_id, ...)
    local ok, err = pcall(SendModRPCToShard, GetShardModRPC(Config.RPC_NAMESPACE, name), shard_id, ...)
    if not ok then
        print("[Boss Checklist] Shard RPC failed: " .. tostring(err))
    end
end

return ShardRpc
