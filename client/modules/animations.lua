---@diagnostic disable: undefined-global
local config = lib.load('shared.config')

local M = {}

local DICT_LOAD_TIMEOUT_MS = 3000

---@param dict string
---@return boolean loaded
local function loadDict(dict)
    if HasAnimDictLoaded(dict) then return true end
    RequestAnimDict(dict)
    local timeoutAt = GetGameTimer() + DICT_LOAD_TIMEOUT_MS
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeoutAt do
        Wait(0)
    end
    return HasAnimDictLoaded(dict)
end

---Snap the player's heading toward the target so the animation reads.
---@param target integer entity
local function faceEntity(target)
    if not DoesEntityExist(target) then return end
    local ped     = PlayerPedId()
    local mine    = GetEntityCoords(ped)
    local theirs  = GetEntityCoords(target)
    local heading = GetHeadingFromVector_2d(theirs.x - mine.x, theirs.y - mine.y)
    SetEntityHeading(ped, heading)
end

---@param targetEntity integer
function M.start(targetEntity)
    local anim = config.animation
    if not loadDict(anim.dict) then return end
    faceEntity(targetEntity)
    TaskPlayAnim(
        PlayerPedId(), anim.dict, anim.clip,
        4.0, -4.0, -1, anim.flag, 0, false, false, false
    )
end

function M.stop()
    local anim = config.animation
    StopAnimTask(PlayerPedId(), anim.dict, anim.clip, 1.0)
    ClearPedTasks(PlayerPedId())
end

return M
