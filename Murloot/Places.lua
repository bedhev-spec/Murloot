-- Name of the zone or dungeon of a mob, given by the game in its own language.
local _, ns = ...
local Places = {}
ns.Places = Places

-- mob: from Drops.mob. Drop Tables gives a map; for the other mobs QuestieDB gives a game area.
function Places.name(mob)
    local info = mob.map and C_Map.GetMapInfo(mob.map)
    local name = info and info.name or mob.area and C_Map.GetAreaInfo(mob.area)
    return name ~= "" and name or nil
end
