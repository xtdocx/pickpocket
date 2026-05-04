---@diagnostic disable: undefined-global
local config   = lib.load('shared.config')
local registry = lib.load('server.modules.registry')
local rewards  = lib.load('server.modules.rewards')
local police   = lib.load('server.modules.police')

local M = {}

---@param tierKey string|nil
---@return table tier
local function resolveTier(tierKey)
    return config.tiers[tierKey] or config.tiers.default
end

---@param src integer
---@param netId integer
---@return boolean ok, string? reason
function M.startAttempt(src, netId)
    if registry.cooldownRemaining(src) > 0 then return false, 'on_cooldown' end
    if registry.activeNetId(src)             then return false, 'already_in_attempt' end
    if registry.getClaim(netId)              then return false, 'in_progress' end
    if not registry.claim(src, netId)        then return false, 'race' end
    return true
end

---@param src integer
---@param netId integer    must match the active claim
---@param tierKey string   client-reported ped tier — chooses payout & alert weights
---@param success boolean  bl_ui minigame outcome
---@param coords vector3   player coords at resolve time, used only for police dispatch
---@return boolean ok, table? data, string? reason
function M.resolveAttempt(src, netId, tierKey, success, coords)
    local claim = registry.getClaim(netId)
    if not claim or claim.src ~= src then
        return false, nil, 'no_claim'
    end

    local tier = resolveTier(tierKey)

    if not success then
        registry.release(src)
        local alerted = police.maybeAlert(src, coords, tier.alertOnFailChance or 0)
        return true, { success = false, alerted = alerted }
    end

    local payout = rewards.payOut(src, tier)
    registry.release(src)
    registry.startCooldown(src)
    return true, { success = true, payout = payout }
end

---Manual cancel — the client calls this when the leash trips during the
---minigame. No cooldown, no penalty; just drop the claim.
---@param src integer
function M.cancel(src)
    registry.release(src)
end

---@param src integer
function M.handleDisconnect(src)
    registry.handleDisconnect(src)
end

return M
