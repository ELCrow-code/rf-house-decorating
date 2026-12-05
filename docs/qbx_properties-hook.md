# qbx_properties hook (description only)

qbx_properties is GPL-3.0 and is not included in this repo. These are the changes made on our server in
`client/decorating.lua` and `config/client.lua` so the two add-ons plug in. Every changed line is marked
`-- FiveM Project 2026-12-05 (decor)`.

## client/decorating.lua
1. **E key** calls a new `openFurnitureMenu()`:
   - If `fp_decormenu` is started, it builds the category list (object, label, description, price from
     `fp_housing:GetBoxPrice`, thumbnail URL `https://cfx-nui-uz_AutoShot/shots/objects/<model>.png`, the
     old `screenshots/<model>.webp` as fallback, and `light = true` for Lighting / Colour Lights / Neon & Signs)
     and calls `exports.fp_decormenu:Open(categories)`.
   - Otherwise (or if the export fails) it opens the original ox_lib context menu.
2. The old "place a preview object" code from the ox_lib `onSelect` was moved into a shared `selectFurniture(args)`
   so both menus use it.
3. Local (not network) event handlers:
   - `fp_decormenu:client:selected (object, label)` -> `selectFurniture`
   - `fp_decormenu:client:closed (openClassic)` -> back to decorate controls, or open the ox list when
     "Classic list" was pressed
   - `fp_decorlights:client:pickerClosed` -> back to decorate controls
4. A `decorMenuOpen` flag is added to the Esc/Backspace guard so closing a menu does not exit decorate mode.
5. **C key** (control 26) on a selected placed object: if `exports.fp_decorlights:CanColour(model)` is true it calls
   `exports.fp_decorlights:OpenPicker(decorationId, entity)`. The cursor-mode help text gained `C - Light Colour`.
6. Model check: each furniture model must pass `IsModelInCdimage` and `IsModelValid`; unknown models are hidden
   from both menus and printed once in F8. Command `decorcheck` lists them again.
7. Category order gained `Colour Lights`, `Neon & Signs`, `Wall Art`, `Rugs`.

## config/client.lua
About 114 vanilla props were added (Lighting, new Colour Lights, new Neon & Signs, Plants, new Rugs with the
existing rugs moved in, new Wall Art, Electronics).

## Events fp_decorlights relies on (already fired for fp_housing)
- `fp_housing:client:decorationSpawned (id, model, coords, entity)`
- `fp_housing:client:decorationRemoved (id)`
- `fp_housing:client:clearDecorations ()`

Server side it uses the qbx_properties exports `GetEnteredProperty(src)` and reads `properties.owner`.
