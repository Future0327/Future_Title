ESX = exports.es_extended:getSharedObject()
local playerTitlesCache = {}

MySQL.ready(function()
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS player_titles (
            identifier VARCHAR(50) NOT NULL,
            title VARCHAR(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
            color_r INT DEFAULT 255,
            color_g INT DEFAULT 255,
            color_b INT DEFAULT 255,
            active BOOLEAN DEFAULT 0,
            expire_date DATETIME NULL,
            PRIMARY KEY (identifier, title)
        )
    ]])

    MySQL.query([[
        ALTER TABLE player_titles
        MODIFY title VARCHAR(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci
    ]])

    MySQL.query([[
        SELECT COUNT(*) as count
        FROM information_schema.COLUMNS
        WHERE TABLE_NAME = 'player_titles'
        AND COLUMN_NAME = 'color_r'
    ]], {}, function(result)
        if result[1].count == 0 then
            MySQL.query([[
                ALTER TABLE player_titles
                ADD COLUMN color_r INT DEFAULT 255,
                ADD COLUMN color_g INT DEFAULT 255,
                ADD COLUMN color_b INT DEFAULT 255
            ]])
        end
    end)

    MySQL.query([[
        SELECT COUNT(*) as count
        FROM information_schema.COLUMNS
        WHERE TABLE_NAME = 'player_titles'
        AND COLUMN_NAME = 'expire_date'
    ]], {}, function(result)
        if result[1].count == 0 then
            MySQL.query("ALTER TABLE player_titles ADD COLUMN expire_date DATETIME NULL")
        end
    end)
end)

function GetPlayerIdentifier(playerId)
    local xPlayer = ESX.GetPlayerFromId(playerId)
    if not xPlayer then
        return nil
    end
    return xPlayer.identifier
end

function GetPlayerDisplayName(playerId)
    local xPlayer = ESX.GetPlayerFromId(playerId)
    if xPlayer then
        return xPlayer.getName()
    end
    return GetPlayerName(playerId)
end

function LoadPlayerTitles(playerId)
    local identifier = GetPlayerIdentifier(playerId)
    if not identifier then
        return
    end

    local titles = MySQL.query.await([[
        SELECT
            title,
            color_r,
            color_g,
            color_b,
            CASE WHEN active = 1 THEN 1 ELSE 0 END as active
        FROM player_titles
        WHERE identifier = ?
        AND (expire_date IS NULL OR expire_date > NOW())
        ORDER BY active DESC
    ]], {identifier})

    if titles and #titles > 0 then
        local playerIdStr = tostring(playerId)
        playerTitlesCache[playerIdStr] = titles

        for _, titleData in ipairs(playerTitlesCache[playerIdStr]) do
            titleData.active = tonumber(titleData.active) or 0
            titleData.color = {
                tonumber(titleData.color_r) or 255,
                tonumber(titleData.color_g) or 255,
                tonumber(titleData.color_b) or 255
            }
        end
    else
        local playerIdStr = tostring(playerId)
        playerTitlesCache[playerIdStr] = {}
    end

    TriggerClientEvent("Future_Title:syncTitles", playerId, playerTitlesCache)
    TriggerClientEvent("Future_Title:syncTitles", -1, playerTitlesCache)
end

function CleanupExpiredTitles()
    local result = MySQL.query.await([[
        DELETE FROM player_titles
        WHERE expire_date IS NOT NULL
        AND expire_date < NOW()
    ]])

    if result and result.affectedRows > 0 then
        for _, playerId in ipairs(GetPlayers()) do
            LoadPlayerTitles(tonumber(playerId))
        end
    end
end

AddEventHandler("playerJoining", function()
    local playerId = source
    SetTimeout(2000, function()
        LoadPlayerTitles(playerId)
    end)
end)

AddEventHandler("playerSpawned", function()
    local playerId = source
    LoadPlayerTitles(playerId)
end)

