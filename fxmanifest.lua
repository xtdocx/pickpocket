fx_version 'cerulean'
game 'gta5'
lua54 'yes'
use_experimental_fxv2_oal 'yes'

name 'lapn_pickpocket'
author 'lapn'
description 'Illusion RP — pickpocket nearby NPCs (ox_core / qbox, ox_target, ox_inventory, bl_ui)'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
}

client_script 'client/init.lua'
server_script 'server/init.lua'

-- Loadable modules — pulled in via lib.load by the entry points above.
files {
    'shared/config.lua',
    'shared/utils/loot.lua',

    'server/modules/registry.lua',
    'server/modules/police.lua',
    'server/modules/rewards.lua',
    'server/modules/manager.lua',
    'server/modules/handlers.lua',

    'client/modules/ui.lua',
    'client/modules/animations.lua',
    'client/modules/flow.lua',
    'client/modules/targets.lua',
}

-- Framework-agnostic: works with ox_core or qbx_core. The only player /
-- inventory touchpoint is ox_inventory (used by both), so neither core is
-- listed as a hard dependency — start whichever your server runs.
dependencies {
    'ox_lib',
    'ox_inventory',
    'ox_target',
    'bl_ui',
}
