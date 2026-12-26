-- /murloot says whether the item data is there, and why not.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local s = support.login()
equal(SLASH_MURLOOT1, "/murloot")
equal(#s.chat, 0) -- silent at login
SlashCmdList.MURLOOT("")
equal(s.loads, 1)
equal(s.chat[1], "Murloot 1.2.3: item data loaded.")

-- The game's own words for the reason when it has them, its code otherwise.
for reason, shown in pairs({ DISABLED = "Disabled", MISSING = "MISSING", [false] = "nil" }) do
    s = support.login({ answer = { false, reason or nil } })
    SlashCmdList.MURLOOT("")
    assert(s.chat[1]:find("(" .. shown .. ")", 1, true), s.chat[1])
end

out("ok")
