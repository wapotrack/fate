function firstUpper(str) return string.gsub(tostring(str), "^%l", string.upper) end

-- Colores estandarizados para outputChatBox
ChatColors = {
    action  = { 70, 219, 2 },     -- Acciones de sistema/admin (verde)
    info    = { 180, 180, 180 },   -- Información/datos (gris)
    error   = { 255, 70, 70 },     -- Errores (rojo)
    title   = { 70, 219, 2 },      -- Títulos de secciones (verde)
    notify  = { 70, 219, 2 },      -- Notificaciones al jugador (verde)
    highlight = { 255, 255, 255 }, -- Texto destacado (blanco)
}

function chatAction(player, msg)
    outputChatBox(msg, player, 70, 219, 2)
end
function chatInfo(player, msg)
    outputChatBox(msg, player, 180, 180, 180)
end
function chatError(player, msg)
    outputChatBox(msg, player, 255, 70, 70)
end
function chatTitle(player, msg)
    outputChatBox(msg, player, 70, 219, 2)
end
Weapons = {     
    { slot = 0, category = "Hand", name = "Fist", id = 0, ammo = "-", clip = "-", replaces_ammo = "No", image = "fist" },
    { slot = 0, category = "Hand", name = "Brassknuckle", id = 1, ammo = 331, clip = "-", replaces_ammo = "No", image = "brassknuckle" },
    { slot = 1, category = "Melee", name = "Golfclub", id = 2, ammo = 333, clip = "-", replaces_ammo = "No", image = "golfclub" },
    { slot = 1, category = "Melee", name = "Nightstick", id = 3, ammo = 334, clip = "-", replaces_ammo = "No", image = "nightstick" },
    { slot = 1, category = "Melee", name = "Knife", id = 4, ammo = 335, clip = "-", replaces_ammo = "No", image = "knife" },
    { slot = 1, category = "Melee", name = "Bat", id = 5, ammo = 336, clip = "-", replaces_ammo = "No", image = "bat" },
    { slot = 1, category = "Melee", name = "Shovel", id = 6, ammo = 337, clip = "-", replaces_ammo = "No", image = "shovel" },
    { slot = 1, category = "Melee", name = "Poolstick", id = 7, ammo = 338, clip = "-", replaces_ammo = "No", image = "poolstick" },
    { slot = 1, category = "Melee", name = "Katana", id = 8, ammo = 339, clip = "-", replaces_ammo = "No", image = "katana" },
    { slot = 1, category = "Melee", name = "Chainsaw", id = 9, ammo = 341, clip = "-", replaces_ammo = "No", image = "chainsaw" },
    { slot = 2, category = "Handguns", name = "Colt 45", edf='colt', id = 22, ammo = 346, clip = "17 (34)", replaces_ammo = "Yes", image = "colt" },
    { slot = 2, category = "Handguns", name = "Silenced", edf='silenced', id = 23, ammo = 347, clip = "17", replaces_ammo = "Yes", image = "silenced" },
    { slot = 2, category = "Handguns", name = "Deagle", edf='deagle', id = 24, ammo = 348, clip = "7", replaces_ammo = "Yes", image = "deagle" },
    { slot = 3, category = "Shotguns", name = "Shotgun", edf='shotgun', id = 25, ammo = 349, clip = "1", replaces_ammo = "Yes", image = "shotgun" },
    { slot = 3, category = "Shotguns", name = "Sawed-off", edf='sawedoff', id = 26, ammo = 350, clip = "2 (4)", replaces_ammo = "Yes", image = "sawedoff" },
    { slot = 3, category = "Shotguns", name = "Combat Shotgun", edf='spas', id = 27, ammo = 351, clip = "7", replaces_ammo = "Yes", image = "combat_shotgun" },
    { slot = 4, category = "Sub-Machine Guns", name = "Uzi", edf='uzi', id = 28, ammo = 352, clip = "50 (100)", replaces_ammo = "Yes", image = "uzi" },
    { slot = 4, category = "Sub-Machine Guns", name = "MP5", edf='mp5', id = 29, ammo = 353, clip = "30", replaces_ammo = "Yes", image = "mp5" },
    { slot = 4, category = "Sub-Machine Guns", name = "Tec-9", edf='tec9', id = 32, ammo = 372, clip = "50 (100)", replaces_ammo = "Yes", image = "tec9" },
    { slot = 5, category = "Assault Rifles", name = "AK-47", edf='ak47', id = 30, ammo = 355, clip = "30", replaces_ammo = "Yes", image="ak47" },
    { slot = 5, category = "Assault Rifles", name = "M4", edf='m4', id = 31, ammo = 356, clip = "50", replaces_ammo = "Yes", image = "m4" },
    { slot = 6, category = "Rifles", name = "Rifle", edf='rifle', id = 33, ammo = 357, clip = "1", replaces_ammo = "Yes", image = "rifle" },
    { slot = 6, category = "Rifles", name = "Sniper", edf='sniper', id = 34, ammo = 358, clip = "1", replaces_ammo = "Yes", image = "sniper" },
    { slot = 7, category = "Heavy Weapons", name = "Rocket Launcher", id = 35, ammo = 359, clip = "1", replaces_ammo = "No", image = "rocket_launcher" },
    { slot = 7, category = "Heavy Weapons", name = "Rocket Launcher HS", id = 36, ammo = 360, clip = "1", replaces_ammo = "No", image = "rocket_launcher_hs" },
    { slot = 7, category = "Heavy Weapons", name = "Flamethrower", id = 37, ammo = 361, clip = "50", replaces_ammo = "No", image = "flamethrower" },
    { slot = 7, category = "Heavy Weapons", name = "Minigun", id = 38, ammo = 362, clip = "500", replaces_ammo = "No", image = "minigun" },
    { slot = 8, category = "Projectiles", name = "Grenade", edf='grenade', id = 16, ammo = 342, clip = "1", replaces_ammo = "No", image = "grenade" },
    { slot = 8, category = "Projectiles", name = "Teargas", id = 17, ammo = 343, clip = "1", replaces_ammo = "No", image = "teargas" },
    { slot = 8, category = "Projectiles", name = "Molotov", id = 18, ammo = 344, clip = "1", replaces_ammo = "No", image = "molotov" },
    { slot = 8, category = "Projectiles", name = "Satchel", id = 39, ammo = 363, clip = "1", replaces_ammo = "No", image = "satchel" },
    { slot = 9, category = "Special 1", name = "Spraycan", id = 41, ammo = 365, clip = "500", replaces_ammo = "No", image = "spraycan" },
    { slot = 9, category = "Special 1", name = "Fire Extinguisher", id = 42, ammo = 366, clip = "500", replaces_ammo = "No", image = "fire_extinguisher" },
    { slot = 9, category = "Special 1", name = "Camera", id = 43, ammo = 367, clip = "36", replaces_ammo = "No", image = "camera" },
    { slot = 10, category = "Gifts", name = "Dildo", id = 10, ammo = 321, clip = "-", replaces_ammo = "No", image = "dildo" },
    { slot = 10, category = "Gifts", name = "Purple Dildo", id = 11, ammo = 322, clip = "-", replaces_ammo = "No", image = "purple_dildo" },
    { slot = 10, category = "Gifts", name = "Vibrator", id = 12, ammo = 323, clip = "-", replaces_ammo = "No", image = "vibrator" },
    { slot = 10, category = "Gifts", name = "Silver Vibrator", id = 13, ammo = 324, clip = "-", replaces_ammo = "No", image = "silver_vibrator" },
    { slot = 10, category = "Gifts", name = "Flower", id = 14, ammo = 325, clip = "-", replaces_ammo = "No", image = "flower" },
    { slot = 10, category = "Gifts", name = "Cane", id = 15, ammo = 326, clip = "-", replaces_ammo = "No", image = "cane" },
    { slot = 11, category = "Special 2", name = "Nightvision", id = 44, ammo = 368, clip = "-", replaces_ammo = "No", image = "nightvision" },
    { slot = 11, category = "Special 2", name = "Infrared", id = 45, ammo = 369, clip = "-", replaces_ammo = "No", image = "infrared" },
    { slot = 11, category = "Special 2", name = "Parachute", id = 46, ammo = 371, clip = "-", replaces_ammo = "No", image = "parachute" },
    { slot = 12, category = "Satchel Detonator", name = "Bomb", id = 40, ammo = 364, clip = "-", replaces_ammo = "No", image = "bomb" }
}

