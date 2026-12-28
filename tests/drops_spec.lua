-- The mobs of an item, their chances and places, and world drops.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local ns = support.loaded()
local Drops, code = ns.Drops, ns.Lines.code
local function near(got, expected) assert(math.abs(got - expected) < 1e-9, got) end

equal(Drops.item(code(4306)), nil) -- in the names, never dropped

local linen = Drops.item(code(2589))
equal(#linen.codes, 3)
equal(linen.world, nil)
local best = Drops.mob(linen.codes[1], linen.drops[1])
equal(best.name, "New Mob") -- only the drop source names it
equal(best.weak, true) -- 10 corpses
near(best.chance, 1)
local pillager = Drops.mob(linen.codes[2], linen.drops[2])
equal(pillager.name, "Defias Pillager")
equal(pillager.drops, 94)
equal(pillager.opened, 312)
equal(pillager.weak, false)
near(pillager.chance, .93 * 94 / 312) -- 7% of the kills had no loot
equal(pillager.low, 14); equal(pillager.high, 15); equal(pillager.map, 1436); equal(pillager.rank, "elite")
local miner = Drops.mob(linen.codes[3], linen.drops[3])
near(miner.chance, 40 / 412)
equal(miner.low, 6); equal(miner.high, 7); equal(miner.map, nil); equal(miner.area, 12) -- from the names file

local wool = Drops.item(code(2592))
equal(Drops.mob(wool.codes[1], wool.drops[1]).weak, false) -- 3 drops on 412 corpses is enough
equal(Drops.mob(wool.codes[1], 2).weak, true) -- 2 drops never are
local get = ns.Lines.get
for corpses, weak in pairs({ [29] = true, [30] = false }) do
    ns.Lines.get = function() return tostring(corpses) end
    equal(Drops.mob("AABO", 3).weak, weak)
end
ns.Lines.get = get

-- A mob that may drop the item: its corpses are known or not, its chance never.
local mob = Drops.mob(code(589))
equal(mob.chance, nil); equal(mob.weak, true); equal(mob.opened, 312); equal(mob.map, 1436)
mob = Drops.mob(code(643)) -- never looted
equal(mob.name, "Sneed"); equal(mob.opened, 0); equal(mob.high, 20); equal(mob.area, 1581); equal(mob.chance, nil)

local unknown = Drops.item(code(250100))
mob = Drops.mob(unknown.codes[1], unknown.drops[1])
equal(mob.name, nil); equal(mob.high, nil); equal(mob.map, nil); equal(mob.area, nil); equal(mob.rank, nil)

local staff = Drops.item(code(873))
equal(#staff.codes, 4) -- one has no level, so its drop is not in the numbers of the world drop
equal(staff.world.low, 6); equal(staff.world.high, 15)
equal(staff.world.drops, 3); equal(staff.world.kills, 1247)
near(staff.world.chance, 3 / 1247)

-- For a search result the item is read once, also when it has no drop.
local item, reads = Drops.item, 0
Drops.item = function(...)
    reads = reads + 1
    return item(...)
end
local known = { code = code(19) } -- no drop, but Sources knows where it comes from
equal(Drops.of(known).unknown, true)
equal(Drops.of(known), Drops.of(known))
equal(reads, 1)
reads = 0
local found, none = { code = code(2592) }, { code = code(4306) }
equal(Drops.of(found), Drops.of(found))
equal(#found.item.codes, 2)
equal(Drops.of(none), false)
equal(Drops.of(none), false)
equal(reads, 2)

-- A quest item: the counts are of its own corpses, and the mobs nobody has counted come last, without a chance.
local candle = Drops.of({ code = code(772) })
equal(candle.quest, true); equal(candle.open, true); equal(#candle.codes, 3)
mob = Drops.at(candle, 1)
near(mob.chance, 12 / 19); equal(mob.opened, 19); equal(mob.weak, true); equal(mob.map, nil); equal(mob.area, 12)
mob = Drops.at(candle, 2)
near(mob.chance, 2 / 3); equal(mob.weak, true); equal(mob.rough, true); equal(Drops.at(candle, 1).rough, nil)
mob = Drops.at(candle, 3)
equal(mob.chance, nil); equal(mob.opened, 0); equal(mob.name, "Defias Pillager")
near(Drops.mob(code(589), 10, 20).chance, .5) -- its share of kills with loot is of other corpses
equal(Drops.mob(code(589), 10, 40).weak, false); equal(Drops.mob(code(589), 10, 40, true).weak, true)
equal(Drops.at(Drops.item(code(2592)), 1).opened, 412)
equal(Drops.item(code(2589)).quest, false); equal(Drops.item(code(2589)).corpses, nil)
-- Another item keeps only what was recorded, and a quest item can have no other source.
ns.Data.sources.items = "\nABDSqxAABOAAAG\nADVPxAACQ\n"
equal(#Drops.of({ code = code(2589) }).codes, 3)
candle = Drops.of({ code = code(772) })
equal(#candle.codes, 2); equal(candle.open, nil); equal(candle.older, nil) -- all is counted, nothing is old
ns.Data.sources.items = "\nADVPocAACQ\nADVSvx\n"
local cloth = Drops.of({ code = code(2589) })
equal(table.concat(cloth.ways, " "), "object inside"); equal(#cloth.codes, 3); equal(cloth.open, nil); equal(cloth.older, nil)
near(Drops.at(cloth, 2).chance, .93 * 94 / 312)
equal(Drops.of({ code = code(2592) }).older, true)
ns.Data.sources.items = "\nABDSrqxAABOAAAG\n"
candle = Drops.of({ code = code(772) })
equal(candle.open, nil); equal(candle.older, true); equal(table.concat(candle.ways, " "), "reward questItem")
ns.Data.sources.items = "\nABDSqxAABOAACQ\n"
candle = Drops.of({ code = code(772) })
equal(#candle.codes, 3); equal(candle.older, true)
ns.Data.sources.items = "\n"
equal(#Drops.of({ code = code(772) }).codes, 2)

local Places = ns.Places
equal(Places.name(pillager), "Westfall")
equal(Places.name(miner), "Elwynn Forest")
equal(Places.name({ map = 1433 }), nil) -- the game has no name for it
equal(Places.name({ map = 5, area = 12 }), "Elwynn Forest") -- a map the game does not know
equal(Places.name({ area = 7 }), nil)
equal(Places.name({ map = 1436, area = 1581 }), "The Deadmines") -- a dungeon goes before the land around it
equal(Places.name({ map = 1436, area = 718 }), "Westfall") -- the game has no name for this dungeon
equal(Places.name({}), nil)
equal(Places.inDungeon({ map = 213 }), true)
equal(Places.inDungeon({ map = 1413, area = 718 }), true) -- shown on the map of the land outside
equal(Places.inDungeon(pillager), false)
equal(Places.inDungeon({}), false)

out("ok")
