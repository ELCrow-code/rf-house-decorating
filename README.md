# rf-house-decorating

House decorating add-ons built for the Rank & File FiveM (Qbox) server.

- **fp_decormenu**: a picture-grid furniture browser (categories, search, favorites, recent, prices, "Colour" badge on lights). Replaces the long text list while decorating; the original list stays available as a fallback.
- **fp_decorlights**: lets a home owner give placed lamps a steady coloured light (presets plus a custom colour picker, three brightness and range steps). Saved per decoration in MariaDB, drawn only while players are inside the property, indoors only, and never flashing.

Both are written for [qbx_properties](https://github.com/Qbox-project/qbx_properties). That resource needs a small hook, described in [docs/qbx_properties-hook.md](docs/qbx_properties-hook.md). No qbx_properties code is included here.

## Requirements
- qbx_properties (with the hook), ox_lib, oxmysql, qbx_core
- Optional: [uz_AutoShot](https://github.com/uz-scripts/uz_AutoShot) for furniture thumbnails (`shots/objects/<model>.png`). Thumbnails are generated on your own server and are not part of this repo.

## Install
1. Copy `fp_decormenu` and `fp_decorlights` into your resources.
2. In `server.cfg`, after qbx_properties (and fp_housing if used):
   ```
   ensure fp_decormenu
   ensure fp_decorlights
   ```
3. fp_decorlights creates its table `fp_decoration_lights` on start (foreign key to `properties_decorations`, deleted with the decoration).

## fp_decorlights performance
- One client thread; sleeps 500 ms when no coloured lights are loaded.
- Draws at most `Config.MaxDrawn` (10) nearest lights within 25 m, re-sorted once a second.
- Lights exist only for decorations loaded for the property you are inside.

## Credits
Original work by ELCrow-code. GTA V prop model names are referenced by name only; no game files are included.