WeaponsByID   = { }; 
WeaponsByName = { }; 
WeaponsByEDF = {  }
for k, v in pairs( Weapons ) do 
    WeaponsByID[v.id] = v; 
    WeaponsByName[v.name:lower()] = v; 
    if( v.edf ) then
        WeaponsByEDF[v.edf:lower()] = v; 
    end 
end

Configs = {
    Maps = {
        { 
            name = 'S4',
            maps = { 
                'arena_s41', 'arena_s41', 
                'arena_s42', 'arena_s42',
                'arena_s43', 'arena_s43',
                'arena_s44', 'arena_s44',
                'arena_s45', 'arena_s45',
                'arena_2', 'arena_2'; 
            }; 
            roadTo = 6;
        },
        {
            name = 'S5', 
            maps = {
                'arena_s51', 'arena_s51',
                'arena_s52', 'arena_s52',
                'arena_s53', 'arena_s53',
                'arena_s54', 'arena_s54',
                'arena_s55', 'arena_s55',
                'arena_2', 'arena_2'; 
            },
            roadTo = 6; 
        },
        {
            name = 'RWC',
            maps = {
                'arena_rwc1', 'arena_rwc1',
                'arena_rwc2', 'arena_rwc2',
                'arena_rwc3', 'arena_rwc3',
                'arena_rwc4', 'arena_rwc4',
                'arena_rwc5', 'arena_rwc5',
                'arena_2', 'arena_2'; 
            },
            roadTo = 6; 
        },
        {
            name = 'hs3',
            maps = {
                'arena_hs3_1', 'arena_hs3_1',
                'arena_hs3_2', 'arena_hs3_2',
                'arena_hs3_3', 'arena_hs3_3',
                'arena_hs3_4', 'arena_hs3_4',
                'arena_hs3_5', 'arena_hs3_5',
                'arena_2', 'arena_2'; 
            },
            roadTo = 6;
        },
        -- {
        --     name = 's1', 
        --     maps = {
        --         'protection_s11', 'protection_s11', 
        --         'protection_s12', 'protection_s12',
        --         'protection_s13', 'protection_s13',
        --         'protection_s14', 'protection_s14',
        --         'protection_s15', 'protection_s15',
        --         'arena_2', 'arena_2'; 
        --     }
        -- },
        {
            name = 'battleground',
            maps = {
                'battleground_1', 'battleground_1';
            },
            roadTo = 1;
        }
    }; 
    Weapons = {
        {
            name = 'ClassicFun',
            Weapons = {
                { edf = 'deagle', ammo = 3000 }; 
                { edf = 'shotgun', ammo = 3000 }; 
                { edf = 'm4', ammo = 3000 }; 
                { edf = 'rifle', ammo = 3000 }; 
                { edf = 'sniper', ammo = 3000 }; 
            }
        }; 
        {
            name = 'ClassicMatch', 
            Weapons = {
                { edf = 'deagle', ammo= 3000 }; 
                { edf = 'shotgun', ammo= 3000 }; 
                { edf = 'm4', ammo= 3000 }; 
                { edf = 'rifle', ammo= 3000 }; 
                { edf = 'sniper', ammo= 3000 };
                { edf = 'grenade', ammo= 1 }; 
            }
        }
    }
}


