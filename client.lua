local currentTitle = nil
local playerTitles = {}

local ffiLoader = load_ffi
if ffiLoader then
    ffiLoader = load_ffi()
    if not ffiLoader then
        ffiLoader = nil
    end
else
    ffiLoader = nil
end

function DrawText3D(x, y, z, text, color)
    local onScreen, screenX, screenY = World3dToScreen2d(x, y, z)
    if onScreen then
        SetTextScale(0.35, 0.35)
        SetTextFont(0)
        SetTextProportional(1)

        if color then
            local r, g, b = table.unpack(color)
            SetTextColour(r, g, b, 255)
        else
            SetTextColour(255, 255, 255, 255)
        end

        SetTextEntry("STRING")
        SetTextCentre(1)
        SetTextOutline()
        AddTextComponentString(text)
        DrawText(screenX, screenY)
    end
end

RegisterNetEvent("Future_Title:syncTitles", function(titlesData)
    playerTitles = titlesData
    local playerId = tostring(GetPlayerServerId(PlayerId()))
    local playerTitleList = playerTitles[playerId]

    if playerTitleList then
        for _, titleData in ipairs(playerTitleList) do
            if titleData.active == 1 then
                currentTitle = titleData.title
                break
            end
        end
    end
end)

RegisterNetEvent("Future_Title:updateActive", function(activeTitle)
    currentTitle = activeTitle

    if activeTitle then
        lib.notify({
            description = string.format(Config.Strings.titleChanged, activeTitle),
            type = "success",
            position = Config.Notify.position,
            duration = Config.Notify.duration
        })
    else
        lib.notify({
            description = Config.Strings.titleRemoved,
            type = "info",
            position = Config.Notify.position,
            duration = Config.Notify.duration
        })
    end
end)

RegisterNetEvent("Future_Title:showNotification", function(notificationData)
    lib.notify({
        description = notificationData.description,
        type = notificationData.type,
        position = Config.Notify.position,
        duration = Config.Notify.duration
    })
end)

RegisterNetEvent("Future_Title:openPlayerSelector", function(playerOptions)
    local input = lib.inputDialog("添加稱號", {
        {
            type = "select",
            label = "選擇玩家",
            options = playerOptions,
            required = true
        },
        {
            type = "input",
            label = "稱號內容",
            placeholder = "請輸入稱號內容（支持emoji）",
            required = true,
            min = 1,
            max = 50
        },
        {
            type = "color",
            label = "稱號顏色",
            default = "#FFFFFF"
        },
        {
            type = "number",
            label = "過期天數",
            description = "設置稱號過期天數（0或留空為永久）",
            required = false,
            min = 0,
            max = 365,
            default = 0
        },
        {
            type = "number",
            label = "過期小時",
            description = "設置稱號過期小時數（0-23）",
            required = false,
            min = 0,
            max = 23,
            default = 0
        },
        {
            type = "number",
            label = "過期分鐘",
            description = "設置稱號過期分鐘數（0-59）",
            required = false,
            min = 0,
            max = 59,
            default = 0
        }
    })

    if input then
        local selectedPlayer = input[1]
        local titleText = input[2]
        local titleColor = input[3]
        local expireDays = tonumber(input[4]) or 0
        local expireHours = tonumber(input[5]) or 0
        local expireMinutes = tonumber(input[6]) or 0

        if titleText and string.len(titleText) > 0 then
            local colorR = tonumber(titleColor:sub(2, 3), 16)
            local colorG = tonumber(titleColor:sub(4, 5), 16)
            local colorB = tonumber(titleColor:sub(6, 7), 16)
            local colorArray = {colorR, colorG, colorB}

            if expireDays > 0 or expireHours > 0 or expireMinutes > 0 then
                TriggerServerEvent("Future_Title:calculateExpireTime", selectedPlayer, titleText, colorArray, expireDays, expireHours, expireMinutes)
            else
                TriggerServerEvent("Future_Title:addTitleToPlayer", selectedPlayer, titleText, colorArray, nil)
            end
        end
    end
end)

