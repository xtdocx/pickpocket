---@diagnostic disable: undefined-global
local manager = lib.load('server.modules.manager')

---@param v any
---@return boolean
local function isVec3(v)
    if type(v) == 'vector3' then return true end
    if type(v) ~= 'table' then return false end
    return type(v.x) == 'number' and type(v.y) == 'number' and type(v.z) == 'number'
end

lib.callback.register('lapn_pickpocket:server:start', function(src, netId)
    if type(netId) ~= 'number' then return false, 'bad_input' end
    return manager.startAttempt(src, netId)
end)

lib.callback.register('lapn_pickpocket:server:resolve', function(src, payload)
    if type(payload)         ~= 'table'   then return false, nil, 'bad_input' end
    if type(payload.netId)   ~= 'number'  then return false, nil, 'bad_input' end
    if type(payload.tier)    ~= 'string'  then return false, nil, 'bad_input' end
    if type(payload.success) ~= 'boolean' then return false, nil, 'bad_input' end
    if not isVec3(payload.coords)         then return false, nil, 'bad_input' end
    return manager.resolveAttempt(
        src, payload.netId, payload.tier, payload.success, payload.coords
    )
end)

RegisterNetEvent('lapn_pickpocket:server:cancel', function()
    if GetInvokingResource() then return end
    manager.cancel(source)
end)

AddEventHandler('playerDropped', function()
    manager.handleDisconnect(source)
end)
