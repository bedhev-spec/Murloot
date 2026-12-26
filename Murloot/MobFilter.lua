-- Which mobs of an item the switches leave in the list. A mob goes when one switched-off group holds it.
local _, ns = ...
local Drops, Places, Saved = ns.Drops, ns.Places, ns.Saved
local MobFilter = { groups = { "elite", "rare", "dungeon" } }
ns.MobFilter = MobFilter

-- An unknown rank or zone is in no group. A rare elite is in two.
local holds = {
    elite = function(mob) return mob.rank == "elite" or mob.rank == "boss" or mob.rank == "rareElite" end,
    rare = function(mob) return mob.rank == "rare" or mob.rank == "rareElite" end,
    dungeon = Places.inDungeon,
}

-- For each group its size, and true at the place of each of its mobs. Reads every mob, so once per item and only when
-- a switch is off or asked about.
local function read(item)
    if item.groups then return item.groups end
    local groups = {}
    for _, group in ipairs(MobFilter.groups) do groups[group] = { size = 0 } end
    for place, code in ipairs(item.codes) do
        local mob = Drops.mob(code, item.drops[place])
        for name, group in pairs(groups) do
            if holds[name](mob) then
                group[place], group.size = true, group.size + 1
            end
        end
    end
    item.groups = groups
    return groups
end

function MobFilter.size(item, group) return read(item)[group].size end

-- The places of the mobs left, best first, or nil when every group is shown.
function MobFilter.places(item)
    local off = {}
    for _, group in ipairs(MobFilter.groups) do
        if Saved.hides(group) then off[#off + 1] = read(item)[group] end
    end
    if #off == 0 then return nil end
    local places = {}
    for place = 1, #item.codes do
        local hidden = false
        for _, group in ipairs(off) do hidden = hidden or group[place] end
        if not hidden then places[#places + 1] = place end
    end
    return places
end
