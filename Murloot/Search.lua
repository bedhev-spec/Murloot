-- Finds items by typed text, in English and French together. No game call.
local _, ns = ...
local Data, Fold, Lines, Names = ns.Data, ns.Fold, ns.Lines, ns.Names
local Search = {}
ns.Search = Search
local find, sub = string.find, string.sub
local MOST = 200 -- results

-- 0: the name between these places is the typed text, 1: it starts with it, 2: neither.
local function distance(names, typed, first, last)
    if sub(names, first, first + #typed - 1) ~= typed then return 2 end
    return last - first + 1 == #typed and 0 or 1
end

local function holds(name, words)
    for _, word in ipairs(words) do
        if not find(name, word, 1, true) then return false end
    end
    return true
end

-- Every line that holds all words in one language, as the places where the lines start, in six groups:
-- name equal, name that starts with the text, others; in each, items with a recorded drop first.
local function scan(typed, words)
    local names, hasDrop = Data.names.items, Lines.walk(Data.drops.items)
    local groups, total, rare = { {}, {}, {}, {}, {}, {} }, 0, words[1]
    for _, word in ipairs(words) do
        if #word > #rare then rare = word end
    end
    -- The text is read once, for the longest word. The other words are looked up in the lines that hold it.
    local at = find(names, rare, 1, true)
    local start, stop = 2, find(names, "\n", 2, true) -- a line, and the line break after it
    while at do
        while stop < at do
            start = stop + 1
            stop = find(names, "\n", start, true)
        end
        local bar = find(names, "|", start, true)
        local bar2 = find(names, "|", bar + 1, true)
        if #words == 1 or holds(sub(names, start + 4, bar - 1), words) or holds(sub(names, bar + 1, bar2 - 1), words) then
            local near = math.min(distance(names, typed, start + 4, bar - 1), distance(names, typed, bar + 1, bar2 - 1))
            local group = groups[near * 2 + (hasDrop(sub(names, start, start + 3)) and 1 or 2)]
            group[#group + 1] = start
            total = total + 1
        end
        at = find(names, rare, stop, true)
    end
    return groups, total
end

-- The folded name and the code of the line that starts here, as one text: sorting needs no table and no function.
local function key(start)
    local names = Data.names.items
    local bar = find(names, "|", start, true)
    local bar2 = find(names, "|", bar + 1, true)
    return Names.folded(sub(names, start + 4, bar - 1), sub(names, bar + 1, bar2 - 1)) .. "\1" .. sub(names, start, start + 3)
end

-- One result: code, name, other (the name in the other language, when only that one matches).
local function result(sorted, words)
    local code = sub(sorted, -4)
    local name, other = Names.item(Lines.get(Data.names.items, code))
    return { code = code, name = name, other = not holds(sub(sorted, 1, -6), words) and other or nil }
end

-- A typed item link finds that item, also without a name in the data. link = true: it is this item and no other.
local function linked(typed)
    local id, shown = typed:match("|Hitem:(%d+).-|h%[?(.-)%]?|h")
    local code = id and Lines.code(tonumber(id))
    if not code then return nil end
    local line = Lines.get(Data.names.items, code)
    return { total = 1, link = true, { code = code, name = line and Names.item(line) or shown } }
end

-- The best 200 results and their total number, or nil when less than 2 letters are typed.
function Search.find(typed)
    local beside = typed:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|H.-|h.-|h", " "):gsub("|r", "")
    if beside:find("%S") then typed = beside end -- a name typed beside a link counts, not the link
    local link = linked(typed)
    if link then return link end
    local all, words = {}, {} -- words has each one once
    for word in Fold.text(typed):gsub("[%c|]", " "):gmatch("%S+") do
        all[#all + 1] = word
        if not words[word] then words[#words + 1], words[word] = word, true end
    end
    typed = table.concat(all, " ")
    if #typed < 2 then return nil end
    local groups, total = scan(typed, words)
    local results = { total = total }
    for _, group in ipairs(groups) do
        if #results == MOST then break end
        for place, start in ipairs(group) do group[place] = key(start) end
        table.sort(group)
        for place = 1, math.min(#group, MOST - #results) do results[#results + 1] = result(group[place], words) end
    end
    return results
end
