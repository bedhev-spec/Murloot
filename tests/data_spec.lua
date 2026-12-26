-- Murloot_Data loads on demand, once.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local s = support.login()
equal(s.loads, 0) -- nothing big at login
equal(s.ns.Data.load(), true)
equal(s.ns.Data.load(), true)
equal(s.loads, 1)

-- The client may answer a refusal with false or nil. Either is final: no second try before /reload.
for _, refused in ipairs({ { false }, {} }) do
    s = support.login({ refusal = "DISABLED", refused = refused[1] })
    for _ = 1, 2 do
        local loaded, reason = s.ns.Data.load()
        equal(loaded, false)
        equal(reason, "DISABLED")
    end
    equal(s.loads, 1)
end

out("ok")
