---@diagnostic disable: undefined-global
-- Single-attempt orchestrator. ox_target invokes M.attempt(entity) and the
-- module walks the player through the entire pickpocket lifecycle:
--   1. claim the NPC server-side (rejected if cooldown / already claimed)
--   2. play the lift animation and run the bl_ui CircleSum minigame
--   3. spawn a leash watcher that flags the attempt cancelled if the
--      player drifts too far from the NPC
--   4. report the result, then handle reward / failure reaction
local config     = lib.load('shared.config')
local ui         = lib.load('client.modules.ui')
local animations = lib.load('client.modules.animations')

local M = {}

-- Local active gate. Single attempt at a time per client; the server has
-- its own per-source guard, this just avoids racing the callback round-trip.
local active = false

---Map FiveM PED_TYPE constants to the tier keys our config understands.
---Reference: https://docs.fivem.net/natives/?_0xFF059E1E4C01E63C
---@param ped integer
---@return string tierKey
local function tierKeyFor(ped)
    local pt = GetPedType(ped)
    if pt == 6  then return 'cop' end       -- COP
    if pt == 27 then return 'cop' end       -- ARMOURED
    if pt == 29 then return 'military' end  -- ARMY
    return 'default'
end

---@param reason string|nil
---@return string
local function humaniseReason(reason)
    local map = {
        on_cooldown        = "You can't pickpocket again so soon.",
        already_in_attempt = "You're already busy.",
        in_progress        = "Someone else is picking that one's pocket.",
        race               = "Someone got there first.",
        no_claim           = "Your attempt timed out.",
        bad_input          = "Something went wrong.",
    }
    return map[reason] or reason or 'failed'
end

---Make sure we have a network id we can hand to the server. Ambient peds
---aren't networked by default, so we request control and register them.
---Returns 0 if the entity refused to network in time.
---@param ped integer
---@return integer netId
local function ensureNetworked(ped)
    if not NetworkGetEntityIsNetworked(ped) then
        NetworkRequestControlOfEntity(ped)
        local timeoutAt = GetGameTimer() + 500
        while not NetworkHasControlOfEntity(ped) and GetGameTimer() < timeoutAt do
            Wait(0)
        end
        NetworkRegisterEntityAsNetworked(ped)
    end
    return NetworkGetNetworkIdFromEntity(ped) or 0
end

---Watch player<->target distance during the (blocking) minigame and flip
---state.cancelled if the leash trips. bl_ui can't be aborted externally,
---so the flow checks this flag once the minigame returns.
---@param targetEntity integer
---@param state { cancelled:boolean, finished:boolean }
local function leashWatcher(targetEntity, state)
    local leashSq = config.leashRadius * config.leashRadius
    while not state.cancelled and not state.finished do
        if not DoesEntityExist(targetEntity) then
            state.cancelled = true
            break
        end
        local pcoords = GetEntityCoords(PlayerPedId())
        local tcoords = GetEntityCoords(targetEntity)
        local dx = pcoords.x - tcoords.x
        local dy = pcoords.y - tcoords.y
        local dz = pcoords.z - tcoords.z
        if (dx * dx + dy * dy + dz * dz) > leashSq then
            state.cancelled = true
            break
        end
        Wait(250)
    end
end

---NPC failure reaction. Tries to fetch control of the ped first since we
---can only task entities we own. Combat takes priority when both rolls fire.
---@param targetEntity integer
---@param tier table
local function reactToFailure(targetEntity, tier)
    if not DoesEntityExist(targetEntity) then return end

    NetworkRequestControlOfEntity(targetEntity)
    local timeoutAt = GetGameTimer() + 500
    while not NetworkHasControlOfEntity(targetEntity) and GetGameTimer() < timeoutAt do
        Wait(0)
    end

    -- Make sure the ped is allowed to flee — many ambient peds have flee
    -- attributes locked off.
    SetPedFleeAttributes(targetEntity, 0, false)

    -- Fight-back is gated by the global `allowFightBack` toggle first;
    -- when enabled, the per-tier chance rolls.
    if config.allowFightBack then
        local fightChance = tier.fightBackChance or 0
        if math.random() < fightChance then
            SetPedAsEnemy(targetEntity, true)
            TaskCombatPed(targetEntity, PlayerPedId(), 0, 16)
            return
        end
    end

    if tier.fleeOnFail then
        TaskSmartFleePed(targetEntity, PlayerPedId(), 100.0, -1, false, false)
    end
end

---@param payout { cash:integer, items:table[] }|nil
local function announcePayout(payout)
    if not payout then return end
    local printed = false
    if payout.cash and payout.cash > 0 then
        ui.notify(('Lifted $%d.'):format(payout.cash), 'success')
        printed = true
    end
    if payout.items then
        for i = 1, #payout.items do
            local entry = payout.items[i]
            ui.notify(('+ %dx %s'):format(entry.count, entry.item), 'success')
            printed = true
        end
    end
    if not printed then
        ui.notify('Their pockets were empty.', 'inform')
    end
end

---Entry point — called by the ox_target option's onSelect.
---@param targetEntity integer local ped handle
function M.attempt(targetEntity)
    if active then
        ui.notify("You're already busy.", 'error')
        return
    end
    if not DoesEntityExist(targetEntity)        then return end
    if IsPedAPlayer(targetEntity)               then return end
    if IsPedDeadOrDying(targetEntity, true)     then return end

    active = true

    local netId = ensureNetworked(targetEntity)
    if netId == 0 then
        active = false
        ui.notify("Couldn't lock onto that target.", 'error')
        return
    end

    local startOk, startReason = lib.callback.await(
        'lapn_pickpocket:server:start', false, netId
    )
    if not startOk then
        active = false
        ui.notify(humaniseReason(startReason), 'error')
        return
    end

    local tierKey = tierKeyFor(targetEntity)
    local tier    = config.tiers[tierKey] or config.tiers.default

    local state = { cancelled = false, finished = false }
    CreateThread(function() leashWatcher(targetEntity, state) end)

    animations.start(targetEntity)
    local hackOk = ui.runHack(tier.hack)
    state.finished = true
    animations.stop()

    -- Leash breach overrides any minigame outcome — tell the server to
    -- drop the claim with no penalty.
    if state.cancelled then
        TriggerServerEvent('lapn_pickpocket:server:cancel')
        active = false
        ui.notify('You moved away from your mark.', 'error')
        return
    end

    local resolveOk, data, resolveReason = lib.callback.await(
        'lapn_pickpocket:server:resolve', false, {
            netId   = netId,
            tier    = tierKey,
            success = hackOk,
            coords  = GetEntityCoords(PlayerPedId()),
        }
    )
    active = false

    if not resolveOk then
        ui.notify(humaniseReason(resolveReason), 'error')
        return
    end

    if data.success then
        announcePayout(data.payout)
        return
    end

    reactToFailure(targetEntity, tier)
    ui.notify('They felt you reaching — abort!', 'error')
    if data.alerted then
        ui.notify('Someone called it in.', 'error')
    end
end

---@return boolean
function M.isActive() return active end

return M
