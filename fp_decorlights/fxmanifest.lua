-- FiveM Project: coloured lights for placed decorations (qbx_properties)
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fp_decorlights'
author 'FiveM Project (ELCrow-code)'
version '1.0.0'
description 'Steady coloured light on placed lamps inside homes. Owner sets colour, brightness and range; saved per decoration.'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared.lua',
}

client_scripts {
    'client.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'qbx_properties',
}
