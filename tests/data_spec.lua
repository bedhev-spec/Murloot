-- Murloot_Data loads on demand, once, and only whole files of the right format are used.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal

local s = support.login()
local Data = s.ns.Data
equal(s.loads, 0) -- nothing big at login
equal(Data.names, nil)
equal(Data.load(), true)
equal(Data.names.format, 1)
equal(Data.drops.day, "2026-12-26")
equal(Data.mobs(), 6)
equal(MurlootNames, nil) -- nothing is left where another addon could change it
equal(MurlootSources, nil)
equal(MurlootDrops, nil)
equal(Data.load(), true)
equal(s.loads, 1)

-- Another addon types /murloot from ADDON_LOADED, before the first LoadAddOn has answered: both get the data.
local inner
s = support.login({ data = function()
    support.sample()
    inner = s.ns.Data.load()
end })
equal(s.ns.Data.load(), true)
equal(inner, true)
equal(s.ns.Data.names.format, 1)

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

-- "Loaded", but the files are broken or of another version: no data, no reason, also at the next try.
local function changed(name, field, value)
    return function()
        support.sample()
        if field then _G[name][field] = value else rawset(_G, name, nil) end
    end
end
for _, data in ipairs({ function() end, changed("MurlootNames"), changed("MurlootSources"), changed("MurlootDrops"),
    changed("MurlootNames", "format", 2), changed("MurlootSources", "format", 2), changed("MurlootDrops", "format", 2) }) do
    s = support.login({ data = data })
    for _ = 1, 2 do
        local loaded, reason = s.ns.Data.load()
        equal(loaded, false)
        equal(reason, nil)
        equal(s.ns.Data.names, nil)
        equal(MurlootNames, nil) -- damaged data does not stay in memory
        equal(MurlootSources, nil)
        equal(MurlootDrops, nil)
    end
end

out("ok")
