-- FiveM Project: fp_decorlights settings
Config = {}

-- Furniture categories in qbx_properties config/client.lua whose items can take a colour.
-- Read at start, so new lamps added to these categories are colourable automatically.
Config.LightCategories = { 'Lighting', 'Colour Lights', 'Neon & Signs' }

-- Fallback list (used too, in case the qbx_properties config cannot be read).
Config.LightModels = {
    'ba_prop_battle_lights_wall_l_a',
    'h4_prop_battle_lights_ceiling_l_c',
    'apa_mp_h_lit_floorlampnight_07',
    'apa_mp_h_lit_floorlamp_17',
    'apa_mp_h_lit_floorlamp_13',
    'apa_mp_h_lit_floorlamp_03',
    'apa_mp_h_lit_floorlampnight_14',
    'apa_mp_h_lit_lamptable_005',
    'apa_mp_h_lit_lamptable_02',
    'apa_mp_h_lit_lamptable_09',
    'apa_mp_h_lit_lamptable_14',
    'apa_mp_h_lit_lamptable_21',
    'apa_mp_h_floorlamp_a',
    'apa_mp_h_floorlamp_b',
    'apa_mp_h_floorlamp_c',
    'v_res_m_lampstand',
    'v_res_m_lampstand2',
    'v_res_j_tablelamp1',
    'v_res_fa_lamp1on',
    'v_res_d_lampa',
    'hei_heist_lit_lightpendant_01',
    'hei_heist_lit_lightpendant_02',
    'xm_prop_lab_desk_lamp',
    'prop_cd_lamp',
    'prop_chall_lamp_01',
    'prop_chall_lamp_02',
    'v_ilev_fh_lampa_on',
    'prop_wall_light_05a',
    'prop_wall_light_07a',
    'prop_worklight_01a',
    'prop_worklight_03a',
    'prop_worklight_04b',
    'apa_mp_h_lit_floorlamp_01',
    'apa_mp_h_lit_floorlampnight_05',
    'apa_mp_h_lit_lamptablenight_16',
    'apa_mp_h_yacht_table_lamp_01',
    'sum_mp_h_yacht_table_lamp_01',
    'v_med_p_floorlamp',
    'xm_prop_lab_floor_lampa',
    'xm_prop_lab_ceiling_lampa',
    'xm_prop_lab_ceiling_lampb',
    'v_res_mdbedlamp',
    'm23_1_prop_m31_lamp_ceiling_03a',
    'm25_2_prop_m52_r_floorlamp',
    'ba_prop_battle_lights_tube_l_a',
    'ba_prop_battle_lights_tube_l_b',
    'ba_prop_battle_lights_floor',
    'ba_prop_battle_lights_floorblue',
    'ba_prop_battle_lights_floorred',
    'ba_prop_battle_lights_floor_l_a',
    'ba_prop_battle_lights_floor_l_b',
    'ba_prop_battle_lights_wall_l_b',
    'ba_prop_battle_lights_wall_l_c',
    'ba_prop_battle_lights_wall_l_d',
    'ba_prop_battle_lights_wall_l_e',
    'ba_prop_battle_lights_wall_l_f',
    'xs_prop_vipl_lights_floor',
    'prop_studio_light_01',
    'prop_studio_light_02',
    'prop_wall_light_02a',
    'prop_wall_light_03a',
    'prop_wall_light_04a',
    'prop_wall_light_05c',
    'ba_prop_battle_glowstick_01',
    'apa_mp_h_acc_candles_02',
    'apa_mp_h_acc_candles_04',
    'apa_mp_h_acc_candles_05',
    'vw_prop_vw_luckylight_on',
    'prop_barrachneon',
    'prop_cherenneon',
    'prop_patriotneon',
    'prop_beer_neon_02',
    'prop_beer_neon_03',
    'prop_beer_neon_04',
    'prop_beerneon',
    'prop_loggneon',
    'prop_ragganeon',
    'v_ret_neon_logger',
    'v_ret_neon_baracho',
    'sf_prop_sf_sign_neon_01a',
}

-- Presets shown in the picker. Colours are always steady: no flashing, no cycling.
Config.Presets = {
    { label = 'Warm White', r = 255, g = 196, b = 140 },
    { label = 'Cool White', r = 215, g = 232, b = 255 },
    { label = 'Red',        r = 255, g = 40,  b = 40  },
    { label = 'Orange',     r = 255, g = 128, b = 30  },
    { label = 'Yellow',     r = 255, g = 220, b = 60  },
    { label = 'Green',      r = 40,  g = 255, b = 90  },
    { label = 'Teal',       r = 30,  g = 230, b = 200 },
    { label = 'Blue',       r = 40,  g = 90,  b = 255 },
    { label = 'Purple',     r = 150, g = 60,  b = 255 },
    { label = 'Pink',       r = 255, g = 70,  b = 180 },
}

-- Brightness 1 = Low, 2 = Medium, 3 = High (light intensity)
Config.Brightness = { 1.5, 3.0, 6.0 }
-- Range 1 = Small, 2 = Medium, 3 = Large (metres)
Config.Range = { 3.0, 5.5, 8.5 }

Config.MaxDrawn = 10                -- nearest coloured lights drawn at once
Config.DrawDistance = 25.0          -- metres from the camera
Config.MaxLightsPerProperty = 24    -- coloured lights saved per property
Config.CeilingCheck = 15.0          -- a light needs a roof within this many metres (blocks yards)
