-- Murloot_Data loads on demand.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local s = support.login()
equal(s.loads, 0) -- nothing big at login
equal(s.ns.Data.load(), true)
equal(s.loads, 1)

-- The client may answer a refusal with false or nil. The next try asks the game again.
for _, refused in ipairs({ { false, "DISABLED" }, { nil, "DISABLED" } }) do
    local options = { answer = refused }
    s = support.login(options)
    local loaded, reason = s.ns.Data.load()
    equal(loaded, false)
    equal(reason, "DISABLED")
    options.answer = { true }
    equal(s.ns.Data.load(), true)
end

out("ok")
