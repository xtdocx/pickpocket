---@diagnostic disable: undefined-global
local config = lib.load('shared.config')
local loot   = lib.load('shared.utils.loot')

local Inventory = exports.ox_inventory

local M = {}

---Pay out a successful pickpocket — cash always lands; items are gated
---by CanCarryItem so a full inventory drops them on the floor (so to
---speak — they just don't get added).
---@param src integer
---@param tier table  resolved tier from config.tiers
---@return { cash:integer, items:table[] }
function M.payOut(src, tier)
    local cash, items = loot.rollRewards(tier, config.lootPool)

    if cash > 0 then
        Inventory:AddItem(src, 'money', cash)
    end

    for i = 1, #items do
        local entry = items[i]
        if Inventory:CanCarryItem(src, entry.item, entry.count) then
            Inventory:AddItem(src, entry.item, entry.count)
        end
    end

    return { cash = cash, items = items }
end

return M
