---@diagnostic disable: undefined-global
-- Tracks per-NPC claims and per-player cooldowns. There is no preallocated
-- list of targets — every ambient ped is fair game, so we key claims by
-- network id (assigned client-side via NetworkRegisterEntityAsNetworked).
local config = lib.load('shared.config')

local claims        = {}   ---@type table<integer, { src:integer, startedAt:integer }>
local bySource      = {}   ---@type table<integer, integer>  src -> netId
local cooldownUntil = {}   ---@type table<integer, integer>  src -> os.time() seconds

local M = {}

---@param netId integer
function M.getClaim(netId)
    return claims[netId]
end

---@param src integer
---@return integer? netId
function M.activeNetId(src)
    return bySource[src]
end

---Atomically claim an NPC for a player. Refuses if either the NPC is
---already claimed or the player already has an attempt running.
---@param src integer
---@param netId integer
---@return boolean
function M.claim(src, netId)
    if claims[netId]   then return false end
    if bySource[src]   then return false end
    claims[netId] = { src = src, startedAt = os.time() }
    bySource[src] = netId
    return true
end

---@param src integer
function M.release(src)
    local netId = bySource[src]
    if netId then claims[netId] = nil end
    bySource[src] = nil
end

---@param src integer
---@return integer remainingSeconds (0 when off cooldown)
function M.cooldownRemaining(src)
    local until_ = cooldownUntil[src] or 0
    local rem = until_ - os.time()
    if rem <= 0 then
        cooldownUntil[src] = nil
        return 0
    end
    return rem
end

---@param src integer
function M.startCooldown(src)
    cooldownUntil[src] = os.time() + config.cooldownSeconds
end

---@param src integer
function M.handleDisconnect(src)
    M.release(src)
    cooldownUntil[src] = nil
end

return M
