-- FiveM Project: fp_decorlights server. Saves one steady colour per decoration in fp_decoration_lights.

MySQL.ready(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `fp_decoration_lights` (
            `decoration_id` BIGINT NOT NULL,
            `r` TINYINT UNSIGNED NOT NULL DEFAULT 255,
            `g` TINYINT UNSIGNED NOT NULL DEFAULT 255,
            `b` TINYINT UNSIGNED NOT NULL DEFAULT 255,
            `brightness` TINYINT UNSIGNED NOT NULL DEFAULT 2,
            `light_range` TINYINT UNSIGNED NOT NULL DEFAULT 2,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`decoration_id`),
            CONSTRAINT `fk_fp_decoration_lights_decoration` FOREIGN KEY (`decoration_id`)
                REFERENCES `properties_decorations` (`id`) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
end)

local lastChange = {}

local function enteredProperty(src)
    if GetResourceState('qbx_properties') ~= 'started' then return nil end
    local ok, id = pcall(function() return exports.qbx_properties:GetEnteredProperty(src) end)
    return ok and id or nil
end

local function rowToLight(row)
    return { r = row.r, g = row.g, b = row.b, brightness = row.brightness, range = row.light_range }
end

-- All coloured lights for the property the player is standing in.
lib.callback.register('fp_decorlights:getLights', function(src)
    local propertyId = enteredProperty(src)
    if not propertyId then return {} end
    local rows = MySQL.query.await([[
        SELECT l.decoration_id, l.r, l.g, l.b, l.brightness, l.light_range
        FROM fp_decoration_lights l
        JOIN properties_decorations d ON d.id = l.decoration_id
        WHERE d.property_id = ?
    ]], { propertyId }) or {}
    local out = {}
    for i = 1, #rows do
        out[tostring(rows[i].decoration_id)] = rowToLight(rows[i])
    end
    return out
end)

local function broadcast(propertyId, decorationId, light)
    for _, playerId in ipairs(GetPlayers()) do
        local pid = tonumber(playerId)
        if pid and enteredProperty(pid) == propertyId then
            TriggerClientEvent('fp_decorlights:client:update', pid, decorationId, light)
        end
    end
end

local function deny(src, msg)
    TriggerClientEvent('ox_lib:notify', src, { description = msg, type = 'error' })
end

-- data = { r, g, b, brightness, range } to save, or nil/false to remove the colour.
RegisterNetEvent('fp_decorlights:server:setLight', function(decorationId, data)
    local src = source
    local now = GetGameTimer()
    if lastChange[src] and now - lastChange[src] < 750 then return end
    lastChange[src] = now

    decorationId = tonumber(decorationId)
    if not decorationId then return end
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local propertyId = enteredProperty(src)
    if not propertyId then return deny(src, 'You need to be inside your home.') end

    local decoration = MySQL.single.await('SELECT id, model, property_id FROM properties_decorations WHERE id = ?', { decorationId })
    if not decoration or decoration.property_id ~= propertyId then return end

    local property = MySQL.single.await('SELECT owner FROM properties WHERE id = ?', { propertyId })
    if not property or property.owner ~= player.PlayerData.citizenid then
        return deny(src, 'Only the owner of this home can change light colours.')
    end

    if not LightModelNames[tostring(decoration.model):lower()] then
        return deny(src, 'That item is not a light.')
    end

    if type(data) ~= 'table' then
        MySQL.query.await('DELETE FROM fp_decoration_lights WHERE decoration_id = ?', { decorationId })
        broadcast(propertyId, decorationId, false)
        return
    end

    local existing = MySQL.scalar.await('SELECT 1 FROM fp_decoration_lights WHERE decoration_id = ?', { decorationId })
    if not existing then
        local count = MySQL.scalar.await([[
            SELECT COUNT(*) FROM fp_decoration_lights l JOIN properties_decorations d ON d.id = l.decoration_id
            WHERE d.property_id = ?
        ]], { propertyId }) or 0
        if count >= Config.MaxLightsPerProperty then
            return deny(src, ('This home already has %d coloured lights (the limit).'):format(Config.MaxLightsPerProperty))
        end
    end

    local light = {
        r = ClampInt(data.r, 0, 255, 255),
        g = ClampInt(data.g, 0, 255, 255),
        b = ClampInt(data.b, 0, 255, 255),
        brightness = ClampInt(data.brightness, 1, #Config.Brightness, 2),
        range = ClampInt(data.range, 1, #Config.Range, 2),
    }
    MySQL.query.await([[
        INSERT INTO fp_decoration_lights (decoration_id, r, g, b, brightness, light_range) VALUES (?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE r = VALUES(r), g = VALUES(g), b = VALUES(b), brightness = VALUES(brightness), light_range = VALUES(light_range)
    ]], { decorationId, light.r, light.g, light.b, light.brightness, light.range })
    broadcast(propertyId, decorationId, light)
end)

AddEventHandler('playerDropped', function()
    lastChange[source] = nil
end)
