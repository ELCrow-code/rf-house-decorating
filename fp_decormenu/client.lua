-- FiveM Project: picture grid furniture menu for qbx_properties decorating.
-- qbx_properties calls exports.fp_decormenu:Open(categories) and listens for the
-- local client events fp_decormenu:client:selected and fp_decormenu:client:closed.

local isOpen = false

local function readKvpList(key)
    local raw = GetResourceKvpString(key)
    if not raw then return {} end
    local ok, data = pcall(json.decode, raw)
    if ok and type(data) == 'table' then return data end
    return {}
end

local function close(openClassic)
    if not isOpen then return end
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    TriggerEvent('fp_decormenu:client:closed', openClassic == true)
end

-- categories = { { name = 'Lighting', items = { { object, label, description, price, thumb, fallback, light }, ... } }, ... }
exports('Open', function(categories)
    if isOpen or type(categories) ~= 'table' then return end
    isOpen = true
    SendNUIMessage({
        action = 'open',
        categories = categories,
        favorites = readKvpList('favorites'),
        recent = readKvpList('recent'),
    })
    SetNuiFocus(true, true)
end)

exports('Close', function() close(false) end)
exports('IsOpen', function() return isOpen end)

RegisterNUICallback('select', function(data, cb)
    cb(1)
    if type(data) == 'table' and type(data.object) == 'string' then
        if type(data.recent) == 'table' then
            SetResourceKvp('recent', json.encode(data.recent))
        end
        TriggerEvent('fp_decormenu:client:selected', data.object, data.label)
    end
    close(false)
end)

RegisterNUICallback('close', function(data, cb)
    cb(1)
    close(type(data) == 'table' and data.classic == true)
end)

RegisterNUICallback('saveFavorites', function(data, cb)
    cb(1)
    if type(data) == 'table' and type(data.favorites) == 'table' then
        SetResourceKvp('favorites', json.encode(data.favorites))
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() or not isOpen then return end
    SetNuiFocus(false, false)
    TriggerEvent('fp_decormenu:client:closed', false)
end)
