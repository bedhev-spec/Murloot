-- Which mobs drop an item, best first, and how often. The order and the world drops are computed by tools/drops.py.
local _, ns = ...
local Data, Lines, Names, Sources = ns.Data, ns.Lines, ns.Names, ns.Sources
local Drops = {}
ns.Drops = Drops

-- The recorded drops of an item, or nil. codes and drops have one entry per mob, best first.
-- A world drop also has world = { low, high, drops, kills, chance }, for all mobs of these levels.
function Drops.item(code)
    local line = Lines.get(Data.drops.items, code)
    if not line then return nil end
    local item = { codes = {}, drops = {} }
    local low, high, total, kills, list = line:match("^(%d+)-(%d+)/(%d+)/(%d+);(.*)$")
    for mob, drops in (list or line):gmatch("(%u+)(%d+)") do
        item.codes[#item.codes + 1], item.drops[#item.drops + 1] = mob, tonumber(drops)
    end
    if low then
        total, kills = tonumber(total), tonumber(kills)
        item.world = { low = tonumber(low), high = tonumber(high), drops = total, kills = kills, chance = total / kills }
    end
    return item
end

-- The same for a result of Search.find, or what Sources.item knows, or false. Read once and kept with the result.
function Drops.of(result)
    if result.item == nil then result.item = Drops.item(result.code) or Sources.item(result.code) or false end
    return result.item
end

-- One mob of that list: drops, opened (looted corpses), chance, weak (too few corpses or drops to trust it),
-- and name, low, high, map, area and rank where known. Without drops, for a mob of Sources, there is no chance.
function Drops.mob(code, drops)
    local opened, share, low, high, map, name =
        (Lines.get(Data.drops.mobs, code) or "0"):match("^(%d+)|?(%d*)|?(%d*)|?(%d*)|?(%d*)|?(.*)$")
    local known, knownLow, knownHigh, area, rank = Names.mob(code)
    opened = tonumber(opened)
    return {
        drops = drops, opened = opened, weak = not drops or opened < 30 or drops < 3,
        chance = drops and (tonumber(share) or 10000) / 10000 * drops / opened,
        name = known or name ~= "" and name or nil,
        low = tonumber(low) or knownLow, high = tonumber(high) or knownHigh, map = tonumber(map), area = area,
        rank = rank,
    }
end
