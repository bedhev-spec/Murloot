-- Where an item comes from when nobody has recorded its drop yet: mobs without a chance, and other ways. Of items in
-- Forever Drop Tables, only the other ways.
local _, ns = ...
local Data, Lines = ns.Data, ns.Lines
local Sources = {}
ns.Sources = Sources

-- The letters of tools/sources.py, as entries of Text.
local names = { v = "vendor", r = "reward", o = "object", f = "fished", c = "inside", q = "questItem" }
local sure = { vendor = true, reward = true }

-- Like Drops.item, but unknown = true and no drops; codes has the mob easiest to find first and can be empty.
-- ways: the other ways, most useful first. way: the one to name before the mobs, or nil. world = { low, high } stands for many mobs.
-- older = true: a part of it comes from data that can be outdated. corpses = {} for a quest item: the recorded corpses of its mobs
-- say nothing about it.
function Sources.item(code)
    local line = Lines.get(Data.sources.items, code)
    if not line then return nil end
    local item = { unknown = true, codes = {}, drops = {}, ways = {} }
    local letters, low, high, mobs = line:match("^(%l*)(%d*)-?(%d*)(%u*)$")
    for letter in letters:gmatch(".") do
        item.ways[#item.ways + 1] = names[letter]
        if letter == "x" then item.older = true elseif letter == "q" then item.corpses = {} end
    end
    for mob in mobs:gmatch("%u%u%u%u") do item.codes[#item.codes + 1] = mob end
    if low ~= "" then item.world = { low = tonumber(low), high = tonumber(high) } end
    local first = item.ways[1]
    if sure[first] or #item.codes == 0 and not (item.world and first == "questItem") then item.way = first end
    return item
end