MatchPresets = { 
    ['tactics-league'] = { 
        Maps = { 's5', 's4', 'rwc'}; 
        Weapons = 'ClassicMatch', 
        roadTo = 2; 
        roundtimes = {
            arena = 60 * 4, 
            -- protection = 60 * 6
        }
    },
    ['battleground'] = {
        Maps = { 'battleground' };
        Weapons = 'ClassicMatch',
        roadTo = 1;
        isSingleMap = true;

    },
    ['duel'] = {
        Maps = { 'arena_20' };
        Weapons = 'ClassicMatch',
        roadTo = 10;
        isSingleMap = true;
        isDuel = true;
        roundtimes = {
            arena = 60 * 2, 
            -- protection = 60 * 6
        }
    },
    ['protection'] = {
        Maps = { 's1' };
        Weapons = 'ClassicMatch',
        roadTo = 6;
        isSingleMap = false;
        isDuel = false;
        roundtimes = {
            arena = 60 * 3.5, 
            -- protection = 60 * 6
        }
    },
    
}


Configs.MapsByName = { }; 
Configs.WeaponsByName = { }; 

for k, v in pairs( Configs.Maps ) do 
    Configs.MapsByName[v.name:lower()] = v; 
end
for k, v in pairs( Configs.Weapons ) do 
    Configs.WeaponsByName[v.name:lower()] = v; 
