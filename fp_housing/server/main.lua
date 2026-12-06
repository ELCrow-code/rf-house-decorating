-- FiveM Project: server side for home benches and storage boxes
-- Access always goes through qbx_properties HasAccess (owner + keyholders).
-- FiveM Project: burglars can get a short grant to one cracked safe.

-- FiveM's joaat() works on the server. Look up benches and boxes by hash and by name
-- because decorations may be stored as a model name or as a hash.
local benchByHash = {}
local boxByHash = {}
local safeByHash = {}

local function modelHash(name)
    if type(name) == 'number' then return name end
    return joaat(tostring(name))
end

for name, data in pairs(Config.Benches) do
    local hash = modelHash(name)
    benchByHash[hash] = data
    benchByHash[name] = data
    benchByHash[tostring(hash)] = data
end

for name, data in pairs(Config.Boxes) do
    local hash = modelHash(name)
    boxByHash[hash] = data
    boxByHash[name] = data
    boxByHash[tostring(hash)] = data
end

for name in pairs(Config.SafeModels or {}) do
    local hash = modelHash(name)
    safeByHash[hash] = true
    safeByHash[name] = true
    safeByHash[tostring(hash)] = true
end

local function getBench(model)
    if benchByHash[model] then return benchByHash[model] end
    if type(model) == 'string' and tonumber(model) and benchByHash[tonumber(model)] then
        return benchByHash[tonumber(model)]
    end
    return benchByHash[modelHash(model)]
end

local function getBox(model)
    if boxByHash[model] then return boxByHash[model] end
    if type(model) == 'string' and tonumber(model) and boxByHash[tonumber(model)] then
        return boxByHash[tonumber(model)]
    end
    return boxByHash[modelHash(model)]
end

local function isSafe(model)
    if safeByHash[model] then return true end
    if type(model) == 'string' and tonumber(model) and safeByHash[tonumber(model)] then
        return true
    end
    return safeByHash[modelHash(model)] == true
end

local function stashId(decorationId)
    return ('fp_homebox_%s'):format(decorationId)
end

local function playerInProperty(src)
    if GetResourceState('qbx_properties') ~= 'started' then return nil end
    return exports.qbx_properties:GetEnteredProperty(src)
end

local function playerHasAccess(src, propertyId)
    local player = exports.qbx_core:GetPlayer(src)
    if not player or not propertyId then return false end
    return exports.qbx_properties:HasAccess(player.PlayerData.citizenid, propertyId) == true
end

local function getDecoration(decorationId)
    return MySQL.single.await('SELECT id, model, property_id FROM properties_decorations WHERE id = ?', { decorationId })
end

-- FiveM Project: temporary stash access after a successful safe crack.
-- crackGrants[src][decorationId] = unix expiry
local crackGrants = {}
local crackCooldown = {}
local pendingCrack = {}

local function hasCrackGrant(src, decorationId)
    local grants = crackGrants[src]
    if not grants then return false end
    local expires = grants[decorationId]
    if not expires then return false end
    if os.time() >= expires then
        grants[decorationId] = nil
        return false
    end
    return true
end

local function assertUse(src, decorationId, expect, allowGrant)
    local propertyId = playerInProperty(src)
    if not propertyId then
        return nil, 'You need to be inside the home.'
    end
    local granted = allowGrant and expect == 'box' and hasCrackGrant(src, decorationId)
    if not playerHasAccess(src, propertyId) and not granted then
        return nil, 'You do not have a key to this home.'
    end
    local dec = getDecoration(decorationId)
    if not dec or tonumber(dec.property_id) ~= tonumber(propertyId) then
        return nil, 'That is not in this home.'
    end
    if expect == 'bench' and not getBench(dec.model) then
        return nil, 'That is not a crafting bench.'
    end
    if expect == 'box' and not getBox(dec.model) then
        return nil, 'That is not a storage box.'
    end
    if granted and not isSafe(dec.model) then
        return nil, 'That is not a safe.'
    end
    return dec
end

RegisterNetEvent('fp_housing:server:openStash', function(decorationId)
    local src = source
    decorationId = tonumber(decorationId)
    if not decorationId then return end
    local dec, err = assertUse(src, decorationId, 'box', true)
    if not dec then
        exports.qbx_core:Notify(src, err, 'error')
        return
    end
    local cfg = getBox(dec.model)
    local id = stashId(decorationId)
    exports.ox_inventory:RegisterStash(id, cfg.label or 'Storage Box', cfg.slots or 20, cfg.maxWeight or 40000, false)
    exports.ox_inventory:forceOpenInventory(src, 'stash', id)
end)