AddEventHandler("playerDropped", function()
    local playerId = source
    local playerIdStr = tostring(playerId)
    playerTitlesCache[playerIdStr] = nil
    TriggerClientEvent("Future_Title:syncTitles", -1, playerTitlesCache)
end)

AddEventHandler("esx:playerLoaded", function(playerId)
    LoadPlayerTitles(playerId)
end)

AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() ~= resourceName then
        return
    end

    MySQL.update.await("UPDATE player_titles SET active = 0")
    playerTitlesCache = {}

    SetTimeout(2000, function()
        for _, playerId in ipairs(GetPlayers()) do
            LoadPlayerTitles(tonumber(playerId))
        end
        TriggerClientEvent("Future_Title:syncTitles", -1, playerTitlesCache)
    end)
end)

lib.addCommand(Config.Commands.addTitle, {
    help = "給玩家稱號",
    restricted = "group.admin"
}, function(source, args)
    local playerOptions = {}
    for _, playerId in ipairs(GetPlayers()) do
        local playerName = GetPlayerDisplayName(playerId)
        table.insert(playerOptions, {
            label = string.format("%s [%s]", playerName, playerId),
            value = playerId
        })
    end
    TriggerClientEvent("Future_Title:openPlayerSelector", source, playerOptions)
end)

lib.addCommand(Config.Commands.delTitle, {
    help = "刪除玩家稱號",
    restricted = "group.admin"
}, function(source, args)
    local playerOptions = {}
    for _, playerId in ipairs(GetPlayers()) do
        local playerName = GetPlayerDisplayName(playerId)
        table.insert(playerOptions, {
            label = string.format("%s [%s]", playerName, playerId),
            value = playerId
        })
    end
    TriggerClientEvent("Future_Title:openDeleteSelector", source, playerOptions)
end)