end

Lobby = {
    Positions = { 
        { 402.69138, 2535.70190, 16.54546 }; 
    }
}
Deathmatchs = {
    [2] = {
        name = 'Deathmatch',
        weapons = {
            { edf = 'deagle', ammo = 3000 }; 
            { edf = 'shotgun', ammo = 3000 }; 
        }; 
        positions = {
            {2637.1569824219, 1189.1455078125, 26.918153762817,111.07833862305, 0, 0},
            {2633.3742675781, 1191.7860107422, 26.918153762817,23.345733642578, 0, 0},
            {2631.3876953125, 1194.7813720703, 26.923290252686,74.120086669922, 0, 0},
            {2629.7175292969, 1195.2568359375, 26.923290252686,74.120086669922, 0, 0},
            {2628.1354980469, 1198.5672607422, 26.923290252686,357.92074584961, 0, 0},
            {2628.1958007812, 1200.3068847656, 26.923290252686,358.05505371094, 0, 0},
            {2628.408203125, 1206.7126464844, 26.923290252686,358.09979248047, 0, 0},
            {2628.4702148438, 1208.5903320312, 26.923290252686,358.09979248047, 0, 0},
            {2628.5727539062, 1210.8875732422, 26.923290252686,345.15393066406, 0, 0},
            {2630.4462890625, 1212.5466308594, 26.923290252686,299.49203491211, 0, 0},
            {2633.2138671875, 1213.4180908203, 26.923290252686,271.60955810547, 0, 0},
            {2635.7983398438, 1213.2357177734, 26.923290252686,281.95910644531, 0, 0},
            {2637.4274902344, 1214.5904541016, 26.923290252686,321.31903076172, 0, 0},
            {2638.6701660156, 1216.1427001953, 26.923290252686,321.31903076172, 0, 0},
            {2639.9252929688, 1219.1395263672, 26.923290252686,12.840484619141, 0, 0},
            {2640.3610839844, 1221.5775146484, 26.923290252686,326.99002075195, 0, 0},
            {2642.0725097656, 1222.8380126953, 26.923290252686,289.3896484375, 0, 0},
            {2644.1948242188, 1223.1719970703, 26.923290252686,270.09704589844, 0, 0},
            {2645.8068847656, 1222.7923583984, 26.923290252686,249.41683959961, 0, 0}
        }
    }
}



function deepCopy(orig)
    local orig_type = type(orig)
    local copy
    if orig_type == 'table' then
        copy = {}
        for orig_key, orig_value in next, orig, nil do
            copy[deepCopy(orig_key)] = deepCopy(orig_value)
        end
        setmetatable(copy, deepCopy(getmetatable(orig)))
    else
        copy = orig
    end
    return copy
end

function hex(red, green, blue, alpha)
	
	if( ( red < 0 or red > 255 or green < 0 or green > 255 or blue < 0 or blue > 255 ) or ( alpha and ( alpha < 0 or alpha > 255 ) ) ) then
		return nil
	end

	if alpha then
		return string.format("#%.2X%.2X%.2X%.2X", red, green, blue, alpha)
	else
		return string.format("#%.2X%.2X%.2X", red, green, blue)
	end

end