-- Block anyone who is not the owner or a keyholder, and anyone not currently inside.
-- FiveM Project: a short crack grant on that one safe is also allowed.
exports.ox_inventory:registerHook('openInventory', function(payload)
    local id = payload.inventoryId
    if type(id) ~= 'string' then return false end
    local decorationId = id:match('^fp_homebox_(%d+)$')
    if not decorationId then return false end
    local dec = assertUse(payload.source, tonumber(decorationId), 'box', true)
    return dec ~= nil
end, {
    inventoryFilter = {
        '^fp_homebox_%d+',
    }
})

lib.callback.register('fp_housing:server:craft', function(source, decorationId, recipeIndex)
    decorationId = tonumber(decorationId)
    recipeIndex = tonumber(recipeIndex)
    if not decorationId or not recipeIndex then
        return { ok = false, message = 'Invalid craft.' }
    end
    local dec, err = assertUse(source, decorationId, 'bench')
    if not dec then
        return { ok = false, message = err }
    end
    local recipe = Config.Recipes[recipeIndex]
    if not recipe then
        return { ok = false, message = 'Unknown recipe.' }
    end

    for item, count in pairs(recipe.ingredients) do
        local have = exports.ox_inventory:GetItemCount(source, item) or 0
        if have < count then
            return { ok = false, message = ('You need %sx %s.'):format(count, item) }
        end
    end

    local giveCount = recipe.count or 1
    if not exports.ox_inventory:CanCarryItem(source, recipe.name, giveCount) then
        return { ok = false, message = 'You cannot carry that.' }
    end

    for item, count in pairs(recipe.ingredients) do
        local removed = exports.ox_inventory:RemoveItem(source, item, count)
        if not removed then
            return { ok = false, message = 'The ingredients could not be removed.' }
        end
    end

    local added = exports.ox_inventory:AddItem(source, recipe.name, giveCount)
    if not added then
        -- Give ingredients back if the result could not be added.
        for item, count in pairs(recipe.ingredients) do
            exports.ox_inventory:AddItem(source, item, count)
        end
        return { ok = false, message = 'The item could not be added.' }
    end

    return { ok = true, message = ('You crafted %sx %s.'):format(giveCount, recipe.label or recipe.name) }
end)

---Used by qbx_properties before deleting a decoration. Boxes with items cannot be removed.
---@param decorationId number
---@return boolean allowed
---@return string|nil reason
local function canRemoveDecoration(decorationId)
    decorationId = tonumber(decorationId)
    if not decorationId then return true end
    local dec = getDecoration(decorationId)
    if not dec or not getBox(dec.model) then
        return true
    end
    local id = stashId(decorationId)
    local ok, inv = pcall(function()
        return exports.ox_inventory:GetInventory(id, false)
    end)
    if not ok or type(inv) ~= 'table' then
        return true
    end
    local items = inv.items or inv
    if type(items) ~= 'table' then return true end
    for _, item in pairs(items) do
        if type(item) == 'table' and ((item.count and item.count > 0) or (item.amount and item.amount > 0)) then
            return false, 'Empty this storage box before removing it.'
        end
    end
    return true
end

exports('CanRemoveDecoration', canRemoveDecoration)

-- FiveM Project: charge for and cap placeable storage boxes. Called by qbx_properties
-- right before it inserts a NEW decoration. Returns ok, reason.
local function chargeForBox(src, propertyId, model)
    local cfg = getBox(model)
    if not cfg then return true end
    local function deny(msg)
        TriggerClientEvent('ox_lib:notify', src, { title = 'Storage', description = msg, type = 'error' })
        return false, msg
    end
    local rows = MySQL.query.await('SELECT model FROM properties_decorations WHERE property_id = ?', { propertyId }) or {}
    local count = 0
    for i = 1, #rows do
        if getBox(rows[i].model) then count = count + 1 end
    end
    local max = Config.MaxBoxesPerProperty or 10
    if count >= max then
        return deny(('This home already has the maximum of %d storage boxes.'):format(max))
    end
    local price = tonumber(cfg.price) or 0
    if price <= 0 then return true end
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return false, 'no player' end
    local bank = player.PlayerData.money.bank or 0
    local cash = player.PlayerData.money.cash or 0
    if bank + cash < price then
        return deny(('You need $%d to place a %s.'):format(price, cfg.label or 'storage box'))
    end
    local fromBank = math.min(bank, price)
    local fromCash = price - fromBank
    if fromBank > 0 then player.Functions.RemoveMoney('bank', fromBank, 'home-storage-box') end
    if fromCash > 0 then player.Functions.RemoveMoney('cash', fromCash, 'home-storage-box') end
    TriggerClientEvent('ox_lib:notify', src, { title = 'Storage', description = ('Paid $%d for a %s.'):format(price, cfg.label or 'storage box'), type = 'success' })
    return true
end
exports('ChargeForBox', chargeForBox)

