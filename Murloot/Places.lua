-- Where a mob is: the zone name, given by the game in its own language, and whether it is a dungeon.
local _, ns = ...
local Places = {}
ns.Places = Places

local maps = { [213] = true, [279] = true } -- Ragefire Chasm, Wailing Caverns
local areas = {}
for area in ([[
    209 491 717 718 719 721 722 796 1176 1337 1477 1581 1583 1584 1977 2017 2057 2100 2159 2437 2557 2677 2717 3428 3429
    3456 16394 16544 16550 16554 16597 16611 16620 16667 16732 16842 16871 16919 17191 17803 17804
]]):gmatch("%d+") do areas[tonumber(area)] = true end

-- Dungeons and raids of the game. Some of their mobs have the map of the land outside, so the area counts too.
function Places.inDungeon(mob)
    return maps[mob.map] or areas[mob.area] or false
end

-- mob: from Drops.mob. Drop Tables gives a map; for the other mobs, and for those in a dungeon, QuestieDB gives a game area.
function Places.name(mob)
    local area = mob.area and C_Map.GetAreaInfo(mob.area)
    if area == "" then area = nil end
    if area and areas[mob.area] then return area end
    local info = mob.map and C_Map.GetMapInfo(mob.map)
    local name = info and info.name or area
    return name ~= "" and name or nil
end
