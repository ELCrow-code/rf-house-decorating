-- FiveM Project: interactions on placed crafting benches and storage boxes
local attached = {} -- [decorationId] = { entity, targetId, point }
local hasAccess = false
local accessKnown = false
local cracking = false

local function joaat(model)
    if type(model) == 'number' then return model end
    return GetHashKey(tostring(model))
end

local function lookup(model)
    local hash = joaat(model)
    for name, data in pairs(Config.Benches) do
        if joaat(name) == hash then
            return 'bench', data, name
        end
    end
    for name, data in pairs(Config.Boxes) do
        if joaat(name) == hash then
            return 'box', data, name
        end
    end
    return nil
end

local function isSafeModel(model)
    local hash = joaat(model)
    for name in pairs(Config.SafeModels or {}) do
        if joaat(name) == hash then return true end
    end
    return false
end

local function refreshAccess()
    hasAccess = lib.callback.await('fp_housing:server:hasAccess', false) == true
    accessKnown = true
end

local function hasCrackPick()
    if GetResourceState('ox_inventory') ~= 'started' then return false end
    return (exports.ox_inventory:Search('count', 'expert_lockpick') or 0) > 0
        or (exports.ox_inventory:Search('count', 'lockpick') or 0) > 0
end

local function crackSafe(decorationId)
    if cracking then return end
    cracking = true
    local begin = lib.callback.await('fp_housing:server:beginCrack', false, decorationId)
    if not begin or not begin.ok then
        exports.qbx_core:Notify((begin and begin.message) or 'You cannot crack that.', 'error')
        cracking = false
        return
    end

    local ped = cache.ped
    local dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@'
    lib.requestAnimDict(dict)
    TaskPlayAnim(ped, dict, 'machinic_loop_mechandplayer', 3.0, 3.0, -1, 49, 0, false, false, false)
    local success = lib.skillCheck(begin.difficulty, { 'w', 'a', 's', 'd' })
    ClearPedTasks(ped)

    local res = lib.callback.await('fp_housing:server:finishCrack', false, success == true)
    if res and res.ok then
        exports.qbx_core:Notify(res.message or 'The safe is open.', 'success')
    else
        exports.qbx_core:Notify((res and res.message) or 'The safe stayed locked.', 'error')
    end
    cracking = false
end

local function detach(id)
    local entry = attached[id]
    if not entry then return end
    if GetResourceState('ox_target') == 'started' then
        local names = entry.targetNames
        if not names and entry.targetName then
            names = { entry.targetName }
        end
        if names then
            for i = 1, #names do
                pcall(function()
                    exports.ox_target:removeLocalEntity(entry.entity, names[i])
                end)
            end
        end
    end
    if entry.point then
        entry.point:remove()
    end
    attached[id] = nil
end

