-- Results in chat, line by line, in both languages.
local out = print
local support = dofile("tests/support.lua")

local function chat(locale, typed, expected, data)
    local ns, session = support.loaded({ locale = locale, data = data })
    ns.ChatList.show(typed)
    support.equal(table.concat(session.chat, "\n"), table.concat(expected, "\n"))
end
local SPACE = "\194\160"

chat("enUS", "linen", {
    "Murloot, items found: 3",
    "Linen Cloth: New Mob, 100% ? (10 of 10 corpses), other mobs: 2",
    "Bolt of Linen Cloth: No recorded drop",
    "Heavy Linen Bandage: No recorded drop",
})
-- One item only: its mobs too.
chat("enUS", "linen cloth", { "Murloot, items found: 2", "Linen Cloth: New Mob, 100% ? (10 of 10 corpses), other mobs: 2",
    "Bolt of Linen Cloth: No recorded drop" })
chat("frFR", "|Hitem:2589::|h[Linen Cloth]|h", {
    "Murloot, objets trouvés : 1",
    "Étoffe de lin : New Mob, 100" .. SPACE .. "% ? (10 sur 10 corps), autres monstres : 2",
    "  New Mob, 100" .. SPACE .. "% ? (10 sur 10 corps)",
    "  Pilleur défias, 28,0" .. SPACE .. "% (94 sur 312 corps), niveau 14-15, Westfall",
    "  Mineur kobold, 9,7" .. SPACE .. "% (40 sur 412 corps), niveau 6-7, Elwynn Forest",
})
chat("enUS", "baton", {
    "Murloot, items found: 1",
    "Staff of Jordan (Bâton de Jordan): World drop, mobs of level 6-15, about 1 in 420 kills",
    "  Defias Pillager, 0.3% ? (1 of 312 corpses), level 14-15, Westfall",
    "  Kobold Miner, 0.2% ? (1 of 412 corpses), level 6-7, Elwynn Forest",
    "  Defias Bandit, 0.2% ? (1 of 500 corpses), level 8-9",
    "  Unknown mob, 33.3% ? (1 of 3 corpses)",
})
chat("frFR", "jordan", {
    "Murloot, objets trouvés : 1",
    "Bâton de Jordan : Butin mondial, monstres de niveau 6-15, environ 1 fois sur 420 monstres tués",
    "  Pilleur défias, 0,3" .. SPACE .. "% ? (1 sur 312 corps), niveau 14-15, Westfall",
    "  Mineur kobold, 0,2" .. SPACE .. "% ? (1 sur 412 corps), niveau 6-7, Elwynn Forest",
    "  Defias Bandit, 0,2" .. SPACE .. "% ? (1 sur 500 corps), niveau 8-9",
    "  Monstre inconnu, 33,3" .. SPACE .. "% ? (1 sur 3 corps)",
})
chat("enUS", "|Hitem:250100::|h[New Thing]|h", { -- only one mob, and nobody knows its name
    "Murloot, items found: 1", "New Thing: Unknown mob, 100% ? (3 of 3 corpses)", "  Unknown mob, 100% ? (3 of 3 corpses)" })
chat("enUS", "silk", { "Murloot, items found: 1", "Silk Cloth: No recorded drop" })
chat("enUS", "a", { "Murloot: type at least 2 letters." })
chat("frFR", "xyz", { "Murloot : aucun objet ne porte ce nom." })

-- Ten items at most, and five mobs.
local code = support.login().ns.Lines.code
local function many()
    local items, mobs, list = { "\n" }, { "\n" }, ""
    for id = 1, 1200 do items[id + 1] = code(id) .. "thing " .. id .. "|||\n" end
    for id = 1, 7 do
        mobs[id + 1] = code(id) .. "100\n"
        list = list .. code(id) .. 10 - id
    end
    MurlootNames = { format = 1, items = table.concat(items), mobs = "\n" }
    MurlootDrops = { format = 1, items = "\n" .. code(1) .. list .. "\n", mobs = table.concat(mobs) }
end
local ns, session = support.loaded({ data = many })
ns.ChatList.show("thing")
support.equal(#session.chat, 11)
support.equal(session.chat[1], "Murloot, items found: 1,200. The first 10:")
support.equal(session.chat[2], "Thing 1: Unknown mob, 9.0% (9 of 100 corpses), other mobs: 6")
support.equal(session.chat[11], "Thing 1006: No recorded drop") -- by name, so 1000 comes before 2
ns.ChatList.show("|Hitem:1::|h[Thing 1]|h")
support.equal(#session.chat, 11 + 2 + 5)

out("ok")
