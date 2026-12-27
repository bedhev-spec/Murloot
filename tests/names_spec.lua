-- Names in both languages, on the sample and on the whole Murloot_Data/Names.lua.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local en, fr = support.loaded(), support.loaded({ locale = "frFR" })
local function both(ns, id) return ns.Names.item(ns.Lines.get(ns.Data.names.items, ns.Lines.code(id))) end
for id, names in pairs({
    [2589] = { "Linen Cloth", "Étoffe de lin" },
    [873] = { "Staff of Jordan", "Bâton de Jordan" }, -- "of" stays small
    [2592] = { "Wool Cloth", "Etoffe de laine" }, -- both follow the usual capitals
    [2406] = { "Pattern: Fine Leather Boots", "Patron\194\160: Bottes en cuir fin" },
    [19019] = { "Thunderfury, Blessed Blade of the Windseeker", "Lame-tonnerre, épée bénie du Cherchevent" },
}) do
    local name, other = both(en, id)
    equal(name, names[1]); equal(other, names[2])
    name, other = both(fr, id)
    equal(name, names[2]); equal(other, names[1])
end
equal((both(en, 40002)), "The Butcher") -- a small word is big at the start
for _, ns in ipairs({ en, fr }) do -- no French name: the English one, and nothing beside it
    local name, other = both(ns, 40000)
    equal(name, "Orb of Noh'Orahil"); equal(other, nil)
end

local function mob(ns, id) return ns.Names.mob(ns.Lines.code(id)) end
local name, low, high, area, rank = mob(en, 589)
equal(name, "Defias Pillager"); equal(low, 14); equal(high, 15); equal(area, 40); equal(rank, "elite")
equal((mob(fr, 589)), "Pilleur défias")
equal((mob(fr, 116)), "Defias Bandit") -- the same name in both languages
equal(mob(en, 250001), nil)
name, low, high, area, rank = mob(en, 250000) -- all but the name is known
equal(name, nil); equal(area, 16871); equal(rank, nil)
name, low, high, area, rank = mob(fr, 250003) -- nothing known but the name
equal(name, "Looted Newcomer"); equal(low, nil); equal(high, nil); equal(area, nil); equal(rank, nil)
for id, expected in pairs({ [40] = "normal", [250004] = "rareElite", [9] = "boss", [116] = "rare" }) do
    equal((select(5, mob(en, id))), expected)
end

-- The real file: the game folds every name like tools/names.py did, and gives back every exception.
local real = support.loaded({ data = function()
    dofile("Murloot_Data/Names.lua")
    dofile("tests/sample/Sources.lua")
    dofile("tests/sample/Drops.lua")
end })
local count = 0
for line in real.Data.names.items:gmatch("\n%u%u%u%u([^\n]*)") do
    local folded, foldedFr, exact, exactFr = line:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
    local shown, other = real.Names.item(line)
    equal(real.Fold.text(shown), folded)
    equal(real.Fold.text(other or ""), foldedFr)
    if exact ~= "" then equal(shown, exact) end
    if exactFr ~= "" then equal(other, exactFr) end
    count = count + 1
end
assert(count > 20000, count)

out("ok")
