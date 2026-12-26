-- Which mobs drop an item, best first, and how often. The order and the world drops are computed by tools/drops.py.
local _, ns = ...
local Data, Lines, Names = ns.Data, ns.Lines, ns.Names
local Drops = {}
ns.Drops = Drops

-- The recorded drops of an item, or nil. codes and drops have one entry per mob, best first.
-- A world drop also has world = { low, high, kills, drops, chance }, for mobs of these levels.
function Drops.item(code)
    local line = Lines.get(Data.drops.items, code)
    if not line then return nil end
    local item, total = { codes = {}, drops = {} }, 0
    local low, high, kills, list = line:match("^(%d+)-(%d+)/(%d+);(.*)$")
    for mob, drops in (list or line):gmatch("(%u+)(%d+)") do
        drops = tonumber(drops)
        total = total + drops
        item.codes[#item.codes + 1], item.drops[#item.drops + 1] = mob, drops
    end
    if low then
        kills = tonumber(kills)
        item.world = { low = tonumber(low), high = tonumber(high), kills = kills, drops = total, chance = total / kills }
    end
    return item
end

-- One mob of that list: drops, opened (looted corpses), chance, weak (too few corpses or drops to trust it),
-- and name, low, high, map, area where known.
function Drops.mob(code, drops)
    local opened, share, low, high, map, name =
        Lines.get(Data.drops.mobs, code):match("^(%d+)|?(%d*)|?(%d*)|?(%d*)|?(%d*)|?(.*)$")
    local known, knownLow, knownHigh, area = Names.mob(code)
    opened = tonumber(opened)
    return {
        drops = drops, opened = opened, weak = opened < 30 or drops < 3,
        chance = (tonumber(share) or 10000) / 10000 * drops / opened,
        name = known or name ~= "" and name or nil,
        low = tonumber(low) or knownLow, high = tonumber(high) or knownHigh, map = tonumber(map), area = area,
    }
end