RegisterNetEvent("Future_Title:addTitleToPlayer", function(playerId, titleText, colorArray, expireDate)
    local adminId = source
    if not IsPlayerAceAllowed(adminId, "command.addtitle") then
        return
    end

    local identifier = GetPlayerIdentifier(playerId)
    if not identifier then
        return
    end

    local colorR, colorG, colorB = table.unpack(colorArray)
    local result = MySQL.insert.await([[
        INSERT IGNORE INTO player_titles
        (identifier, title, color_r, color_g, color_b, active, expire_date)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], {identifier, titleText, colorR, colorG, colorB, 0, expireDate})

    if result then
        LoadPlayerTitles(playerId)

        local message = string.format(Config.Strings.titleAdded, titleText)
        if expireDate then
            message = message .. string.format(Config.Strings.titleExpireDate, expireDate)
        end

        TriggerClientEvent("Future_Title:showNotification", playerId, {
            description = message,
            type = "success"
        })

        TriggerClientEvent("Future_Title:showNotification", adminId, {
            description = string.format(Config.Strings.titleAddedAdmin, GetPlayerDisplayName(playerId), titleText),
            type = "success"
        })
    end
end)

RegisterNetEvent("Future_Title:calculateExpireTime", function(playerId, titleText, colorArray, expireDays, expireHours, expireMinutes)
    local adminId = source
    if not IsPlayerAceAllowed(adminId, "command.addtitle") then
        return
    end

    local currentTime = os.time()
    local expireTime = currentTime + (expireDays * 86400) + (expireHours * 3600) + (expireMinutes * 60)
    local expireDate = os.date("%Y-%m-%d %H:%M:00", expireTime)

    local identifier = GetPlayerIdentifier(playerId)
    if not identifier then
        return
    end

    local colorR, colorG, colorB = table.unpack(colorArray)
    local result = MySQL.insert.await([[
        INSERT IGNORE INTO player_titles
        (identifier, title, color_r, color_g, color_b, active, expire_date)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], {identifier, titleText, colorR, colorG, colorB, 0, expireDate})

    if result then
        LoadPlayerTitles(playerId)

        local message = string.format(Config.Strings.titleAdded, titleText)
        if expireDate then
            message = message .. string.format(Config.Strings.titleExpireDate, expireDate)
        end

        TriggerClientEvent("Future_Title:showNotification", playerId, {
            description = message,
            type = "success"
        })

        TriggerClientEvent("Future_Title:showNotification", adminId, {
            description = string.format(Config.Strings.titleAddedAdmin, GetPlayerDisplayName(playerId), titleText),
            type = "success"
        })
    end
end)

RegisterNetEvent("Future_Title:deleteTitleFromPlayer", function(playerId, titleText)
    local adminId = source
    if not IsPlayerAceAllowed(adminId, "command.deltitle") then
        return
    end

    local identifier = GetPlayerIdentifier(playerId)
    if not identifier then
        return
    end

    local result = MySQL.query.await("DELETE FROM player_titles WHERE identifier = ? AND title = ?", {identifier, titleText})

    if result then
        LoadPlayerTitles(playerId)

        TriggerClientEvent("Future_Title:showNotification", playerId, {
            description = string.format(Config.Strings.titleDeleted, titleText),
            type = "error"
        })

        TriggerClientEvent("Future_Title:showNotification", adminId, {
            description = string.format(Config.Strings.titleDeletedAdmin, GetPlayerDisplayName(playerId), titleText),
            type = "success"
        })
    end
end)

RegisterNetEvent("Future_Title:setActive", function(titleText)
    local playerId = source
    local identifier = GetPlayerIdentifier(playerId)
    if not identifier then
        return
    end

    MySQL.update.await("UPDATE player_titles SET active = 0 WHERE identifier = ?", {identifier})
    Wait(100)

    if titleText then
        MySQL.update.await("UPDATE player_titles SET active = 1 WHERE identifier = ? AND title = ?", {identifier, titleText})
    end

    Wait(100)
    LoadPlayerTitles(playerId)
    TriggerClientEvent("Future_Title:updateActive", playerId, titleText)
end)

RegisterNetEvent("Future_Title:requestTitles", function()
    local playerId = source
    LoadPlayerTitles(playerId)
end)

RegisterNetEvent("Future_Title:buyTitle", function(titleText, colorArray, durationDays, durationHours, durationMinutes, totalPrice)
    local playerId = source
    local xPlayer = ESX.GetPlayerFromId(playerId)
    if not xPlayer then
        return
    end

    local playerMoney = xPlayer.getMoney()
    if totalPrice > playerMoney then
        TriggerClientEvent("Future_Title:showNotification", playerId, {
            description = Config.Strings.notEnoughMoney,
            type = "error"
        })
        return
    end

    xPlayer.removeMoney(totalPrice)

    local expireDate = nil
    if durationDays > 0 or durationHours > 0 or durationMinutes > 0 then
        local currentTime = os.time()
        local expireTime = currentTime + (durationDays * 86400) + (durationHours * 3600) + (durationMinutes * 60)
        expireDate = os.date("%Y-%m-%d %H:%M:00", expireTime)
    end

    local identifier = xPlayer.identifier
    local colorR, colorG, colorB = table.unpack(colorArray)

    local result = MySQL.insert.await([[
        INSERT IGNORE INTO player_titles
        (identifier, title, color_r, color_g, color_b, active, expire_date)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], {identifier, titleText, colorR, colorG, colorB, 0, expireDate})

    if result then
        LoadPlayerTitles(playerId)

        local message = string.format(Config.Strings.titleBought, totalPrice, durationDays)
        if expireDate then
            message = message .. string.format(Config.Strings.titleExpireDate, expireDate)
        end

        TriggerClientEvent("Future_Title:showNotification", playerId, {
            description = message,
            type = "success"
        })
    end
end)

CreateThread(function()
    while true do
        Wait(60000)
        CleanupExpiredTitles()
    end
end)
