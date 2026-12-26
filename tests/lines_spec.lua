-- Finding a line by its code, by halving and by walking.
local out = print
local support = dofile("tests/support.lua")
local equal = support.equal
local Lines = support.login().ns.Lines

equal(Lines.code(589), "AAWR") -- the same as tools/datafile.py
equal(Lines.code(291005), "QOMN")
equal(Lines.code(1), "AAAB")
equal(Lines.code(456975), "ZZZZ")
equal(Lines.code(0), nil)
equal(Lines.code(456976), nil)
for _, id in ipairs({ 1, 589, 291005, 456975 }) do equal(Lines.id(Lines.code(id)), id) end

-- Lines of very different lengths, some empty. Every id that is there is found, and none of the others.
for _, count in ipairs({ 0, 1, 2, 3, 50 }) do
    local parts, there = { "\n" }, {}
    for place = 1, count do
        local id = place * 3
        there[id] = place % 5 == 0 and "" or ("x"):rep(place * place % 97) .. id
        parts[#parts + 1] = Lines.code(id) .. there[id] .. "\n"
    end
    local text = table.concat(parts)
    local has, every = Lines.walk(text), Lines.walk(text)
    for id = 1, count * 3 + 4 do
        local code = Lines.code(id)
        equal(Lines.get(text, code), there[id])
        equal(every(code), there[id] ~= nil)
        if id % 7 == 0 then
            equal(has(code), there[id] ~= nil) -- codes can be skipped
            equal(has(code), there[id] ~= nil) -- or asked again
        end
    end
end

out("ok")
