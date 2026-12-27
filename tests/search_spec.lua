-- What typed text finds, and in which order.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local en, fr = support.loaded(), support.loaded({ locale = "frFR" })

local function names(ns, typed)
    local results, found = ns.Search.find(typed), {}
    for place, result in ipairs(results) do found[place] = result.name .. (result.other and " <" .. result.other .. ">" or "") end
    equal(results.total, #found)
    return table.concat(found, "; ")
end

-- Starts with the text before contains it; in each, dropped items first, then by name.
equal(names(en, "linen"), "Linen Cloth; Bolt of Linen Cloth; Heavy Linen Bandage")
equal(names(en, "cloth"), "Linen Cloth; Wool Cloth; Bolt of Linen Cloth; Silk Cloth")
equal(names(en, "bolt of linen cloth"), "Bolt of Linen Cloth")
-- Any order, any case, spaces and accents do not matter.
for _, typed in ipairs({ "cloth linen bolt", "  BOLT   cloth ", "Bólt clôth", "cloth bolt cloth cloth" }) do equal(names(en, typed), "Bolt of Linen Cloth") end
-- The other language is shown only when it is the one that matches.
equal(names(en, "etoffe"), "Linen Cloth <Étoffe de lin>; Wool Cloth <Etoffe de laine>; Silk Cloth <Étoffe de soie>; "
    .. "Bolt of Linen Cloth <Rouleau d’étoffe de lin>")
equal(names(fr, "ETOFFE"), "Etoffe de laine; Étoffe de lin; Étoffe de soie; Rouleau d’étoffe de lin")
equal(names(en, "étoffe de soie"), "Silk Cloth <Étoffe de soie>")
equal(names(fr, "étoffe de soie"), "Étoffe de soie")
equal(names(fr, "silk"), "Étoffe de soie <Silk Cloth>")
equal(names(fr, "œuf"), "Œuf de raptor")
equal(names(en, "oeuf"), "Raptor Egg <Œuf de raptor>")
equal(names(en, "d'etoffe"), "Bolt of Linen Cloth <Rouleau d’étoffe de lin>")
equal(names(fr, "orb"), "Orb of Noh'Orahil") -- no French name
-- Sorted by the name that is shown.
equal(names(fr, "oo"), "Etoffe de laine <Wool Cloth>; Old Test Boot; "
    .. "Patron\194\160: Bottes en cuir fin <Pattern: Fine Leather Boots>; The 'Good' Book")
-- All words in one language, not one in each.
equal(names(en, "cloth soie"), "")
equal(names(en, "linen etoffe"), "")
-- An equal name comes first, even without a recorded drop.
equal(names(en, "silk cloth"), "Silk Cloth")
equal(names(en, "Rouleau"), "Bolt of Linen Cloth <Rouleau d’étoffe de lin>")

-- Signs of the file and of the game are not searched, and patterns mean nothing.
for _, typed in ipairs({ "||", "%a%a", "..", "AAAS", "[a-z]", "li.en", "\n\n" }) do
    local results = en.Search.find(typed)
    assert(not results or results.total == 0, typed)
end
equal(names(en, "lin|en"), names(en, "lin en"))
for _, typed in ipairs({ "", " ", "a", " a ", "é", "|", "a|" }) do equal(en.Search.find(typed), nil) end
-- Short words are fine once two letters are typed. The Old Test Boot has a recorded drop.
equal(names(en, "l b"), "Old Test Boot; Bolt of Linen Cloth; Heavy Linen Bandage; Orb of Noh'Orahil; Pattern: Fine Leather Boots; "
    .. "Thunderfury, Blessed Blade of the Windseeker")

-- An item link finds that item, also when only the link knows its name.
local function link(id, name) return ("|cffffffff|Hitem:%d::::::::20:::::|h[%s]|h|r"):format(id, name) end
equal(names(fr, link(2589, "Linen Cloth")), "Étoffe de lin")
equal(names(en, " " .. link(250100, "Brand New [Thing]") .. " "), "Brand New [Thing]")
equal(en.Search.find(link(250100, "x"))[1].code, en.Lines.code(250100))
assert(en.Search.find(link(2589, "Linen Cloth")).link and not en.Search.find("wool").link)
-- A name beside a link counts, not the link. A link that is no item finds nothing.
for _, typed in ipairs({ "wool" .. link(2589, "Linen Cloth"), link(2589, "Linen Cloth") .. "wool", "|Hitem:2589|h[x]|h wool",
    "|cffffffffwool|Hitem:2589|h[x]|h|r", "|cnIQ1:wool|Hitem:2589|h[x]|h|r" }) do
    equal(names(en, typed), "Wool Cloth")
end
equal(en.Search.find("|cnIQ1:|Hitem:2589|h[x]|h|r")[1].code, en.Lines.code(2589))
equal(en.Search.find("|Hspell:133|h[Fireball]|h").total, 0)

-- More than 200 results: the total is right and the best 200 are kept.
local lines, drops = { "\n" }, { "\n" }
for id = 1, 700 do
    local folded = id == 650 and "red" or id > 600 and "red thing " .. id or "thing red " .. id
    lines[#lines + 1] = en.Lines.code(id) .. folded .. "|||\n"
    if id % 2 == 0 then drops[#drops + 1] = en.Lines.code(id) .. "AAAB1\n" end
end
local many = support.loaded({ data = function()
    MurlootNames = { format = 2, items = table.concat(lines), mobs = "\n" }
    MurlootSources = { format = 2, items = "\n" }
    MurlootDrops = { format = 2, items = table.concat(drops), mobs = "\nAAAB1\n" }
end })
local results = many.Search.find("red")
equal(results.total, 700)
equal(#results, 200)
equal(results[1].name, "Red") -- equal
equal(results[2].name, "Red Thing 602") -- starts with it, dropped
equal(results[50].name, "Red Thing 700")
equal(results[51].name, "Red Thing 601") -- starts with it, not dropped
equal(results[101].name, "Thing Red 10") -- contains it, dropped, by name

-- Items with the same name keep the order of their ids.
local twins = support.loaded({ data = function()
    MurlootNames = { format = 2, items = "\nAAACtwin|||\nAAAFtwin|||\nAAAGtome (x)|||\nAAAHtome|||\nAAAXpelt of hare|||\nAAAYpelt of pelt|||\nAAAZtwin|||\n",
        mobs = "\n" }
    MurlootSources = { format = 2, items = "\n" }
    MurlootDrops = { format = 2, items = "\n", mobs = "\n" }
end })
equal(names(twins, "pelt of pelt"), "Pelt of Pelt; Pelt of Hare") -- a word typed twice still counts for "equal"
equal(twins.Search.find("tom")[1].code, "AAAH") -- the shorter name first, whatever sign follows in the longer one
twins = twins.Search.find("twin")
equal(twins[1].code .. twins[2].code .. twins[3].code, "AAACAAAFAAAZ")

out("ok")