WConfig = { 
    Classes = { 
        ['default'] = {
            { 
                name = 'Assault',
                weapons = {
                    { 31, 999 }; 
                    { 24, 200 };
                    { 16, 1 };  
                }, 
                skin = 202; 
                limit = 0; --> 0 means no limit
            }, 
            {
                name = 'Sniper', 
                weapons = {
                    { 34, 60 };
                    { 29, 500 }; 
                    { 24, 300 };  
                    
                }, 
                skin = 201; 
                limit = 6; --> 6 players 2 snipers. 12 players, 3 snipers. 0->1sniper->6->2sniper->12->3sniper
            }, 
            {
                name = 'Medic',
                weapons = {
                    { 30, 999 };
                    { 25, 200 };
                    { 41, 800 };
                    { 17, 5 };
                },
                skin = 203;
                limit = 6;
            }, 
            {
                name = 'Engineer', 
                weapons = {
                    { 30, 400 }; 
                    { 25, 200 };
                    { 35, 2 };
                },
                skin = 205; 
                limit = 10; --> 10 players 2 tanks. 20 players, 4 tanks. 0->1tank->10->2tank->20->4tank
                mines = {
                    enabled = true; 
                    amount = 4; 
                }
            }
        }
    }; 
    Gangs = {
        ['default'] = {
            {
                name = 'MBP', 
                color = { 239, 0, 213 }; --> R, G, B;    
            }, 

            {
                name = 'CwD', 
                color = { 182, 13, 0 }; --> R, G, B;
            },
            {
                name = 'MSC', 
                color = { 0, 100, 255 }; --> R, G, B;
            },
                        {
                name = 'The NaVy', 
                color = { 130, 171, 60 }; --> R, G, B;
            },
                        {
                name = 'team2', 
                color = { 255, 255, 255 }; --> R, G, B;
            },
                        {
                name = 'team3', 
                color = { 255, 255, 255 }; --> R, G, B;
            }
        }
    }, 

    Maps = { 
        -- --> Bosques

        {
            name = 'lv'; 
            area = { -516.17767, 33.65303, 3300, 3300 }; 
            spawns = { 
                {1083.4064941406, 1075.1651611328, 10.8359375,307.87017822266 },
                {1068.8641357422, 2317.6875, 10.8203125,48.876770019531 },
                {2447.7619628906, 2514.4392089844, 10.759351730347,294.12097167969 },
                {2361.6823730469, 2325.7915039062, 8.140625,147.44500732422 },
                {2393.62109375, 1030.5311279297, 10.8203125,178.07269287109 },
                {2060.2954101562, 841.11437988281, 6.720703125,274.04977416992 },
                {1732.7907714844, 2031.9858398438, 10.8203125,74.007965087891 }
            }   
        },
        {
                name='bq', 
                area = {-1589.3175048828, -2712.8505859375, 1900, 1900 }, 
                spawns = {
                    {-282.33221435547, -2193.1037597656, 28.68684387207,97.729553222656 },
                    {-924.21575927734, -2232.5153808594, 39.883178710938,36.909973144531 },
                    {-1567.9920654297, -2700.26171875, 52.018661499023,11.037628173828 },
                    {-1428.0982666016, -1563.4801025391, 101.7578125,44.133666992188 },
                    {-777.04138183594, -1007.7760009766, 78.956344604492,293.10736083984 },
                    {-280.12628173828, -1134.2557373047, 27.78950881958,39.175109863281 },
                }   
            },

        -- {  
        --     {
        --         name='East', 
        --         friendlyName = 'East',
        --         area = {-1186.10546875, -3099.4768066406, 4300, 6100}, 
        --         spawns = {
        --             {215.24987792969, -1837.6677246094, 3.6687083244324,283.99038696289, 0, 2},
        --             {1081.0275878906, -1760.1752929688, 13.378334999084,297.13296508789, 0, 2},
        --             {2200.5500488281, -2168.2192382812, 13.390596389771,64.319519042969, 0, 2},
        --             {2732.6103515625, -1502.4501953125, 30.28125,28.264373779297, 0, 2},
        --             {1739.8386230469, -1160.8598632812, 23.633472442627,79.65185546875, 0, 2},
        --             {704.29425048828, -1001.908996582, 52.203125,66.108947753906, 0, 2},
        --             {476.69494628906, -409.87145996094, 28.267204284668,90.639465332031, 0, 2},
        --             {1505.0816650391, -25.828821182251, 22.896083831787,310.04904174805, 0, 2},
        --             {2409.9631347656, 318.12707519531, 32.6640625,94.582824707031, 0, 2},
        --             {2794.6477050781, 911.69195556641, 10.75,0.28134155273438, 0, 2},
        --             {1900.6142578125, 955.92510986328, 10.8203125,79.607360839844, 0, 2},
        --             {561.31365966797, 894.76623535156, -43.088092803955,271.18463134766, 0, 2},
        --             {1218.8955078125, 1681.7689208984, 6.7139477729797,343.5227355957, 0, 2},
        --             {1007.9145507812, 2257.7729492188, 10.671875,1.1065368652344, 0, 2},
        --             {2095.4243164062, 2782.5493164062, 10.83297252655,320.90960693359, 0, 2},
        --             {2566.2028808594, 2784.3522949219, 10.8203125,290.65161132812, 0, 2},
        --             {2882.0593261719, 2088.8757324219, 10.8203125,63.536437988281, 0, 2},
        --             {210.4930267334, 2447.80859375, 16.484375,229.92222595215, 0, 2},
        --             {-317.21044921875, 1017.4243164062, 19.72124671936,160.72998046875, 0, 46},
        --             {-954.01342773438, 1165.0866699219, 31.710750579834,107.86437988281, 0, 46},
        --             {-792.82354736328, -176.9856262207, 67.372138977051,302.78442382812, 0, 46},
        --             {-359.30355834961, -1046.5947265625, 59.363143920898,179.60174560547, 0, 46},
        --             {-35.307083129883, -2505.5678710938, 36.535148620605,0, 0, 46},
        --         }   
        --     },

        -- -- }, 
        -- --> Las Venturas
        -- {
        --     name = 'north'; 
        --     friendlyName = 'North';
        --     area = {-2995.3039550781, 47.392639160156, 6000, 3000}; 
        --     spawns = { 
        --         {2296.7907714844, 90.297012329102, 26.3359375,41.523071289062, 0, 46},
        --         {1636.1770019531, 290.755859375, 21.092706680298,58.375213623047, 0, 46},
        --         {961.11151123047, 385.94119262695, 19.962854385376,0, 0, 46},
        --         {-191.63967895508, 239.16302490234, 12.133040428162,0, 0, 46},
        --         {-1788.8079833984, 424.32568359375, 38.821510314941,139.79608154297, 0, 46},
        --         {-2165.337890625, 503.40994262695, 35.015625,81.899047851562, 0, 46},
        --         {-2836.2338867188, 969.32415771484, 43.749942779541,32.158264160156, 0, 46},
        --         {-2686.0087890625, 1951.2664794922, 63.193016052246,1.3665771484375, 0, 46},
        --         {-2344.8908691406, 2357.85546875, 5.2815890312195,315.03671264648, 0, 46},
        --         {-1902.3406982422, 2417.373046875, 52.182643890381,279.76135253906, 0, 46},
        --         {-884.25854492188, 1273.9442138672, 35.181903839111,0, 0, 46},
        --         {-300.7448425293, 986.99188232422, 18.956691741943,296.92633056641, 0, 46},
        --         {725.25531005859, 681.55163574219, 10.319844245911,324.31692504883, 0, 46},
        --         {1090.6224365234, 1076.0531005859, 10.8359375,56.828186035156, 0, 46},
        --         {2232.0556640625, 850.93029785156, 6.7419986724854,344.43753051758, 0, 46},
        --         {2800.6499023438, 1116.0207519531, 10.878099441528,0, 0, 46},
        --         {2576.6010742188, 1870.0843505859, 10.822219848633,11.06494140625, 0, 46},
        --         {1910.8674316406, 2535.8903808594, 6.8115005493164,15.356811523438, 0, 46},
        --         {855.12768554688, 2688.8083496094, 35.648815155029,73.412139892578, 0, 46},
        --         {-22.917325973511, 2333.875, 24.140625,80.587890625, 0, 46},
        --     }   
        -- }
    }
}; 

MapArea         = { }; 
