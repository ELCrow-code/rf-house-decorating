-- FiveM Project: home crafting benches and storage boxes for qbx_properties
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fp_housing'
author 'FiveM Project'
version '1.0.0'
description 'Placeable crafting benches and storage boxes inside homes. Owner and keyholders only.'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua',
    'config.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

dependencies {
    'ox_lib',
    'ox_inventory',
    'qbx_core',
    'qbx_properties',
}
