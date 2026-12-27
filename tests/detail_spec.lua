-- The right side: the sheet, the link, the world drop box and the mobs, each under the one before.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local SPACE = "\194\160"

local s
-- Opens the window and clicks an item: the first one, or the one with this name. sheet(id): what the game says of an item.
local function open(typed, options, name)
    s = support.login(options)
    if options and options.sheet then rawset(C_TooltipInfo, "GetItemByID", options.sheet) end
    SlashCmdList.MURLOOT(typed)
    s.wait(.2)
    for _, frame in ipairs(s.frames) do
        if frame.kind == "Button" and frame.result and frame:IsVisible() and (not name or frame.result.name == name) then
            frame:click()
            break
        end
    end
    s.wait(0)
end
local function side() return (support.find(s.ns.Text.link) or support.find(s.ns.Text.copy)).parent.parent end
local function mobs()
    local found = {}
    for _, frame in ipairs(s.frames) do
        if frame.kind == "Frame" and frame.looted and frame:IsVisible() then found[#found + 1] = frame end
    end
    table.sort(found, function(a, b) return a:span(2) > b:span(2) end)
    return found
end
local function bars()
    local count = 0
    for _, frame in ipairs(s.frames) do
        if frame.kind == "EventFrame" and frame:IsVisible() then count = count + 1 end
    end
    return count
end
local function mob(row)
    local metal = row.gold.shown and "gold" or row.silver.shown and "silver" or "-"
    return table.concat({ metal, row.name.text, row.detail.text, row.chance.text, row.looted.text }, " | ")
end

-- Sheet: every line in the game's colors, left and right, and the price as the game writes it.
open("linen", { sheet = function()
    return { dataInstanceID = 1, lines = {
        { leftText = "Linen Cloth", leftColor = support.green }, { leftText = "Item Level 5" }, { leftText = "" }, {},
        { leftText = "Cloth", leftColor = support.white, rightText = "Trade Goods", rightColor = support.green }, { price = 13 },
    } }
end })
local sheet = support.find("Item Level 5").parent.parent
equal(table.concat(support.texts(sheet), " | "), "Linen Cloth | Item Level 5 | Cloth | Trade Goods | Sell Price: 13c")
local _, line = support.find("Item Level 5")
equal(line.color[2], .82)
_, line = support.find("Trade Goods")
equal(line.color[1], 0)
assert(select(2, line:span(1)) <= select(2, sheet:span(1)) - 11 + .01)
local _, left = support.find("Cloth")
assert(select(2, left:span(1)) <= line:span(1), "the left text runs under the right one")
local scroll = line.parent.parent
equal(scroll.child.height, 17 + 4 * 14 - 14 + 3 * 5) -- four lines, and nothing for the empty ones
equal(scroll:GetHeight(), scroll.child.height + 5) -- room for rounding
equal(scroll.enablemousewheel, true)
s.event("TOOLTIP_DATA_UPDATE", 1)
s.wait(0)
equal(scroll.child.height, 17 + 4 * 14 - 14 + 3 * 5) -- also when it is read again

-- The mobs, best first: dragon, name, what is known of it, chance and corpses.
assert(support.find("Dropped by 3 mobs") and support.find("surest first"))
equal(mob(mobs()[1]), "- | New Mob | Rank unknown | 100% ? | 10")
equal(mob(mobs()[2]), "gold | Defias Pillager | Level 14-15 · Westfall | 28.0% | 312")
equal(mob(mobs()[3]), "- | Kobold Miner | Level 6-7 · Elwynn Forest | 9.7% | 412")
equal(#mobs(), 3)
equal(mobs()[1].chance.color[1], 188 / 255) -- little data
equal(mobs()[2].chance.color[1], 1)

-- The counts are under the mouse, and so is a name too long for its row.
local second = mobs()[2]
for _, child in ipairs(second.children) do
    if child.kind == "Frame" then
        child:enter()
        equal(GameTooltip.text, "94 drops on 312 looted corpses.")
        equal(GameTooltip.side, "ANCHOR_RIGHT")
        child:leave()
    end
end
second:enter()
equal(GameTooltip.text, nil) -- nothing is cut
second:leave()
second.name.width = 20
second:enter()
equal(GameTooltip.text, "Defias Pillager\nLevel 14-15 · Westfall")
MurlootWindow:Hide() -- closed under the mouse
equal(GameTooltip.text, nil)

-- A sheet the game does not have shows the name we know.
open("wool")
equal(#support.texts(support.find("Wool Cloth", side()).parent.parent), 1)
assert(support.find("Dropped by 2 mobs"))
equal(mob(mobs()[2]), "silver | Stormwind, City {Guard} | Rare elite · Level 55 | 100% ? | 1")

open("wool", { sheet = function() return { dataInstanceID = 1, lines = {} } end })
equal(#support.texts(support.find("Wool Cloth", side()).parent.parent), 1)

-- One mob; none; a world drop.
open("old test")
assert(support.find("Dropped by 1 mob") and not support.find("surest first"))
equal(table.concat(support.texts(support.find("Where it comes from", side())), " | "), "Where it comes from | Sold by a vendor")
open("bolt")
assert(support.find("No recorded drop", side()) and support.find(s.ns.Text.noDropHelp) and not support.find("Looted"))
equal(#mobs(), 0)
open("baton", { locale = "frFR" })
assert(support.find("Relevé sur 4 monstres") and not support.find("le plus sûr d'abord"))
assert(support.find("Butin mondial", side()) and support.find("· Monstres de niveau 6 à 15"))
assert(support.find("Environ 1 fois sur 420 monstres tués. Beaucoup de monstres différents le donnent. Aucun n'est nettement meilleur que les autres."))
equal(mob(mobs()[1]), "gold | Pilleur défias | Niveau 14-15 · Westfall | 0,3" .. SPACE .. "% ? | 312")
equal(mob(mobs()[3]), "silver | Defias Bandit | Rare · Niveau 8-9 | 0,2" .. SPACE .. "% ? | 500")

-- Without a recorded drop: the mobs that may drop it, with their looted corpses and no chance.
open("old key")
assert(support.find("Chance unknown", side()) and support.find("3 mobs may drop it") and not support.find("surest first"))
equal(table.concat(support.texts(support.find("Chance unknown", side())), " | "),
    "Chance unknown | No drop recorded yet, so the chance is unknown.\nQuest item")
equal(mob(mobs()[1]), "- | Kobold Miner | Level 6-7 · Elwynn Forest | ? | ") -- its corpses say nothing about a quest item
equal(mob(mobs()[2]), "gold | Defias Pillager | Level 14-15 · Westfall | ? | ")
equal(mob(mobs()[3]), "gold | Sneed | Level 20 · The Deadmines | ? | ")
open("heart", { locale = "frFR" })
assert(support.find("1 monstre peut le donner") and support.find("Aucun butin relevé pour l'instant : la chance est inconnue.\nVendu par un marchand"))
equal(mob(mobs()[1]), "gold | Shadowforge Guard | Boss · Niveau 50-51 | ? | 0")
-- Too many of them: their levels only, and no list.
open("fine leather")
assert(support.find("Chance unknown", side()) and support.find("· Mobs of level 1 to 15"))
assert(support.find("No drop recorded yet, so the chance is unknown."))
assert(not support.find("No recorded drop", side()) and not support.find("Where it comes from") and not support.find("Looted"))
-- No mob: the other ways.
open("raptor egg")
assert(support.find("Where it comes from") and support.find("Chest, plant or vein · Quest reward · From another item · Quest item"))
assert(not support.find("Chance unknown") and not support.find("Looted"))
local without = bars()
open("linen")
equal(bars(), without + 1) -- an empty list has no bar

-- A quest item with counts: those of its own corpses, then the mobs nobody has counted yet.
open("candle")
assert(support.find("3 mobs may drop it") and not support.find("Chance unknown", side()))
equal(table.concat(support.texts(support.find("Quest item", side())), " | "), "Quest item | It drops only while you are on its quest.")
equal(mob(mobs()[1]), "- | Kobold Miner | Level 6-7 · Elwynn Forest | 63.2% ? | 19")
equal(mob(mobs()[2]), "- | Kobold Vermin | Level 1-2 · Elwynn Forest | 66.7% ? | 3")
equal(mob(mobs()[3]), "gold | Defias Pillager | Level 14-15 · Westfall | ? | ")

-- With counts too, the box tells the other ways. That alone it is a quest item needs none.
local function counted(drops, sources)
    open("candle", { data = function()
        support.sample()
        MurlootDrops.items, MurlootSources.items = "\nABDS" .. drops .. "\n", "\nABDS" .. sources .. "\n"
    end })
    local title = support.find("Quest item", side()) or support.find("Where it comes from", side())
    return title and table.concat(support.texts(title), " | ") or ""
end
equal(counted("qAABO12/19", "rqAABO"), "Quest item | It drops only while you are on its quest.\nQuest reward")
equal(counted("AABO12/19", "vcqAABO"), "Where it comes from | Sold by a vendor · From another item · Quest item")
assert(support.find("Dropped by 1 mob") and #mobs() == 1)
equal(counted("AABO12/19", "qAABO"), "")
equal(counted("AABO12/19", "AABOAACQ"), "")
assert(support.find("2 mobs may drop it") and #mobs() == 2)

-- What comes from older data says so under the mouse: in the box, on the mobs without a chance and on the ways. Nothing else does.
local OLDER = "Some of this comes from older data and may be outdated."
local function tips()
    local found = 0
    for _, frame in ipairs(s.frames) do
        if frame:IsVisible() and frame.setmousemotionenabled and not frame.result and not frame.group and not (frame.parent and frame.parent.result) then
            GameTooltip.text = nil
            frame:enter()
            if GameTooltip.text and GameTooltip.text:find(OLDER, 1, true) then found = found + 1 end
            frame:leave()
        end
    end
    return found
end
for typed, count in pairs({ linen = 0, ["old key"] = 0, candle = 0, heart = 3, ["fine leather"] = 1, raptor = 1, ["orb of"] = 0 }) do
    open(typed)
    equal(typed .. " " .. tips(), typed .. " " .. count)
end

local function mixed()
    support.sample()
    MurlootSources.items = "\nABDSqxAABOAAAGAAWR\nADOOoqx1-15\n"
end
open("candle", { data = mixed })
equal(tips(), 3) -- the box and the mob without a chance, not the two that were counted
open("fine leather", { data = mixed })
local ways = 0
for _, shown in ipairs(support.texts(side())) do ways = ways + select(2, shown:gsub("Chest, plant or vein", "")) end
equal(ways, 1) -- the box tells them, and nothing below it

-- The link is shown selected and cannot be changed; news from the game leaves it open, another item closes it.
open("linen", nil, "Linen Cloth")
local link = support.find("Wowhead link")
link:enter()
link:leave()
link:click()
local address
for _, frame in ipairs(s.frames) do address = frame.kind == "EditBox" and frame or address end
assert(address:IsVisible() and address.focused and address.highlighted and not link:IsVisible() and support.find("Ctrl+C to copy"))
equal(address:GetText(), "https://www.wowhead.com/forever/item=2589")
for _, locale in ipairs({ "enUS", "frFR" }) do
    open("linen", { locale = locale })
    support.find(s.ns.Text.link):click()
    local _, hint = support.find(s.ns.Text.copy)
    assert(select(2, hint:span(1)) <= side():span(1) + 73 + 345 + .01, "the hint is wider than the sheet")
end
open("linen", nil, "Linen Cloth")
link = support.find("Wowhead link")
link:click()
for _, frame in ipairs(s.frames) do address = frame.kind == "EditBox" and frame or address end
address:typed("x")
equal(address:GetText(), "https://www.wowhead.com/forever/item=2589")
assert(address.highlighted)
s.answer(2589, 1)
s.wait(0)
assert(address.focused and address:IsVisible())
-- A click elsewhere gives the keys back, a click in the address selects it again.
s.press(nil)
assert(not address.focused and not address.highlighted and address:IsVisible())
address:SetFocus()
assert(address.highlighted)
for _, frame in ipairs(s.frames) do
    if frame.kind == "Button" and frame.result and frame.result.name == "Heavy Linen Bandage" then frame:click() end
end
assert(not address:IsVisible() and not address.focused and link:IsVisible())
link:click()
equal(address:GetText(), "https://www.wowhead.com/forever/item=2581")
address:press("Escape")
assert(not MurlootWindow:IsShown())

-- Each kind of item after another: nothing of the one before stays. One data set holds all three.
local function three()
    support.sample()
    MurlootNames.items = "\nABHPcloth staff|||\nADVPcloth linen|||\nADVScloth none|||\n"
    MurlootDrops.items = "\nABHP6-15/3/1247;AAWR1AABO1AAEM1\nADVPAAWR94AABO40\n"
end
open("cloth", { data = three }, "Cloth Staff")
local function choose(name)
    for _, frame in ipairs(s.frames) do
        if frame.kind == "Button" and frame.result and frame:IsVisible() and frame.result.name == name then return frame:click() end
    end
end
local function state()
    local help = support.find(s.ns.Text.noDropHelp) ~= nil
    return table.concat({ support.find("World drop", side()) and "world" or "-", support.find("Looted") and "columns" or "-", #mobs(),
        help and "help" or "-" }, " ")
end
equal(state(), "world columns 3 -")
choose("Cloth None")
equal(state(), "- - 0 help")
local _, help = support.find(s.ns.Text.noDropHelp)
local _, helpTop = help:span(2)
local _, headTop = support.find("No recorded drop", side()):span(2)
equal(headTop - helpTop, 58) -- close under the title: there are no columns between
choose("Cloth Linen")
equal(state(), "- columns 2 -")
for _, child in ipairs(mobs()[1].children) do -- the row of another item before
    if child.kind == "Frame" then
        child:enter()
        equal(GameTooltip.text, "94 drops on 312 looted corpses.")
        child:leave()
    end
end
for _, frame in ipairs(s.frames) do
    if frame.group == "elite" then
        frame:enter()
        assert(GameTooltip.text:find("This item: 1 of 2.", 1, true), GameTooltip.text)
        frame:leave()
    end
end
choose("Cloth Staff")
equal(state(), "world columns 3 -")

-- Every kind of item after every other one looks and answers the mouse as when it is opened first.
local function all()
    support.sample()
    local kinds = { linen = "ADVPAAWR94AABO40", staff = "ABHP6-15/3/1247;AAWR1AABO1", candle = "ABDSqAABO12/19AAAG2/3",
        boot = "AAAS6-15/3/1247;AAWR1AABO1", wool = "ADVSAABO3AACQ1" }
    MurlootDrops.items = ("\n%s\n%s\n%s\n%s\n%s\n"):format(kinds.boot, kinds.candle, kinds.staff, kinds.linen, kinds.wool)
    MurlootSources.items = "\nAAASoc\nAAATqxAABOAAWR\nABDSqxAABOAAWR\nADOOoqx1-15\nADVSoc\nAFLTorc\nAKMFvAAAJ\nCHEMx20-30\nCHENvx\n"
end
local KINDS = { "Linen Cloth", "Staff of Jordan", "Large Candle", "Old Key", "Pattern: Fine Leather Boots", "Raptor Egg", "Heart of Fire",
    "Orb of Noh'Orahil", "The 'Good' Book", "Silk Cloth", "Old Test Boot", "Wool Cloth" }
local function look()
    local seen = support.texts(side())
    for _, frame in ipairs(s.frames) do
        if frame:IsVisible() and frame.setmousemotionenabled and not frame.result and not frame.group and not (frame.parent and frame.parent.result) then
            GameTooltip.text = nil
            frame:enter()
            if GameTooltip.text then seen[#seen + 1] = "tip: " .. GameTooltip.text end
            frame:leave()
        end
    end
    table.sort(seen)
    return table.concat(seen, "\n") .. "\nscroll bars: " .. bars()
end
local fresh = {}
for _, name in ipairs(KINDS) do
    open(name, { data = all }, name)
    fresh[name] = look()
end
assert(fresh["Old Test Boot"]:find("Many different mobs drop it. None is clearly better than the others.\nChest, plant or vein · From another item", 1, true))
for _, name in ipairs(KINDS) do
    for _, other in ipairs(KINDS) do assert(name == other or fresh[name] ~= fresh[other], name) end
end
open(KINDS[1], { data = all }, KINDS[1])
local function turn(name)
    SlashCmdList.MURLOOT(name)
    s.wait(.2)
    choose(name)
    s.wait(0)
    equal(look(), fresh[name])
end
for _, before in ipairs(KINDS) do
    for _, name in ipairs(KINDS) do
        turn(before)
        turn(name)
    end
end

-- However long the sheet, nothing overlaps, the sheet scrolls and three mobs stay in view.
for _, typed in ipairs({ "linen cloth", "baton" }) do
    for _, count in ipairs({ 1, 8, 60 }) do
        open(typed, { sheet = function()
            local lines = {}
            for place = 1, count do lines[place] = { leftText = "line " .. place } end
            lines[1].leftText = "a name that needs more than one line of the sheet"
            return { dataInstanceID = 1, lines = lines }
        end })
        local scroll = support.find("a name that needs more than one line of the sheet").parent
        sheet = scroll.parent
        local sheetBottom, sheetTop = sheet:span(2)
        equal(sheetTop - sheetBottom < scroll.child.height, count == 60)
        equal(scroll:GetVerticalScrollRange() > .01, count == 60)
        local linkBottom, linkTop = support.find("Wowhead link").parent:span(2)
        assert(linkTop <= sheetBottom)
        local above = linkBottom
        if typed == "baton" then
            local boxBottom, boxTop = support.find("World drop", side()):span(2)
            assert(boxTop <= linkBottom)
            above = boxBottom
        end
        local bottom, top = (support.find("Dropped by 3 mobs") or support.find("Recorded on 4 mobs")):span(2)
        assert(top <= above and top - bottom >= s.ns.MobList.LEAST - .01, "the list has no room")
        assert(bottom >= side():span(2) + 6 - .01)
        assert(#mobs() >= 3)
        equal(scroll.offset, 0)
    end
end
-- A short sheet after a long one has nothing to scroll, and a long one after it is whole again.
local count = 60
open("linen cloth", { sheet = function()
    local lines = {}
    for place = 1, count do lines[place] = { leftText = "left " .. place, rightText = "right " .. place } end
    return { dataInstanceID = 1, lines = lines }
end })
local _, first = support.find("left 1")
for _, wanted in ipairs({ 3, 60, 1, 8 }) do
    count = wanted
    s.event("TOOLTIP_DATA_UPDATE", 1)
    s.wait(0)
    equal(first.parent.parent:GetVerticalScrollRange() > .01, count == 60)
    equal(#support.texts(first.parent.parent.parent), 2 * count)
    for _, side in ipairs({ "left ", "right " }) do
        local _, last = support.find(side .. count)
        equal(#last.parent.children >= 120 and (last:span(2)) >= last.parent:span(2), true)
    end
end

-- The sheet keeps its place when the game has news.
for _, frame in ipairs(s.frames) do scroll = frame.kind == "ScrollFrame" and frame or scroll end
scroll.offset = 100
s.event("TOOLTIP_DATA_UPDATE", 1)
s.wait(0)
equal(scroll.offset, 100)
-- Another item starts at the top.
SlashCmdList.MURLOOT("linen")
s.wait(.2)
for _, frame in ipairs(s.frames) do
    if frame.kind == "Button" and frame.result and frame:IsVisible() then frame:click() break end
end
equal(scroll.offset, 0)

out("ok")
