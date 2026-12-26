-- Numbers and typed text.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local SPACE = "\194\160" -- never breaks the line

local en, fr = support.login().ns.Format, support.login({ locale = "frFR" }).ns.Format
for value, text in pairs({ [0] = "0", [999] = "999", [1000] = "1,000", [48211] = "48,211", [1234567] = "1,234,567", [12.5] = "13" }) do
    equal(en.number(value), text)
    equal(fr.number(value), (text:gsub(",", SPACE)))
end

equal(en.percent(.301071), "30.1%")
equal(fr.percent(.301071), "30,1" .. SPACE .. "%")
equal(en.percent(1), "100%")
equal(en.percent(.9996), "100%")
equal(en.percent(.9994), "99.9%")
equal(en.percent(.001), "0.1%")
equal(en.percent(.0009), "<0.1%")
equal(fr.percent(.0009), "<0,1" .. SPACE .. "%")

equal(en.oneIn(1 / 2045), "2,000")
equal(en.oneIn(1 / 2050), "2,100")
equal(en.oneIn(1 / 99.6), "100")
equal(en.oneIn(1 / 64), "64")
equal(en.oneIn(1 / 123456), "120,000")

equal(en.levels(14, 15), "14-15")
equal(en.levels(60, 60), "60")
equal(en.mobLevels(6, 15), "Mobs of level 6 to 15")
equal(fr.mobLevels(6, 6), "Monstres de niveau 6")

equal(en.small(.0204), "2.0%")
equal(en.small(.00238), "0.24%")
equal(fr.small(.000489), "0,05" .. SPACE .. "%")
equal(en.small(.00001), "<0.01%")
equal(en.small(.01), "1.0%")
equal(en.small(.0001), "0.01%")

equal(en.day("2026-12-26"), "26 December 2026")
equal(fr.day("2027-01-05"), "5 janvier 2027")
equal(fr.day("2027-01-01"), "1er janvier 2027")
equal(en.day("2027-01-01"), "1 January 2027")

equal(en.count(0, "1 mob", "%s mobs"), "0 mobs")
equal(en.count(1, "1 mob", "%s mobs"), "1 mob")
equal(en.count(1200, "1 mob", "%s mobs"), "1,200 mobs")

local mob = { drops = 94, opened = 1312, chance = .0716, weak = false }
equal(en.chance(mob), "7.2%")
equal(en.tally(mob), "94 drops on 1,312 looted corpses.")
mob.weak, mob.drops, mob.opened = true, 1, 1
equal(en.chance(mob), "7.2% ?")
equal(fr.tally(mob), "Peu de données : 1 obtenu sur 1 corps fouillé. La vraie chance peut être très différente.")
mob.rough = true
equal(en.tally(mob), "Rough count: 1 drop on 1 looted corpse. Some of these players may not have been able to get it. The real chance can be very different.")
mob.chance, mob.opened = nil, 1
equal(en.tally(mob), "Chance unknown. No drop recorded on 1 looted corpse.")
mob.opened = 0
equal(fr.tally(mob), "Chance inconnue. Personne n'a encore relevé ce butin.")
equal(en.warned(false, "a"), "a")
equal(en.warned({}, nil), nil)
equal(en.warned({ older = true }, nil), "Some of this comes from older data and may be outdated.")
equal(en.warned({ older = true }, "a"), "a\nSome of this comes from older data and may be outdated.")
equal(en.worldTally({ drops = 1, kills = 2045 }), "1 drop on about 2,045 kills of mobs of these levels.")

local fold = support.login().ns.Fold.text
equal(fold("ÉTOFFE de Lin"), "etoffe de lin")
equal(fold("Œuf d’été… à\194\160Noël –"), "oeuf d'ete... a noel -")
equal(fold("n°1 «x»"), "n°1 «x»") -- signs without a plain letter stay

out("ok")
