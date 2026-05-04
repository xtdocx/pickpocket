local M = {}

---@param min integer
---@param max integer
---@return integer
local function rangeRoll(min, max)
    if min == max then return min end
    if min > max then min, max = max, min end
    return math.random(min, max)
end

---@param chance number 0..1
---@return boolean
local function roll(chance)
    if chance >= 1 then return true end
    if chance <= 0 then return false end
    return math.random() < chance
end

---@param entries table[] each: { item, min, max, chance }
---@return table[] picks each: { item, count }
local function rollPool(entries)
    local picks = {}
    local picksSize = 0
    for i = 1, #entries do
        local entry = entries[i]
        if roll(entry.chance) then
            picksSize = picksSize + 1
            picks[picksSize] = {
                item  = entry.item,
                count = rangeRoll(entry.min, entry.max),
            }
        end
    end
    return picks
end

---@param tier table   resolved tier table from config.tiers
---@param pool table[] config.lootPool
---@return integer cash, table[] items each: { item, count }
function M.rollRewards(tier, pool)
    local cash  = rangeRoll(tier.cash.min, tier.cash.max)
    local items = rollPool(pool or {})
    return cash, items
end

return M
