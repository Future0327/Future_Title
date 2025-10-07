Config = {}

Config.Settings = {
    enableNPC = true,       -- 是否啓用稱號商人NPC
    titleHeight = 0.5,      -- 稱號显示高度（相对头部）
    viewDistance = 15.0,    -- 稱號可视距离
    wallHack = false        -- 是否啓用穿牆顯示
}

Config.Commands = {
    addTitle = 'addtitle',  -- 管理員添加稱號指令
    openMenu = 'title',     -- 玩家打开稱號菜单指令
    delTitle = 'deltitle'   -- 管理員删除稱號指令
}

Config.NPC = {
    model = "a_m_m_business_01",                                    -- NPC模型
    coords = vector4(217.9490, -814.7597, 30.6126, 156.7225),     -- NPC位置和朝向 (x, y, z, heading)
    scenario = "WORLD_HUMAN_STAND_MOBILE",                         -- NPC動作場景

    blip = {
        sprite = 366,       -- 圖標類型
        color = 2,          -- 圖標顏色（綠色）
        scale = 0.8,        -- 圖標大小
        label = "稱號商店" -- 圖標名稱
    },

    durations = {
        { label = '1天', value = 1 },
        { label = '3天', value = 3 },
        { label = '5天', value = 5 },
        { label = '7天', value = 7 }
    }
}

Config.Prices = {
    base = 50000,               -- 基礎價格（每天，單位：遊戲幣）
    colorMultiplier = 1.5       -- 自定義顏色價格倍數
}

Config.Strings = {
    noTitles = '你沒有任何稱號',
    titleChanged = '已更換稱號: %s',
    titleRemoved = '已取消佩戴稱號',
    notEnoughMoney = '你沒有足夠的錢購買稱號',
    pressE = '按 E 打開稱號商店',
    titleAdded = '已添加稱號: %s',
    titleAddedAdmin = '已給玩家 %s 添加稱號: %s',
    titleDeleted = '已刪除稱號: %s',
    titleDeletedAdmin = '已刪除玩家 %s 的稱號: %s',
    titleExpireDate = '\n過期時間: %s',
    titlePrice = '稱號價格: $%s',
    titleBought = '購買成功！花費: $%s\n有效期: %d天'
}

Config.Notify = {
    position = 'center-left',   -- 通知位置
    duration = 3500             -- 通知持續時間（毫秒）
}
