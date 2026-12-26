-- /murloot: how to use it, why the item data is missing, and results.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local s = support.login()
equal(SLASH_MURLOOT1, "/murloot")
equal(#s.chat, 0) -- silent at login
SlashCmdList.MURLOOT("  ")
equal(s.loads, 0) -- the way to use it needs no data
equal(s.chat[1], "Murloot 1.2.3: type /murloot and an item name, in English or French.")
SlashCmdList.MURLOOT("wool")
equal(s.loads, 1)
equal(s.chat[2], "Murloot, items found: 1")
SlashCmdList.MURLOOT("wool")
equal(s.loads, 1)

-- The game's own words for the reason when it has them, its code otherwise.
for reason, shown in pairs({ DISABLED = "Disabled", MISSING = "MISSING", [false] = "nil" }) do
    s = support.login({ answer = { false, reason or nil } })
    SlashCmdList.MURLOOT("wool")
    equal(#s.chat, 1)
    assert(s.chat[1]:find("(" .. shown .. ")", 1, true), s.chat[1])
end

s = support.login({ data = function() end })
SlashCmdList.MURLOOT("wool")
equal(#s.chat, 1)
assert(s.chat[1]:find("is damaged", 1, true), s.chat[1])

out("ok")