-- FiveM Project: safe cracking
local function dispatchSafeCrack(src)
    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    local text = 'Safe cracking in progress at a home'
    if GetResourceState('fp_dispatch_bridge') == 'started' then
        local ok, sent = pcall(function()
            return exports.fp_dispatch_bridge:Custom(src, {
                message = text, dispatchCode = 'houserobbery', code = '10-90', icon = 'fas fa-house',
                priority = 2, coords = coords, jobs = { 'leo' },
            })
        end)
        if ok and sent then return end
    end
    TriggerEvent('police:server:policeAlert', text)
end

lib.callback.register('fp_housing:server:hasAccess', function(src)
    local propertyId = playerInProperty(src)
    if not propertyId then return false end
    return playerHasAccess(src, propertyId)
end)

lib.callback.register('fp_housing:server:beginCrack', function(src, decorationId)
    decorationId = tonumber(decorationId)
    if not decorationId then
        return { ok = false, message = 'Invalid safe.' }
    end
    if pendingCrack[src] then
        return { ok = false, message = 'You are already busy.' }
    end
    local now = os.time()
    local untilTime = crackCooldown[src]
    if untilTime and now < untilTime then
        return { ok = false, message = ('Wait %d seconds.'):format(untilTime - now) }
    end
    local propertyId = playerInProperty(src)
    if not propertyId then
        return { ok = false, message = 'You need to be inside the home.' }
    end
    if playerHasAccess(src, propertyId) then
        return { ok = false, message = 'You have a key. Just open the safe.' }
    end
    local dec = getDecoration(decorationId)
    if not dec or tonumber(dec.property_id) ~= tonumber(propertyId) or not isSafe(dec.model) then
        return { ok = false, message = 'That is not a safe in this home.' }
    end
    local item
    if (exports.ox_inventory:GetItemCount(src, 'expert_lockpick') or 0) > 0 then
        item = 'expert_lockpick'
    elseif (exports.ox_inventory:GetItemCount(src, 'lockpick') or 0) > 0 then
        item = 'lockpick'
    else
        return { ok = false, message = 'You need a lockpick or an expert lockpick.' }
    end
    local cfg = Config.SafeCrack or {}
    local difficulty = (cfg.Difficulty or {})[item]
    if type(difficulty) ~= 'table' then
        difficulty = { 'medium', 'hard' }
    end
    pendingCrack[src] = {
        decorationId = decorationId,
        propertyId = propertyId,
        item = item,
        started = now,
    }
    return { ok = true, difficulty = difficulty }
end)

lib.callback.register('fp_housing:server:finishCrack', function(src, success)
    local p = pendingCrack[src]
    pendingCrack[src] = nil
    if not p then return { ok = false } end
    local cfg = Config.SafeCrack or {}
    crackCooldown[src] = os.time() + (tonumber(cfg.PlayerCooldown) or 45)

    local propertyId = playerInProperty(src)
    local dec = getDecoration(p.decorationId)
    local valid = propertyId
        and tonumber(propertyId) == tonumber(p.propertyId)
        and dec
        and tonumber(dec.property_id) == tonumber(propertyId)
        and isSafe(dec.model)
        and not playerHasAccess(src, propertyId)
        and (exports.ox_inventory:GetItemCount(src, p.item) or 0) > 0

    if not valid then
        return { ok = false, message = 'You cannot crack that anymore.' }
    end

    local function maybeAlert(chance)
        if math.random(100) <= (tonumber(chance) or 0) then
            dispatchSafeCrack(src)
        end
    end

    if success ~= true then
        maybeAlert(cfg.AlertChanceFail or 40)
        if p.item == 'lockpick' and math.random(100) <= (tonumber(cfg.BreakChanceFail) or 30) then
            exports.ox_inventory:RemoveItem(src, 'lockpick', 1)
            return { ok = false, message = 'Your lockpick snapped.' }
        end
        return { ok = false, message = 'The safe stayed locked.' }
    end

    maybeAlert(cfg.AlertChanceSuccess or 100)
    local grantFor = tonumber(cfg.GrantSeconds) or 60
    crackGrants[src] = crackGrants[src] or {}
    crackGrants[src][p.decorationId] = os.time() + grantFor
    local box = getBox(dec.model)
    local id = stashId(p.decorationId)
    exports.ox_inventory:RegisterStash(id, box.label or 'Safe', box.slots or 15, box.maxWeight or 25000, false)
    exports.ox_inventory:forceOpenInventory(src, 'stash', id)
    return { ok = true, message = ('The safe is open for %d seconds.'):format(grantFor) }
end)

AddEventHandler('playerDropped', function()
    local src = source
    pendingCrack[src] = nil
    crackGrants[src] = nil
    crackCooldown[src] = nil
end)
