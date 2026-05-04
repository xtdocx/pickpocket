return {
    -- ox_target debug spheres / extra logging.
    debug = false,

    -- Maximum distance the player can be from the target NPC at start.
    -- Wider than this and ox_target won't even show the option.
    interactionDistance = 1.5,

    -- If the player drifts further than this from the NPC during the
    -- minigame the attempt is cancelled (no reward, no cooldown).
    leashRadius = 3.0,

    -- 15s cooldown after a SUCCESSFUL pickpocket. No cooldown on failure —
    -- failing already costs the attempt time and risks a police alert.
    cooldownSeconds = 15,

    -- Master toggle for the fight-back reaction. When false, the per-tier
    -- `fightBackChance` rolls are skipped entirely and failed attempts can
    -- only ever produce a flee (or idle if `fleeOnFail` is also false).
    allowFightBack = true,

    -- Pickpocket animation. mini@repair / fixing_a_ped is the same generic
    -- "fiddling with hands" loop store_robbery uses; swap freely.
    animation = {
        dict = 'mini@repair',
        clip = 'fixing_a_ped',
        flag = 1,
    },

    -- bl_ui KeyCircle — two keys (one from W/A/S/D, one from I/J/K/L)
    -- show in the centre of a ring; the player has to press both within
    -- the time window. `numberOfKeys` is the number of pair-sets shown
    -- per round; we use 1 so only one pair (two keys) appears.
    --   iterations:   completion cycles needed
    --   difficulty:   1-100, lower = slower ring = easier
    --   numberOfKeys: pair-sets per round (1 = single A+K-style prompt)
    hackDefaults = {
        iterations   = 1,
        difficulty   = 15,
        numberOfKeys = 1,
    },

    -- NPC tiers — control hack difficulty, reward range, and reaction
    -- chances. Tier is resolved client-side from GetPedType (see flow.lua)
    -- and reported to the server purely so payouts can be tier-weighted.
    -- The server treats an unknown tier key as `default`.
    tiers = {
        cop = {
            -- Cops sweep faster — same single round, tighter timer.
            hack              = { iterations = 1, difficulty = 35, numberOfKeys = 1 },
            cash              = { min = 10, max = 40 },
            alertOnFailChance = 0.75,
            fightBackChance   = 0.50,
            fleeOnFail        = true,
        },
        military = {
            hack              = { iterations = 1, difficulty = 35, numberOfKeys = 1 },
            cash              = { min = 10, max = 40 },
            alertOnFailChance = 0.40,
            fightBackChance   = 0.65,
            fleeOnFail        = true,
        },
        default = {
            hack              = { iterations = 1, difficulty = 15, numberOfKeys = 1 },
            cash              = { min = 5,  max = 60 },
            alertOnFailChance = 0.05,
            fightBackChance   = 0.04,
            fleeOnFail        = true,
        },
    },

    -- Low-tier loot pool. Each entry is rolled independently per success;
    -- counts are intentionally tiny so this can't be farmed for income.
    -- Replace item names with whatever exists in your ox_inventory items.lua.
    lootPool = {
        { item = 'rolling_paper', min = 1, max = 2, chance = 0.18 },
        { item = 'lighter',       min = 1, max = 1, chance = 0.10 },
        { item = 'phone',         min = 1, max = 1, chance = 0.04 },
    },

    police = {
        -- Server event for any MDT/dispatch resource that wants to listen
        -- for failed pickpocket alerts. Payload: { source, coords, reason }.
        dispatchEvent = 'lapn_pickpocket:server:dispatch',
    },
}
