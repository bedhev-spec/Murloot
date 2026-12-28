-- Both languages hold the same texts with the same values, and the client's language chooses.
local out = print
local support = dofile("tests/support.lua")

local function values(text)
    local found = {}
    for value in text:gmatch("%%%a") do found[#found + 1] = value end
    return table.concat(found)
end

-- The same word in both languages.
local same = { chance = true, boss = true, rare = true, version = true }

local en, fr = support.login({ locale = "enUS" }).ns.Text, support.login({ locale = "frFR" }).ns.Text
for key, text in pairs(en) do
    assert(fr[key] and (fr[key] ~= text) ~= (same[key] or false), "no French text for " .. key)
    support.equal(values(fr[key]), values(text))
end
for key in pairs(fr) do assert(en[key], "no English text for " .. key) end
support.equal(support.login({ locale = "deDE" }).ns.Text.hint, en.hint)

out("ok")
