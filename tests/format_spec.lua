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

local fold = support.login().ns.Fold.text
equal(fold("ÉTOFFE de Lin"), "etoffe de lin")
equal(fold("Œuf d’été… à\194\160Noël –"), "oeuf d'ete... a noel -")
equal(fold("n°1 «x»"), "n°1 «x»") -- signs without a plain letter stay

out("ok")
