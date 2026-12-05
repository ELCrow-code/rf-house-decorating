-- FiveM Project: fp_decorlights client. Draws a steady coloured light on placed lamps inside homes.
-- Uses the local events qbx_properties already fires for fp_housing, so lights exist only while
-- the player is inside a property (decorations load on enter and are deleted on leave).

-- Hashes can come back signed or unsigned depending on the native, so compare them unsigned.
local function unsigned(h)
    h = tonumber(h) or 0
    if h < 0 then h = h + 4294967296 end
    return h
end

local lightHashes = {}
for name in pairs(LightModelNames) do
    lightHashes[unsigned(GetHashKey(name))] = true
end

local entities = {}   -- decorationId -> entity (light models only)
local saved = {}      -- decorationId -> { r, g, b, brightness, range }
local spots = {}      -- decorationId -> { x, y, z } light position, false when outdoors
local drawList = {}
local nextSort = 0
local fetchQueued = false
local picker = nil    -- { id, entity, light } while the colour picker is open

local function canColour(model)
    return lightHashes[unsigned(model)] == true
end
exports('CanColour', canColour)

-- Light position: centred over the model, about three quarters of the way up (near a lamp shade).
local function lightPosition(entity)
    local minDim, maxDim = GetModelDimensions(GetEntityModel(entity))
    local cx = (minDim.x + maxDim.x) / 2
    local cy = (minDim.y + maxDim.y) / 2
    local cz = minDim.z + (maxDim.z - minDim.z) * 0.75
    return GetOffsetFromEntityInWorldCoords(entity, cx, cy, cz)
end

-- Indoors only: inside a real interior, or with a roof/ceiling above the light (shells). Yards fail.
local function isIndoors(entity, pos)
    if GetInteriorFromEntity(entity) ~= 0 then return true end
    local ray = StartExpensiveSynchronousShapeTestLosProbe(pos.x, pos.y, pos.z + 0.25, pos.x, pos.y, pos.z + Config.CeilingCheck, 1 | 16, entity, 4)
    local _, hit = GetShapeTestResult(ray)
    return hit == 1 or hit == true
end

local function refreshSpot(id)
    local entity = entities[id]
    if not entity or not DoesEntityExist(entity) then spots[id] = nil return end
    local pos = lightPosition(entity)
    spots[id] = isIndoors(entity, pos) and pos or false
    nextSort = 0
end

local function lightValues(light)
    return light.r, light.g, light.b,
        Config.Range[light.range] or Config.Range[2],
        Config.Brightness[light.brightness] or Config.Brightness[2]
end

local function rebuildDrawList()
    local cam = GetFinalRenderedCamCoord()
    local list = {}
    for id, pos in pairs(spots) do
        local light = (picker and picker.id == id and picker.light) or saved[id]
        if pos and light then
            local dist = #(cam - pos)
            if dist <= Config.DrawDistance then
                local r, g, b, range, intensity = lightValues(light)
                list[#list + 1] = { dist = dist, x = pos.x, y = pos.y, z = pos.z, r = r, g = g, b = b, range = range, intensity = intensity }
            end
        end
    end
    table.sort(list, function(a, c) return a.dist < c.dist end)
    for i = #list, Config.MaxDrawn + 1, -1 do list[i] = nil end
    drawList = list
end

-- One thread. Idles at 500 ms when nothing is lit; steady light only (no flashing or cycling).
CreateThread(function()
    while true do
        if next(spots) and (next(saved) or picker) then
            local now = GetGameTimer()
            if now >= nextSort then
                rebuildDrawList()
                nextSort = now + 1000
            end
            for i = 1, #drawList do
                local l = drawList[i]
                DrawLightWithRange(l.x, l.y, l.z, l.r, l.g, l.b, l.range, l.intensity)
            end
            Wait(0)
        else
            if #drawList > 0 then drawList = {} end
            Wait(500)
        end
    end
end)

local function fetchLights()
    if fetchQueued then return end
    fetchQueued = true
    CreateThread(function()
        Wait(400)
        fetchQueued = false
        local result = lib.callback.await('fp_decorlights:getLights', false) or {}
        local fresh = {}
        for id, light in pairs(result) do
            local n = tonumber(id)
            if n then fresh[n] = light end
        end
        saved = fresh
        nextSort = 0
    end)
end

AddEventHandler('fp_housing:client:decorationSpawned', function(id, model, _, entity)
    id = tonumber(id)
    if not id or not entity or not DoesEntityExist(entity) then return end
    if not canColour(GetEntityModel(entity)) then return end
    entities[id] = entity
    refreshSpot(id)
    fetchLights()
end)

AddEventHandler('fp_housing:client:decorationRemoved', function(id)
    id = tonumber(id)
    if not id then return end
    entities[id] = nil
    spots[id] = nil
    nextSort = 0
end)

AddEventHandler('fp_housing:client:clearDecorations', function()
    entities, spots, saved, drawList = {}, {}, {}, {}
end)

RegisterNetEvent('fp_decorlights:client:update', function(id, light)
    id = tonumber(id)
    if not id then return end
    saved[id] = light or nil
    nextSort = 0
end)

-- Colour picker -----------------------------------------------------------

local function closePicker()
    if not picker then return end
    picker = nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    nextSort = 0
    TriggerEvent('fp_decorlights:client:pickerClosed')
end

exports('OpenPicker', function(id, entity)
    id = tonumber(id)
    if picker or not id or not entity or not DoesEntityExist(entity) or not canColour(GetEntityModel(entity)) then
        TriggerEvent('fp_decorlights:client:pickerClosed')
        return
    end
    entities[id] = entity
    refreshSpot(id)
    if spots[id] == false then
        lib.notify({ title = 'Light colour', description = 'Colour lights only work indoors.', type = 'error' })
        TriggerEvent('fp_decorlights:client:pickerClosed')
        return
    end
    local current = saved[id]
    picker = { id = id, entity = entity, light = current and lib.table.deepclone(current) or nil }
    SendNUIMessage({
        action = 'open',
        presets = Config.Presets,
        current = current,
        hasColour = current ~= nil,
    })
    SetNuiFocus(true, true)
end)

local function readLight(data)
    if type(data) ~= 'table' then return nil end
    return {
        r = ClampInt(data.r, 0, 255, 255),
        g = ClampInt(data.g, 0, 255, 255),
        b = ClampInt(data.b, 0, 255, 255),
        brightness = ClampInt(data.brightness, 1, #Config.Brightness, 2),
        range = ClampInt(data.range, 1, #Config.Range, 2),
    }
end

RegisterNUICallback('preview', function(data, cb)
    cb(1)
    if not picker then return end
    picker.light = readLight(data)
    nextSort = 0
end)

RegisterNUICallback('save', function(data, cb)
    cb(1)
    if not picker then return end
    local light = readLight(data)
    if light then TriggerServerEvent('fp_decorlights:server:setLight', picker.id, light) end
    closePicker()
end)

RegisterNUICallback('off', function(_, cb)
    cb(1)
    if not picker then return end
    TriggerServerEvent('fp_decorlights:server:setLight', picker.id, false)
    closePicker()
end)

RegisterNUICallback('close', function(_, cb)
    cb(1)
    closePicker()
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() or not picker then return end
    SetNuiFocus(false, false)
    TriggerEvent('fp_decorlights:client:pickerClosed')
end)
