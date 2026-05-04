---@diagnostic disable: undefined-global
local config = lib.load('shared.config')

local M = {}

---@param chance number 0..1
local function roll(chance)
    if chance >= 1 then return true end
    if chance <= 0 then return false end
    return math.random() < chance
end

---Roll the per-tier alert chance and, on success, fire a server event any
---MDT/dispatch resource can subscribe to. Returns whether the alert went
---out so the caller can echo it to the offending player.
---@param src integer
---@param coords vector3
---@param chance number 0..1
---@return boolean dispatched
function M.maybeAlert(src, coords, chance)
    if not roll(chance) then return false end
    TriggerEvent(config.police.dispatchEvent, {
        source = src,
        coords = coords,
        reason = 'pickpocket_failed',
    })
    return true
end

return M
