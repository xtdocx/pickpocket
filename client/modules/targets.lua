---@diagnostic disable: undefined-global
local config = lib.load('shared.config')
local flow   = lib.load('client.modules.flow')

local Target = exports.ox_target

local OPTION_NAME = 'lapn_pickpocket:lift'

---ox_target canInteract — keep this cheap, it runs while the player aims.
---Cuts out players, dead peds, peds in vehicles, and noops while the
---client already has an attempt running.
---@param entity integer
---@return boolean
local function canPickpocket(entity)
    if not DoesEntityExist(entity)           then return false end
    if not IsEntityAPed(entity)              then return false end
    if IsPedAPlayer(entity)                  then return false end
    if IsPedDeadOrDying(entity, true)        then return false end
    if IsPedInAnyVehicle(entity, false)      then return false end
    if flow.isActive()                       then return false end
    return true
end

---@param data { entity:integer }
local function onSelect(data)
    flow.attempt(data.entity)
end

CreateThread(function()
    Target:addGlobalPed({
        {
            name        = OPTION_NAME,
            label       = 'Pickpocket',
            icon        = 'fa-solid fa-hand',
            distance    = config.interactionDistance,
            canInteract = function(entity) return canPickpocket(entity) end,
            onSelect    = onSelect,
        },
    })
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    Target:removeGlobalPed(OPTION_NAME)
end)
