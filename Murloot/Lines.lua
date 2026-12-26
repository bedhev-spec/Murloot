-- Finds lines in the long texts of Murloot_Data. Every line starts with an id as four capital letters, in rising
-- order, and every text starts and ends with a line break. Written by tools/datafile.py.
local _, ns = ...
local Lines = {}
ns.Lines = Lines
local find, sub, floor = string.find, string.sub, math.floor

-- 589 -> "AAWR", or nil when the id does not fit.
function Lines.code(id)
    if id < 1 or id >= 26 ^ 4 then return nil end
    local letters = ""
    for _ = 1, 4 do
        letters = string.char(65 + id % 26) .. letters
        id = floor(id / 26)
    end
    return letters
end

-- "AAWR" -> 589
function Lines.id(code)
    local id = 0
    for letter in code:gmatch(".") do id = id * 26 + letter:byte() - 65 end
    return id
end

-- The rest of the line of this code, or nil. Halves the text each time: about 20 short reads.
function Lines.get(text, code)
    local low, high = 1, #text -- the line break before the wanted line is at low or later, and before high
    while low < high do
        local middle = floor((low + high) / 2)
        local start = find(text, "\n", middle, true)
        local here = start < high and sub(text, start + 1, start + 4)
        if here == code then
            return sub(text, start + 5, find(text, "\n", start + 1, true) - 1)
        elseif here and here < code then
            low = start + 1
        else
            high = middle
        end
    end
    return nil
end

-- A function that says whether a code has a line, for codes asked in rising order. All calls together read the text once.
function Lines.walk(text)
    local start, here = 1, sub(text, 2, 5)
    return function(code)
        while here ~= "" and here < code do
            start = find(text, "\n", start + 1, true)
            here = sub(text, start + 1, start + 4)
        end
        return here == code
    end
end
