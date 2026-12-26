-- The three switches: which mobs go, what the list says then, and what is saved.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local s, reads
-- An item of 6 mobs, best first: boss in a dungeon, elite, rare elite in a dungeon, rare, normal, unknown rank in a dungeon.
local function six()
    support.sample()
    MurlootDrops.items = "\nAAASAAAJ90OFVO50AABO20\nADVPAAAJ90AAWR80OFVO50AAEM30AABO20OFVP10\nADVSAACQ9\n"
    MurlootDrops.mobs = "\nAAAJ100\nAABO100\nAACQ100\nAAEM100\nAAWR100\nOFVO100\nOFVP100\n"
end
local function open(typed, options)
    options = options or {}
    options.data = options.data or six
    s = support.login(options)
    SlashCmdList.MURLOOT(typed)
    s.wait(.2)
    local mob = s.ns.Drops.mob
    reads = 0
    s.ns.Drops.mob = function(...)
        reads = reads + 1
        return mob(...)
    end
    for _, frame in ipairs(s.frames) do
        if frame.kind == "Button" and frame.result and frame:IsVisible() then frame:click() break end
    end
    s.wait(0)
end
local function mobs()
    local found = {}
    for _, frame in ipairs(s.frames) do
        if frame.kind == "Frame" and frame.looted and frame:IsVisible() then found[#found + 1] = frame end
    end
    table.sort(found, function(a, b) return a:span(2) > b:span(2) end)
    for place, row in ipairs(found) do found[place] = row.name.text end
    return table.concat(found, ", ")
end
local function switch(group)
    for _, frame in ipairs(s.frames) do if frame.group == group then return frame end end
end
local function note(text) return support.find(text) ~= nil end

-- Everything is shown at first, and no mob is read for the switches.
open("linen")
equal(mobs(), "Shadowforge Guard, Defias Pillager, Whole Newcomer, Defias Bandit, Kobold Miner, No Real Level")
equal(reads, 7) -- the six rows, and the best mob in the result list
for _, group in ipairs({ "elite", "rare", "dungeon" }) do assert(switch(group).mark.shown) end
equal(next(MurlootDB.hidden), nil)

-- Elite takes elite, rare elite and boss. The best one is among them, and the list says so.
local function flip(group)
    reads = 0
    switch(group):click()
end
flip("elite")
equal(mobs(), "Defias Bandit, Kobold Miner, No Real Level")
assert(note("3 hidden, the best one too") and note("Dropped by 6 mobs") and not note("surest first"))
equal(reads, 9) -- all six once, then the three rows
assert(not switch("elite").mark.shown and switch("elite").dragon.alpha == .45)
equal(MurlootDB.hidden.elite, true)
flip("rare")
equal(mobs(), "Kobold Miner, No Real Level")
equal(reads, 2) -- what each mob is stays known
assert(note("4 hidden, the best one too"))
-- A rare elite is hidden by one switch as well as by the other.
flip("elite")
equal(mobs(), "Shadowforge Guard, Defias Pillager, Kobold Miner, No Real Level")
assert(note("2 hidden"))
equal(MurlootDB.hidden.elite, nil)
flip("rare")
assert(note("surest first"))
-- Dungeons: a mob of unknown rank goes with its dungeon.
flip("dungeon")
equal(mobs(), "Defias Pillager, Defias Bandit, Kobold Miner")

-- The text under the mouse counts this item's mobs, whatever is hidden.
local tips = { elite = "Elite, rare elite and boss mobs. Mobs of unknown rank always stay.\nThis item: 3 of 6.",
    rare = "Rare mobs, elite or not. Mobs of unknown rank always stay.\nThis item: 2 of 6.",
    dungeon = "Mobs in a dungeon or a raid. Mobs of unknown zone always stay.\nThis item: 3 of 6." }
for group, text in pairs(tips) do
    switch(group):enter()
    equal(GameTooltip.text, text)
    switch(group):leave()
end

-- The choice stays for the next item and the next session, and the left list does not follow it.
local saved = MurlootDB
open("linen", { saved = saved })
equal(mobs(), "Defias Pillager, Defias Bandit, Kobold Miner")
assert(note("3 hidden, the best one too"))
assert(support.find("Shadowforge Guard"), "the best mob of the result list stays")
assert(not switch("dungeon").mark.shown and switch("elite").mark.shown)

-- When every mob is hidden the list names only the switches that matter for this item.
saved.hidden = { rare = true, dungeon = true }
open("wool", { saved = saved })
equal(mobs(), "")
assert(note("1 hidden"))
assert(note("The only mob that drops it is hidden (Rare).\nTick the box above to see it."))
switch("elite"):click()
assert(note("The only mob that drops it is hidden (Elite, Rare).\nTick the boxes above to see it."))
switch("elite"):click()
switch("rare"):click()
equal(mobs(), "Stormwind, City {Guard}")
saved.hidden = { elite = true, dungeon = true, rare = true }
open("old test", { saved = saved, locale = "frFR" })
equal(mobs(), "Mineur kobold")
assert(note("2 cachés, dont le meilleur"))
MurlootDrops = nil
open("old test", { saved = { hidden = { elite = true } }, locale = "frFR", data = function()
    six()
    MurlootDrops.items = "\nAAASAAAJ90OFVO50\n"
end })
assert(note("Les 2 monstres qui le donnent sont cachés (Élite).\nCochez la case ci-dessus pour les voir."))

-- A world drop has no best mob to miss.
open("baton", { saved = { hidden = { elite = true } }, data = support.sample })
assert(note("1 hidden"))

-- Mobs without a recorded drop have switches too, but none of them is the best.
open("butcher", { saved = { hidden = { elite = true } }, data = support.sample })
assert(note("1 hidden"))
equal(mobs(), "Corina Steele, Looted Newcomer, Defias Bandit, New Mob")
flip("elite")
equal(mobs(), "Shadowforge Guard, Corina Steele, Looted Newcomer, Defias Bandit, New Mob")

-- 718 mobs: each is read once when a switch goes off, then only the rows on screen.
local function silk()
    support.sample()
    local mobsText, line = {}, {}
    for id = 1, 718 do
        local code = support.code(20000 + id) -- none of them is in the sample
        mobsText[id] = code .. "100||||" .. (id % 2 == 0 and 213 or 1436)
        line[id] = code .. "50"
    end
    MurlootDrops.mobs = "\n" .. table.concat(mobsText, "\n") .. "\n"
    MurlootDrops.items = "\nADVP" .. line[1] .. "\nAGJQ" .. table.concat(line) .. "\n"
end
open("silk", { data = silk })
assert(note("Dropped by 718 mobs") and reads < 20)
local made = #s.frames
flip("dungeon")
assert(note("359 hidden") and reads < 718 + 20)
flip("dungeon")
assert(reads < 20)
flip("dungeon")
assert(reads < 20)
assert(#s.frames <= made + 1)
-- The next item has no drop, the one after it a single mob: the list keeps nothing of the long one, although it can change
-- its size with the sheet above it, also while it is hidden.
open("cloth", { data = silk })
local function click(name)
    for _, frame in ipairs(s.frames) do
        if frame.kind == "Button" and frame.result and frame:IsVisible() and frame.result.name == name then return frame:click() end
    end
    error("no row " .. name)
end
click("Silk Cloth")
for _, frame in ipairs(s.frames) do
    if frame.template == "WowScrollBoxList" and frame.count == 718 then frame:scrollTo(300) end
end
local long = {}
for place = 1, 12 do long[place] = { leftText = "line " .. place } end
s.sheets[2996] = { dataInstanceID = 1, lines = long }
click("Bolt of Linen Cloth")
s.wait(0)
equal(mobs(), "")
click("Linen Cloth")
s.wait(0)
equal(mobs(), "Unknown mob")
click("Silk Cloth")
click("Linen Cloth") -- without a frame between them
equal(mobs(), "Unknown mob")

out("ok")
