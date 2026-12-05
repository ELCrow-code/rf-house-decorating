-- FiveM Project: which models can take a colour (by name, lower case)
LightModelNames = {}

for i = 1, #Config.LightModels do
    LightModelNames[Config.LightModels[i]:lower()] = true
end

-- Also read the live furniture categories from qbx_properties, so new lamps work without editing this file.
do
    local raw = LoadResourceFile('qbx_properties', 'config/client.lua')
    if raw then
        local chunk = load(raw, '@qbx_properties/config/client.lua', 't', {})
        local ok, cfg = false, nil
        if chunk then ok, cfg = pcall(chunk) end
        if ok and type(cfg) == 'table' and type(cfg.furniture) == 'table' then
            for _, category in ipairs(Config.LightCategories) do
                for _, item in ipairs(cfg.furniture[category] or {}) do
                    if type(item.object) == 'string' then
                        LightModelNames[item.object:lower()] = true
                    end
                end
            end
        end
    end
end

function ClampInt(value, min, max, default)
    value = tonumber(value)
    if not value or value ~= value then return default end
    value = math.floor(value + 0.5)
    if value < min then return min end
    if value > max then return max end
    return value
end
