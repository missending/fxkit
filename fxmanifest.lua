fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'fxkit'
author 'missending'
version '0.1.0'
description 'Lua utility library for FiveM resources'
repository 'https://github.com/missending/fxkit'

shared_scripts {
    'import.lua',
    'init.lua',
}

client_script 'client.lua'
server_script 'server.lua'

files {
    'import.lua',
    'modules/**/*.lua',
    'locales/*.json',
}
