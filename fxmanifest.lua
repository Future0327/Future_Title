fx_version 'adamant'
game 'gta5'
lua54 'yes'

author 'Future'
description '文字稱號系統'
version '3.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

server_scripts { 
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

client_scripts { 
    'client.lua' 
}

dependencies {
    'ox_lib',
    'oxmysql'
}