RegisterNetEvent("Future_Title:openDeleteSelector", function(playerOptions)
    local playerInput = lib.inputDialog("刪除稱號", {
        {
            type = "select",
            label = "選擇玩家",
            options = playerOptions,
            required = true
        }
    })

    if playerInput then
        local selectedPlayer = playerInput[1]
        local playerId = tostring(selectedPlayer)
        local playerTitleList = playerTitles[playerId]

        if not playerTitleList or #playerTitleList == 0 then
            lib.notify({
                description = "該玩家没有任何稱號",
                type = "error",
                position = Config.Notify.position,
                duration = Config.Notify.duration
            })
            return
        end

        local titleOptions = {}
        for _, titleData in ipairs(playerTitleList) do
            table.insert(titleOptions, {
                label = titleData.title,
                value = titleData.title
            })
        end

        local titleInput = lib.inputDialog("選擇要刪除的稱號", {
            {
                type = "select",
                label = "選擇稱號",
                options = titleOptions,
                required = true
            }
        })

        if titleInput then
            local selectedTitle = titleInput[1]
            TriggerServerEvent("Future_Title:deleteTitleFromPlayer", selectedPlayer, selectedTitle)
        end
    end
end)

RegisterCommand(Config.Commands.openMenu, function()
    local playerId = tostring(GetPlayerServerId(PlayerId()))
    local playerTitleList = playerTitles[playerId]

    TriggerServerEvent("Future_Title:requestTitles")
    Wait(100)

    playerTitleList = playerTitles[playerId]
    if not playerTitleList or type(playerTitleList) ~= "table" or #playerTitleList == 0 then
        lib.notify({
            description = Config.Strings.noTitles,
            type = "error",
            position = Config.Notify.position,
            duration = Config.Notify.duration
        })
        return
    end

    local titleOptions = {}
    table.insert(titleOptions, {
        label = "取消佩戴稱號",
        value = "none"
    })

    for _, titleData in ipairs(playerTitleList) do
        local statusText = titleData.active == 1 and " [已佩戴]" or ""
        table.insert(titleOptions, {
            label = titleData.title .. statusText,
            value = titleData.title
        })
    end

    local input = lib.inputDialog("稱號菜單", {
        {
            type = "select",
            label = "選擇稱號",
            options = titleOptions,
            default = "none"
        }
    })

    if input then
        local selectedTitle = input[1]
        if selectedTitle == "none" then
            TriggerServerEvent("Future_Title:setActive", nil)
        else
            TriggerServerEvent("Future_Title:setActive", selectedTitle)
        end
    end
end)

CreateThread(function()
    while true do
        Wait(0)
        local playerCoords = GetEntityCoords(PlayerPedId())
        local activePlayers = GetActivePlayers()

        for _, playerId in ipairs(activePlayers) do
            local playerPed = GetPlayerPed(playerId)
            local serverPlayerId = tostring(GetPlayerServerId(playerId))

            if DoesEntityExist(playerPed) then
                local playerTitleList = playerTitles[serverPlayerId]

                if playerTitleList then
                    local targetCoords = GetEntityCoords(playerPed)
                    local distance = #(playerCoords - targetCoords)

                    if distance <= Config.Settings.viewDistance then
                        for _, titleData in ipairs(playerTitleList) do
                            if titleData.active == 1 then
                                local headCoords = GetPedBoneCoords(playerPed, 31086, 0.0, 0.0, 0.0)

                                if not Config.Settings.wallHack then
                                    local hasLineOfSight = HasEntityClearLosToEntity(PlayerPedId(), playerPed, 17)
                                    if not hasLineOfSight then
                                        break
                                    end
                                end

                                DrawText3D(
                                    headCoords.x,
                                    headCoords.y,
                                    headCoords.z + Config.Settings.titleHeight,
                                    titleData.title,
                                    titleData.color
                                )
                                break
                            end
                        end
                    end
                end
            end
        end
    end
end)

