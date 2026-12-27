-- The rows of the items found, in both languages, the item chosen, and how rows are used again.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local SPACE = "\194\160"

local function rows(s)
    local found = {}
    for _, frame in ipairs(s.frames) do
        if frame.kind == "Button" and frame.result and frame:IsVisible() then found[#found + 1] = frame end
    end
    table.sort(found, function(a, b) return a:span(2) > b:span(2) end)
    return found
end
local function open(typed, options)
    local s = support.login(options)
    SlashCmdList.MURLOOT(typed)
    s.wait(.2)
    return s, rows(s)
end
-- The texts of a row, column after column.
local function text(row)
    local shown = {}
    for _, child in ipairs(row.children) do
        if child.kind == "FontString" and child.text ~= "" then shown[#shown + 1] = child.text end
    end
    return table.concat(shown, " | ")
end

local s, found = open("linen")
equal(text(found[1]), "Linen Cloth | New Mob | 100% ? | +2")
equal(text(found[2]), "Bolt of Linen Cloth | No recorded drop")
equal(text(found[3]), "Heavy Linen Bandage | No recorded drop")
equal(#found, 3)
for _, head in ipairs({ "3 items", "Item", "Drops best from", "Chance", "Others" }) do assert(support.find(head), head) end

-- The name of the other language stands under the name when only that one was typed. A world drop has no best mob.
s, found = open("baton")
equal(text(found[1]), "Staff of Jordan | Bâton de Jordan | World drop | Mobs of level 6 to 15 | 0.24%")
s, found = open("wool", { locale = "frFR" })
equal(text(found[1]), "Etoffe de laine | Wool Cloth | Mineur kobold | Elwynn Forest | 0,7" .. SPACE .. "% | +1")
assert(support.find("1 objet"))

-- Without a recorded drop: the mobs that may drop it, or where it comes from. A chance is never invented.
s, found = open("old key")
equal(text(found[1]), "Old Key | Kobold Miner | Elwynn Forest | ? | +2")
equal(found[1].chance.color[1], 188 / 255)
s, found = open("fine leather", { locale = "frFR" })
equal(text(found[1]), "Patron" .. SPACE .. ": Bottes en cuir fin | Pattern: Fine Leather Boots | Beaucoup de monstres | Monstres de niveau 1 à 15 | ?")
equal(found[1].best.color[1], select(1, s.ns.Theme.rgb("body"))) -- gold is for a proven world drop
equal(found[1].chance.color[1], 188 / 255)
s, found = open("raptor", { data = function()
    support.sample()
    MurlootSources.items = "\nAFLTo5-9\n"
end })
equal(text(found[1]), "Raptor Egg | Chest, plant or vein") -- many mobs too, but the chest says more
for typed, best in pairs({ heart = "Heart of Fire | Sold by a vendor", raptor = "Raptor Egg | Chest, plant or vein",
    thunderfury = "Thunderfury, Blessed Blade of the Windseeker | Quest reward", ["orb of"] = "Orb of Noh'Orahil | Quest item" }) do
    s, found = open(typed)
    equal(text(found[1]), best)
end

-- The counts behind a chance are under the mouse; the row stays lit and lets the click through.
local function tip(row)
    for _, child in ipairs(row.children) do
        if child.kind == "Frame" then
            child:enter()
            equal(row.locked, true)
            equal(child.setmouseclickenabled, false)
            local shown = GameTooltip.text
            child:leave()
            equal(row.locked, nil)
            equal(GameTooltip.text, nil)
            return shown
        end
    end
end
s, found = open("linen")
equal(tip(found[1]), "Little data: 10 drops on 10 looted corpses. The real chance can be very different.")
equal(tip(found[2]), nil)
s, found = open("wool")
equal(tip(found[1]), "3 drops on 412 looted corpses.")
s, found = open("old key")
equal(tip(found[1]), "Chance unknown. Nobody has recorded this drop yet.") -- the corpses say nothing about a quest item
s, found = open("fine leather")
local OLDER = "Some of this comes from older data and may be outdated."
equal(tip(found[1]), "No drop recorded yet, so the chance is unknown.\n" .. OLDER)
found[1]:enter() -- its name is cut
equal(GameTooltip.text, "Pattern: Fine Leather Boots\nMany mobs\nMobs of level 1 to 15\n" .. OLDER)
s, found = open("butcher", { data = function()
    support.sample()
    MurlootSources.items = "\nCHEOxAAWR\n"
end })
equal(tip(found[1]), "Chance unknown. No drop recorded on 312 looted corpses.\n" .. OLDER)
s, found = open("heart", { locale = "frFR" })
equal(tip(found[1]), "Une partie de ces informations est ancienne et n'est peut-être plus à jour.")
found[1]:enter()
equal(GameTooltip.text, "Une partie de ces informations est ancienne et n'est peut-être plus à jour.") -- anywhere on the row
s, found = open("thunderfury") -- all of it was seen on Forever
equal(tip(found[1]), nil)
s, found = open("candle") -- a quest item with counts of its own
equal(text(found[1]), "Large Candle | Kobold Miner | Elwynn Forest | 63.2% ? | +2")
equal(tip(found[1]), "Little data: 12 drops on 19 looted corpses. The real chance can be very different.")
s, found = open("candle", { data = function()
    support.sample()
    MurlootSources.items = "\nABDSqxAABOAAWR\n"
end })
equal(tip(found[1]), "Little data: 12 drops on 19 looted corpses. The real chance can be very different.") -- the mob named was counted
s, found = open("baton", { locale = "frFR" })
equal(tip(found[1]), "3 obtenus sur environ 1" .. SPACE .. "247 monstres tués de ces niveaux.")
s, found = open("old test")
equal(text(found[1]), "Old Test Boot | Stormwind, City {Guard} | 100% ?") -- a single mob: no number of others
equal(tip(found[1]), "Little data: 1 drop on 1 looted corpse. The real chance can be very different.")

-- A row used again for another item keeps nothing of the one before, not even under the mouse.
local KINDS = { "linen cloth", "baton", "old key", "fine leather", "raptor", "heart", "thunderfury", "candle", "bolt" }
local fresh = {}
for _, typed in ipairs(KINDS) do
    s, found = open(typed)
    fresh[typed] = text(found[1]) .. " / " .. tostring(tip(found[1])) .. " / " .. found[1].best.color[1] .. " / " .. found[1].chance.color[1]
end
for _, before in ipairs(KINDS) do
    for _, typed in ipairs(KINDS) do
        for _, now in ipairs({ before, typed }) do
            SlashCmdList.MURLOOT(now)
            s.wait(.2)
        end
        local row = rows(s)[1]
        equal(text(row) .. " / " .. tostring(tip(row)) .. " / " .. row.best.color[1] .. " / " .. row.chance.color[1], fresh[typed])
    end
end
s, found = open("old test")

-- A row with a cut text shows all of its texts under the mouse.
local cut = found[1]
cut:enter()
equal(GameTooltip.text, nil)
for _, label in ipairs({ "name", "other", "best", "place" }) do
    local width = cut[label].width
    cut[label].width = 5
    cut:enter()
    -- an empty text is never cut, and leaves no empty line
    equal(GameTooltip.text, cut[label].text ~= "" and "Old Test Boot\nStormwind, City {Guard}" or nil)
    cut:leave()
    equal(GameTooltip.text, nil)
    cut[label].width = width
end
s, found = open("wool", { locale = "frFR" })
found[1].place.width = 5
found[1]:enter()
equal(GameTooltip.text, "Etoffe de laine\nWool Cloth\nMineur kobold\nElwynn Forest")

-- A row used again keeps nothing of the item before: no text under the mouse, no color.
s, found = open("old test")
equal(found[1].chance.color[1], 188 / 255) -- little data
local same = found[1]
SlashCmdList.MURLOOT("wool")
s.wait(.2)
found = rows(s)
assert(found[1] == same and same.chance.color[1] == 1)
SlashCmdList.MURLOOT("silk")
s.wait(.2)
found = rows(s)
assert(found[1] == same and tip(same) == nil)

-- Nothing found, too little typed: words instead of rows, and no column names.
s = open("zzz")
assert(support.find("No item has this name.") and support.find("0 items") and not support.find("Chance"))
s = open("z")
assert(support.find("Type at least 2 letters of an item name.\nEnglish and French both work.") and not support.find("0 items"))

-- The chosen row is the only one marked, and it stays chosen while the item is found.
s, found = open("linen")
local function chosen()
    local marked = {}
    for _, row in ipairs(rows(s)) do
        assert(row.plate.shown ~= row.chosen.shown)
        if row.chosen.shown then marked[#marked + 1] = row.result.name end
    end
    return table.concat(marked, ",")
end
equal(chosen(), "")
found[2]:click()
equal(chosen(), "Bolt of Linen Cloth")
local box
for _, frame in ipairs(s.frames) do box = box or frame.kind == "EditBox" and frame end
box:SetFocus()
box:typed("linen cloth")
s.wait(.2)
equal(chosen(), "Bolt of Linen Cloth")
box:typed("silk")
s.wait(.2)
assert(support.find("Choose an item to see its sheet\nand every mob that drops it."))
box:typed("linen")
s.wait(.2)
equal(chosen(), "")

-- 1,000 items: 200 results in the rows that fit, used again when the list moves or changes.
local function many()
    support.sample()
    local lines = {}
    for id = 1, 1000 do lines[id] = support.code(id) .. ("cloth %04d|||"):format(id) end
    MurlootNames.items, MurlootDrops.items = "\n" .. table.concat(lines, "\n") .. "\n", "\n"
end
s, found = open("cloth", { data = many })
assert(support.find("First 200 items. Type more letters."))
equal(#found, 12)
equal(found[1].result.name, "Cloth 0001")
local made = #s.frames
local list = found[1].parent
for first = 1, 189, 4 do
    list:scrollTo(first)
    for place, row in ipairs(rows(s)) do equal(row.result.name, ("Cloth %04d"):format(first + place - 1)) end
end
equal(rows(s)[12].result.name, "Cloth 0200")
for _, frame in ipairs(s.frames) do box = frame.kind == "EditBox" and frame.parent.width == 470 and frame or box end
box:SetFocus()
for _, typed in ipairs({ "cloth 1", "cloth 0", "zzz", "cloth" }) do
    box:typed(typed)
    s.wait(.2)
end
equal(rows(s)[1].result.name, "Cloth 0001") -- back at the top
-- A new list after a scrolled one is drawn once, at the top: no item is asked for that never comes on screen.
s, found = open("cloth", { data = many })
found[1].parent:scrollTo(120)
local before = #s.asked
for _, frame in ipairs(s.frames) do box = frame.kind == "EditBox" and frame.parent.width == 470 and frame or box end
box:SetFocus()
box:typed("cloth 09")
s.wait(.2)
equal(#s.asked, before + 12)
made = #s.frames
assert(#s.frames <= made + 2, "rows are made for the screen only")

out("ok")
