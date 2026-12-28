-- Where items come from, on the sample and on the whole Murloot_Data/Sources.lua.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local ns = support.loaded()
local Sources, Lines = ns.Sources, ns.Lines

-- The codes as ids, the ways, the one named before the mobs and the levels of many mobs, in one line.
local function item(id)
    local found = Sources.item(Lines.code(id))
    if not found then return nil end
    assert(found.unknown and #found.drops == 0)
    local mobs = {}
    for place, code in ipairs(found.codes) do mobs[place] = Lines.id(code) end
    return ("%s | %s | %s | %s"):format(table.concat(mobs, " "), table.concat(found.ways, " "), found.way or "-",
        found.world and found.world.low .. " to " .. found.world.high or "-")
end
equal(item(19), "40 589 643 | questItem | - | -") -- the mobs say more than "quest item"
equal(item(2406), " |  | - | 1 to 15")
equal(item(3685), " | object reward inside questItem | object | -")
equal(item(7077), "9 | vendor | vendor | -") -- the vendor always has it
equal(item(19019), " | reward | reward | -")
equal(item(40000), " | questItem | questItem | -")
equal(item(40002), "9 54 250003 116 250000 | object | - | -")
equal(item(18), " | vendor | vendor | -") -- has a recorded drop too
equal(item(2589), nil) -- has recorded drops, and only mobs besides
equal(item(4306), nil) -- nothing is known

ns.Data.sources.items = "\nAAABq20-30\nAAACo5-9\nAAADr5-9\nAAAErAAWR\n"
equal(item(1), " | questItem | - | 20 to 30")
equal(item(2), " | object | object | 5 to 9") -- many mobs: the chest says more
equal(item(3), " | reward | reward | 5 to 9")
equal(item(4), "589 | reward | reward | -") -- the quest always gives it
ns.Data.sources.items = "\nAAABfAAWR\nAAACfx\nAAADqx20-30\nAAAEx5-9\n"
equal(item(1), "589 | fished | - | -")
equal(item(2), " | fished | fished | -") -- the sign of older data is no way
equal(item(3), " | questItem | - | 20 to 30")
equal(item(4), " |  | - | 5 to 9")
for id, older in ipairs({ false, true, true, true }) do equal(Sources.item(Lines.code(id)).older or false, older) end

-- The real file: every line is understood, and every mob in it has a line in Names.lua.
local real = support.loaded({ data = function()
    dofile("Murloot_Data/Names.lua")
    dofile("Murloot_Data/Sources.lua")
    dofile("tests/sample/Drops.lua")
end })
local count, checked = 0, {}
for code, line in real.Data.sources.items:gmatch("\n(%u%u%u%u)([^\n]*)") do
    local letters, many, mobs = line:match("^([vofrcqx]*)([%d-]*)(%u*)$")
    assert(letters and #mobs % 4 == 0 and (many == "" or mobs == "" and many:match("^%d+%-%d+$")), line)
    if count % 40 == 0 then
        local found = real.Sources.item(code)
        equal(#found.ways, #(letters:gsub("x", "")))
        equal(found.older or false, letters:find("x") ~= nil)
        equal(found.corpses ~= nil, letters:find("q") ~= nil)
        equal(#found.codes, #mobs / 4)
        equal(found.world ~= nil, many ~= "")
        for _, mob in ipairs(found.codes) do
            if not checked[mob] then assert(real.Lines.get(real.Data.names.mobs, mob), mob) end
            checked[mob] = true
        end
    end
    count = count + 1
end
assert(count > 10000, count)

out("ok")