function CreateTitleNPC()
    if not Config.Settings.enableNPC then
        return
    end

    local modelHash = GetHashKey(Config.NPC.model)
    RequestModel(modelHash)

    while not HasModelLoaded(modelHash) do
        Wait(1)
    end

    local npcPed = CreatePed(
        4,
        modelHash,
        Config.NPC.coords.x,
        Config.NPC.coords.y,
        Config.NPC.coords.z - 1.0,
        Config.NPC.coords.w,
        false,
        true
    )

    SetEntityHeading(npcPed, Config.NPC.coords.w)
    FreezeEntityPosition(npcPed, true)
    SetEntityInvincible(npcPed, true)
    SetBlockingOfNonTemporaryEvents(npcPed, true)

    if Config.NPC.scenario then
        TaskStartScenarioInPlace(npcPed, Config.NPC.scenario, 0, true)
    end

    local blipConfig = Config.NPC.blip
    local blip = AddBlipForCoord(Config.NPC.coords.x, Config.NPC.coords.y, Config.NPC.coords.z)

    SetBlipSprite(blip, blipConfig.sprite)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, blipConfig.scale)
    SetBlipColour(blip, blipConfig.color)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(blipConfig.label)
    EndTextCommandSetBlipName(blip)
end

function CalculateTitlePrice(hasCustomColor)
    local basePrice = Config.Prices.base
    if hasCustomColor then
        basePrice = basePrice * Config.Prices.colorMultiplier
    end
    return math.floor(basePrice)
end

function OpenTitleShop()
    local input = lib.inputDialog("稱號商店", {
        {
            type = "input",
            label = "稱號內容",
            placeholder = "請輸入稱號內容（支持emoji）",
            required = true,
            min = 1,
            max = 50
        },
        {
            type = "color",
            label = "稱號顏色",
            default = "#FFFFFF"
        },
        {
            type = "select",
            label = "稱號有效期",
            description = "選擇稱號的有效期限",
            required = true,
            options = Config.NPC.durations,
            default = 1
        }
    })

    if input then
        local titleText = input[1]
        local titleColor = input[2]
        local durationDays = tonumber(input[3]) or 1

        if titleText and string.len(titleText) > 0 then
            local hasCustomColor = titleColor ~= "#FFFFFF"
            local unitPrice = CalculateTitlePrice(hasCustomColor)
            local totalPrice = unitPrice * durationDays

            local confirmation = lib.alertDialog({
                header = "確認購買",
                content = string.format(Config.Strings.titlePrice .. "\n有效期: %d天", totalPrice, durationDays),
                centered = true,
                cancel = true
            })

            if confirmation == "confirm" then
                local colorR = tonumber(titleColor:sub(2, 3), 16)
                local colorG = tonumber(titleColor:sub(4, 5), 16)
                local colorB = tonumber(titleColor:sub(6, 7), 16)
                local colorArray = {colorR, colorG, colorB}

                TriggerServerEvent("Future_Title:buyTitle", titleText, colorArray, durationDays, 0, 0, totalPrice)
            end
        end
    end
end

CreateThread(function()
    if not Config.Settings.enableNPC then
        return
    end

    CreateTitleNPC()

    while true do
        Wait(0)
        local playerCoords = GetEntityCoords(PlayerPedId())
        local npcCoords = vector3(Config.NPC.coords.x, Config.NPC.coords.y, Config.NPC.coords.z)
        local distance = #(playerCoords - npcCoords)

        if distance < 2.0 then
            lib.showTextUI(Config.Strings.pressE)
            if IsControlJustReleased(0, 38) then
                OpenTitleShop()
            end
        elseif distance < 5.0 then
            lib.hideTextUI()
        end
    end
end)