local function ingredientText(ingredients)
    local parts = {}
    for name, count in pairs(ingredients) do
        parts[#parts + 1] = ('%sx %s'):format(count, name)
    end
    table.sort(parts)
    return table.concat(parts, ', ')
end

local crafting = false

local function openCraftMenu(decorationId, benchLabel)
    if crafting then return end
    local options = {}
    for i = 1, #Config.Recipes do
        local recipe = Config.Recipes[i]
        options[#options + 1] = {
            title = ('%s x%s'):format(recipe.label, recipe.count or 1),
            description = ingredientText(recipe.ingredients),
            metadata = { { label = 'Time', value = ('%.1f sec'):format((recipe.duration or 4000) / 1000) } },
            onSelect = function()
                if crafting then return end
                crafting = true
                local duration = recipe.duration or 4000
                local ok = lib.progressCircle({
                    duration = duration,
                    label = ('Crafting %s...'):format(recipe.label),
                    position = 'bottom',
                    useWhileDead = false,
                    canCancel = true,
                    disable = { move = true, car = true, combat = true },
                    anim = { dict = 'mini@repair', clip = 'fixing_a_player' },
                })
                crafting = false
                if not ok then
                    exports.qbx_core:Notify('You stopped crafting.', 'error')
                    return
                end
                local result = lib.callback.await('fp_housing:server:craft', false, decorationId, i)
                if result and result.ok then
                    exports.qbx_core:Notify(result.message or 'Crafted.', 'success')
                else
                    exports.qbx_core:Notify((result and result.message) or 'You cannot craft that.', 'error')
                end
            end,
        }
    end
    lib.registerContext({
        id = 'fp_housing_craft',
        title = benchLabel or 'Crafting Bench',
        options = options,
    })
    lib.showContext('fp_housing_craft')
end

local function attach(id, model, coords, entity)
    detach(id)
    local kind, data = lookup(model)
    if not kind then return end
    if not coords then return end
    if not accessKnown then
        refreshAccess()
    end
    local entry = { entity = entity, kind = kind, data = data }
    local safe = kind == 'box' and isSafeModel(model)

    if GetResourceState('ox_target') == 'started' and entity and DoesEntityExist(entity) then
        local targetName = kind == 'bench' and 'fp_housing_craft' or 'fp_housing_stash'
        local options = {
            {
                name = targetName,
                label = kind == 'bench' and 'Craft' or ('Open ' .. (data.label or 'Storage')),
                icon = kind == 'bench' and 'fa-solid fa-hammer' or 'fa-solid fa-box',
                distance = Config.InteractDistance,
                onSelect = function()
                    if kind == 'bench' then
                        openCraftMenu(id, data.label)
                    else
                        TriggerServerEvent('fp_housing:server:openStash', id)
                    end
                end,
            },
        }
        if safe then
            options[#options + 1] = {
                name = 'fp_housing_crack',
                label = 'Crack safe',
                icon = 'fa-solid fa-unlock-keyhole',
                distance = Config.InteractDistance,
                canInteract = function()
                    return not hasAccess and not cracking and hasCrackPick()
                end,
                onSelect = function()
                    crackSafe(id)
                end,
            }
        end
        local ok = pcall(function()
            exports.ox_target:addLocalEntity(entity, options)
        end)
        if ok then
            entry.targetId = true
            entry.targetName = targetName
            entry.targetNames = {}
            for i = 1, #options do
                entry.targetNames[i] = options[i].name
            end
        end
    end

    -- E prompt as a backup (and for players who do not use the target eye)
    entry.point = lib.points.new({
        coords = vec3(coords.x, coords.y, coords.z),
        distance = Config.InteractDistance + 0.5,
        nearby = function(self)
            if IsDecorating then return end
            local prompt
            if kind == 'bench' then
                prompt = '[E] - Craft'
            elseif safe and not hasAccess then
                prompt = '[E] - Crack Safe'
            else
                prompt = '[E] - ' .. (data.label or 'Storage')
            end
            qbx.drawText3d({
                coords = self.coords,
                text = prompt,
            })
            if IsControlJustPressed(0, 38) then
                if kind == 'bench' then
                    openCraftMenu(id, data.label)
                elseif safe and not hasAccess then
                    crackSafe(id)
                else
                    TriggerServerEvent('fp_housing:server:openStash', id)
                end
            end
        end,
    })

    attached[id] = entry
end

RegisterNetEvent('fp_housing:client:decorationSpawned', function(id, model, coords, entity)
    attach(id, model, coords, entity)
end)

RegisterNetEvent('fp_housing:client:decorationRemoved', function(id)
    detach(id)
end)

RegisterNetEvent('fp_housing:client:clearDecorations', function()
    for id in pairs(attached) do
        detach(id)
    end
    accessKnown = false
    hasAccess = false
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for id in pairs(attached) do
        detach(id)
    end
end)

-- FiveM Project: let qbx_properties show the price in the decorating menu.
exports('GetBoxPrice', function(model)
    local b = Config.Boxes[model]
    return b and b.price or nil
end)
