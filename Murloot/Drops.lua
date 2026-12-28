-- Which mobs drop an item, best first, and how often. The order and the world drops are computed by tools/drops.py.
local _, ns = ...
local Data, Lines, Names, Sources = ns.Data, ns.Lines, ns.Names, ns.Sources
local Drops = {}
ns.Drops = Drops

-- The recorded drops of an item, or nil. codes and drops have one entry per mob, best first. Some items also have corpses, those
-- their drops were counted on, rough[place] = true for a count to distrust, and quest = true when they drop only on their quest.
-- A world drop also has world = { low, high, drops, kills, chance }, for all mobs of these levels.
function Drops.item(code)
    local line = Lines.get(Data.drops.items, code)
    if not line then return nil end
    local item = { codes = {}, drops = {}, quest = line:find("^q") ~= nil }
    local low, high, total, kills, list = line:match("^(%d+)-(%d+)/(%d+)/(%d+);(.*)$")
    for mob, drops, corpses, rough in (list or line):gmatch("(%u+)(%d+)/?(%d*)(r?)") do
        local place = #item.codes + 1
        item.codes[place], item.drops[place] = mob, tonumber(drops)
        if corpses ~= "" then
            if not item.corpses then item.corpses, item.rough = {}, {} end
            item.corpses[place], item.rough[place] = tonumber(corpses), rough == "r" or nil
        end
    end
    if low then
        total, kills = tonumber(total), tonumber(kills)
        item.world = { low = tonumber(low), high = tonumber(high), drops = total, kills = kills, chance = total / kills }
    end
    return item
end

-- Adds the other ways of an item, and to one with corpses of its own the mobs that nobody has counted yet, without a chance.
local function complete(item, source)
    local other = source.ways[1] and source.ways[1] ~= "questItem"
    if item.corpses then
        local counted = {}
        for _, code in ipairs(item.codes) do counted[code] = true end
        for _, code in ipairs(source.codes) do
            if not counted[code] then
                item.codes[#item.codes + 1] = code
                item.open = true
            end
        end
    end
    item.ways = source.ways
    if item.open or other then item.older = source.older end
end

-- The same for a result of Search.find, or what Sources.item knows, or false. Read once and kept with the result.
-- open = true: some of its mobs have no chance yet.
function Drops.of(result)
    if result.item == nil then
        local item = Drops.item(result.code)
        local source = Sources.item(result.code)
        if item and source then complete(item, source) end
        result.item = item or source or false
    end
    return result.item
end

-- The mob at this place of an item.
function Drops.at(item, place)
    return Drops.mob(item.codes[place], item.drops[place], item.corpses and (item.corpses[place] or 0),
        item.rough and item.rough[place])
end

-- One mob of that list: drops, opened (looted corpses), chance, weak (rough, or too few corpses or drops to trust it),
-- and name, low, high, map, area and rank where known. Without drops, for a mob of Sources, there is no chance.
-- corpses: those of the item itself, empty ones too, instead of all recorded ones.
function Drops.mob(code, drops, corpses, rough)
    local opened, share, low, high, map, name =
        (Lines.get(Data.drops.mobs, code) or "0"):match("^(%d+)|?(%d*)|?(%d*)|?(%d*)|?(%d*)|?(.*)$")
    local known, knownLow, knownHigh, area, rank = Names.mob(code)
    opened = corpses or tonumber(opened)
    if corpses then share = nil end
    return {
        drops = drops, opened = opened, rough = rough, weak = not drops or rough or opened < 30 or drops < 3,
        chance = drops and (tonumber(share or "") or 10000) / 10000 * drops / opened,
        name = known or name ~= "" and name or nil,
        low = tonumber(low) or knownLow, high = tonumber(high) or knownHigh, map = tonumber(map), area = area,
        rank = rank,
    }
end
